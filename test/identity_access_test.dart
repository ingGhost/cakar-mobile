import 'dart:convert';

import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/cakar_theme.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/data/identity_repository.dart';
import 'package:cakar/features/identity/presentation/identity_screen.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AppAccessConfig config({bool maintenance = false, int minimum = 1}) =>
    AppAccessConfig.fromJson({
      'maintenance': maintenance,
      'maintenance_message': 'Uji pemeliharaan',
      'allow_registration': true,
      'min_supported_build': minimum,
      'latest_build': androidBuild + 1,
    });

const screen = MaterialApp(
  locale: Locale('id'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: IdentityScreen(),
);

final class OptionalUpdateModel extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.login,
    displayName: null,
    registrationAllowed: true,
    email: null,
    signedIn: false,
    timezone: null,
    access: config(),
  );
}

final class DeletionModel extends IdentityViewModel {
  String? submitted;

  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    displayName: null,
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    timezone: 'Asia/Jakarta',
    access: config(),
  );

  @override
  Future<bool> requestDeletion(String password) async {
    submitted = password;
    return true;
  }
}

class VerifyModel extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.verify,
    displayName: null,
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    timezone: null,
    access: config(),
  );
}

final class RegistrationErrorModel extends OptionalUpdateModel {
  @override
  Future<void> register(String email, String password) async {
    state = AsyncError(StateError(email), StackTrace.current);
  }
}

