import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/identity/data/account_profile.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/account_profile_panel.dart';
import 'package:cakar/features/identity/presentation/identity_screen.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _ProfileIdentity extends IdentityViewModel {
  int signOuts = 0;

  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    displayName: null,
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    timezone: 'Asia/Jakarta',
    access: AppAccessConfig.fromJson({
      'maintenance': false,
      'allow_registration': false,
      'min_supported_build': 1,
      'latest_build': 1,
    }),
  );

  @override
  Future<void> signOut() async => signOuts++;
}

void main() {
  test(
    'the same instant selects the account calendar day across month boundaries',
    () {
      final instant = DateTime.utc(2026, 2, 28, 16, 30);
      expect(businessDateAt(instant, 'Asia/Jakarta'), DateTime(2026, 2, 28));
      expect(businessDateAt(instant, 'Asia/Makassar'), DateTime(2026, 3, 1));
      expect(
        businessDateAt(DateTime.utc(2026, 1, 1, 1), 'America/New_York'),
        DateTime(2025, 12, 31),
      );
    },
  );

  testWidgets(
    'Profile edits only supported fields and retains a rejected draft',
    (tester) async {
      final profile = <String, dynamic>{
        'email': 'fixture@example.invalid',
        'status': 'active',
        'display_name': 'QA Initial',
        'timezone': 'Asia/Jakarta',
      };
      final changes = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              expect(request.path, '/api/v1/me');
              if (request.method == 'GET') {
                expect(request.queryParameters['include_plan'], isTrue);
              }
              if (request.method == 'PATCH') {
                changes.add(request);
                final data = request.data as Map<String, Object?>;
                if (data['timezone'] == 'invalid') {
                  handler.reject(
                    DioException.badResponse(
                      statusCode: 422,
                      requestOptions: request,
                      response: Response<dynamic>(
                        requestOptions: request,
                        statusCode: 422,
                        data: <String, Object?>{
                          'errors': {
                            'timezone': ['invalid'],
                          },
                        },
                      ),
                    ),
                  );
                  return;
                }
                profile.addAll(data);
              }
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: request,
                  statusCode: 200,
                  data: {
                    'data': Map<String, dynamic>.of(profile),
                    'meta': {'plan_key': 'free'},
                  },
                ),
              );
            },
          ),
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            privateApiProvider.overrideWith(
              (_) async => PrivateApi(dio, (_) async => 'test-token'),
            ),
          ],
          child: const MaterialApp(
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            locale: Locale('en'),
            home: Scaffold(
              body: AccountProfilePanel(email: 'fixture@example.invalid'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('QA Initial'), findsOneWidget);
      expect(find.text('Active account'), findsOneWidget);
      expect(find.text('Plan'), findsOneWidget);
      expect(find.text('Free'), findsOneWidget);
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'QA Updated');
      await tester.enterText(find.byType(TextFormField).last, 'invalid');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        find.text('Enter a valid IANA time zone, such as Asia/Jakarta.'),
        findsOneWidget,
      );
      expect(find.text('QA Updated'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last, 'Asia/Makassar');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('QA Updated'), findsOneWidget);
      expect(find.text('Time zone'), findsOneWidget);
      expect(find.text('Asia/Makassar'), findsOneWidget);
      expect(changes.last.headers['Idempotency-Key'], isA<String>());
      expect(changes.last.data, {
        'display_name': 'QA Updated',
        'timezone': 'Asia/Makassar',
      });
    },
  );

  testWidgets('Profile logout requires confirmation', (tester) async {
    final identity = _ProfileIdentity();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          identityViewModelProvider.overrideWith(() => identity),
          accountProfileProvider.overrideWith(
            (_) async => AccountProfile.fromJson({
              'email': 'fixture@example.invalid',
              'status': 'active',
              'timezone': 'Asia/Jakarta',
            }),
          ),
        ],
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          locale: Locale('en'),
          home: IdentityScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(identity.signOuts, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(identity.signOuts, 0);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Sign out'),
      ),
    );
    await tester.pumpAndSettle();
    expect(identity.signOuts, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