void main() {
  testWidgets(
    'Registration error hides private details and offers login instead of logout',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            identityViewModelProvider.overrideWith(RegistrationErrorModel.new),
          ],
          child: screen,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Daftar'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'fixture@example.invalid');
      for (final i in [1, 2]) {
        await tester.enterText(fields.at(i), 'example-only');
      }
      final submit = find.widgetWithText(FilledButton, 'Daftar');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.textContaining('fixture@example.invalid'), findsNothing);
      expect(find.text('Keluar'), findsNothing);
      await tester.tap(find.widgetWithText(TextButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
      expect(fields, findsNWidgets(2));
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText).last)
            .controller
            .text,
        isEmpty,
      );
    },
  );

  testWidgets(
    'M-05 masks the recipient and keeps cooldown through an identity refresh',
    (tester) async {
      final container = ProviderContainer(
        overrides: [identityViewModelProvider.overrideWith(VerifyModel.new)],
      );
      addTearDown(container.dispose);
      container.read(verificationCooldownProvider.notifier).start();
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: screen),
      );
      await tester.pumpAndSettle();
      expect(find.text('f•••@example.invalid'), findsOneWidget);
      expect(find.text('fixture@example.invalid'), findsNothing);
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Kirim ulang dalam 60 detik'),
            )
            .onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 30));
      container.invalidate(identityViewModelProvider);
      await tester.pumpAndSettle();
      expect(find.text('Kirim ulang dalam 30 detik'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      expect(
        tester
            .widget<TextButton>(
              find.widgetWithText(TextButton, 'Kirim ulang email'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  test('private requests recheck access on server gates without resending the write', () async {
    for (final (status, code, recheck) in [
      (503, 'MAINTENANCE_MODE', true),
      (403, 'APP_UPDATE_REQUIRED', true),
      (403, 'ACCOUNT_DISABLED', true),
      (403, 'ACCOUNT_UNAVAILABLE', true),
      (403, 'ENTITLEMENT_DENIED', false),
      (503, 'DEPENDENCY_UNAVAILABLE', false),
    ]) {
      final dio = Dio();
      var requests = 0;
      var checks = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests++;
            handler.reject(
              DioException(
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: status,
                  data: {'code': code},
                ),
              ),
            );
          },
        ),
      );
      final api = PrivateApi(
        dio,
        (_) async => 'fixture',
        onAccessChanged: () => checks++,
      );
      await expectLater(
        api.mutate('POST', '/api/v1/debts', {}, 'key', null),
        throwsA(isA<DioException>()),
      );
      expect(requests, 1);
      expect(checks, recheck ? 1 : 0, reason: code);
    }
  });

  test(
    'binary receipt errors propagate a gate after one token refresh',
    () async {
      final dio = Dio();
      var requests = 0;
      var checks = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests++;
            handler.reject(
              DioException(
                requestOptions: request,
                response: Response(
                  requestOptions: request,
                  statusCode: requests == 1 ? 401 : 503,
                  data: utf8.encode(jsonEncode({'code': 'MAINTENANCE_MODE'})),
                ),
              ),
            );
          },
        ),
      );
      final api = PrivateApi(
        dio,
        (_) async => 'fixture',
        onAccessChanged: () => checks++,
      );
      await expectLater(
        api.transport<List<int>>(
          'GET',
          '/api/v1/transactions/id/receipt',
          responseType: ResponseType.bytes,
        ),
        throwsA(isA<DioException>()),
      );
      expect(requests, 2);
      expect(checks, 1);
    },
  );

  for (final (locale, theme) in [
    (const Locale('id'), CakarTheme.light),
    (const Locale('en'), CakarTheme.dark),
  ]) {
    testWidgets('Login controls remain accessible for ${locale.languageCode}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
      );
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              identityViewModelProvider.overrideWith(OptionalUpdateModel.new),
            ],
            child: MaterialApp(
              locale: locale,
              theme: theme,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const IdentityScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    });
  }

  testWidgets(
    'Deletion needs acknowledgement and password, even after cancelling',
    (tester) async {
      const enabled = bool.fromEnvironment('CAKAR_ACCOUNT_DELETION_ENABLED');
      final model = DeletionModel();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [identityViewModelProvider.overrideWith(() => model)],
          child: screen,
        ),
      );
      await tester.pumpAndSettle();
      final entry = find.widgetWithText(TextButton, 'Hapus akun');
      if (!enabled) {
        expect(entry, findsNothing);
        return;
      }
      await tester.tap(entry);
      await tester.pumpAndSettle();
      final confirm = find.widgetWithText(
        FilledButton,
        'Konfirmasi penghapusan',
      );
      final consent = find.text('Saya memahami dampak penghapusan akun');
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(find.byType(TextFormField), 'synthetic only');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.tap(consent);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(model.submitted, isNull);
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isTrue,
      );
      await tester.tap(consent);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(model.submitted, isNull);
      await tester.enterText(find.byType(TextFormField), 'synthetic only');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(model.submitted, 'synthetic only');
      expect(find.textContaining('Permintaan diterima'), findsOneWidget);
    },
  );

  testWidgets(
    'Maintenance wins before authentication and retry shows required update',
    (tester) async {
      var revision = config(maintenance: true, minimum: androidBuild + 1);
      var identityRequested = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appAccessLoaderProvider.overrideWithValue(() async => revision),
            identityRepositoryProvider.overrideWith((ref) {
              identityRequested = true;
              throw StateError(
                'A blocked screen must not initialize Firebase.',
              );
            }),
          ],
          child: screen,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Uji pemeliharaan'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Nanti'), findsNothing);

      revision = config(minimum: androidBuild + 1);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan wajib'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Nanti'), findsNothing);
      expect(identityRequested, isFalse);
    },
  );

  testWidgets(
    'An optional update can be dismissed while login remains available',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            identityViewModelProvider.overrideWith(OptionalUpdateModel.new),
          ],
          child: screen,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Versi baru tersedia.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      await tester.tap(find.text('Nanti'));
      await tester.pumpAndSettle();
      expect(find.text('Versi baru tersedia.'), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(2));
    },
  );
  testWidgets(
    'Offline bootstrap stays closed and makes one request per retry',
    (tester) async {
      var attempts = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appAccessLoaderProvider.overrideWithValue(() async {
              attempts++;
              if (attempts == 1) {
                throw DioException.connectionError(
                  requestOptions: RequestOptions(path: '/api/v1/app-config'),
                  reason: 'Offline',
                );
              }
              return config(maintenance: true);
            }),
          ],
          child: screen,
        ),
      );
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(find.textContaining('Layanan tidak terjangkau'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text('Uji pemeliharaan'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    },
  );
}
