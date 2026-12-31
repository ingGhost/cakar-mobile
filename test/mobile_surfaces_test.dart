import 'dart:io';
import 'dart:ui' as ui;

import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/bootstrap_status.dart';
import 'package:cakar/design_system/cakar_theme.dart';
import 'package:cakar/features/debts/data/debt_repository.dart';
import 'package:cakar/features/debts/presentation/debt_screen.dart';
import 'package:cakar/features/identity/data/account_profile.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/presentation/identity_screen.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/settings/data/device_settings.dart';
import 'package:cakar/features/settings/presentation/device_lock_gate.dart';
import 'package:cakar/features/settings/presentation/lock_view_model.dart';
import 'package:cakar/features/settings/presentation/settings_screen.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/wallets/presentation/wallet_view_model.dart';
import 'package:cakar/features/wallets/presentation/wallet_screen.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const evidence = bool.fromEnvironment('CAKAR_VISUAL_EVIDENCE');
const _canvas = ValueKey('synthetic-render');

class _Session extends IdentityViewModel {
  _Session(this.stage);
  final IdentityStage? stage;
  @override
  Future<IdentityView> build() async {
    final value = stage;
    if (value == null) {
      throw DioException.connectionError(
        requestOptions: RequestOptions(path: '/'),
        reason: 'offline',
      );
    }
    final mandatory = value == IdentityStage.updateRequired;
    return (
      stage: value,
      displayName: null,
      registrationAllowed: true,
      email: 'qa@example.invalid',
      signedIn: value != IdentityStage.login,
      timezone: 'Asia/Jakarta',
      access: AppAccessConfig.fromJson({
        'maintenance': value == IdentityStage.maintenance,
        'allow_registration': true,
        'min_supported_build': androidBuild + (mandatory ? 1 : 0),
        'latest_build': androidBuild + (mandatory ? 1 : 0),
      }),
    );
  }
}

class _Wallets extends WalletRepository {
  _Wallets() : super(PrivateApi(Dio(), (_) async => null));
  final writes = <Map<String, Object?>>[];
  @override
  Future<Wallet> write(
    String operation,
    Map<String, Object?> data,
    String key, {
    String? id,
    String? confirmation,
  }) async {
    expect(operation, 'create');
    expect(key, isNotEmpty);
    writes.add(data);
    return Wallet.fromJson({
      ...data,
      'id': 'fixture',
      'balance': data['opening_balance'],
      'archived': false,
      'revision': 1,
    });
  }
}

class _Receivable extends DebtRepository {
  _Receivable() : super(PrivateApi(Dio(), (_) async => null));
  final item = Loan.fromJson({
    'id': 'id',
    'kind': 'receivable',
    'party': 'Mitra Uji',
    'origin_date': '2026-01-01',
    'origin_kind': 'existing',
    'principal': '900000',
    'paid': '300000',
    'remaining': '600000',
    'status': 'partial',
    'overdue': true,
    'revision': 1,
  });
  @override
  Future<Loan> detail(String id) async => item;
  @override
  Future<DebtPage<Instalment>> payments(String id, int page) async {
    return (
      rows: [
        Instalment.fromJson({
          'id': 'p',
          'wallet_id': 'wallet',
          'effective_date': '2026-02-02',
          'fee': '0',
          'principal': '300000',
          'revision': 1,
        }),
      ],
      more: false,
    );
  }
}

class _Device extends DeviceSettings {
  Appearance value = (theme: 'system', locale: null, hide: false);
  @override
  Future<Appearance> appearance() async => value;
  @override
  Future<void> saveAppearance(Appearance data) async {
    value = data;
  }

  @override
  Future<PinStatus> status(String owner) async =>
      (seconds: 0, enabled: true, exhausted: false);
}

Future<void> _render(
  WidgetTester t, {
  IdentityStage? stage = IdentityStage.login,
  bool dark = false,
  bool allowed = true,
  Widget home = const IdentityScreen(),
  _Wallets? wallets,
  _Device? device,
  bool loading = false,
  Size viewport = const Size(390, 844),
}) async {
  await t.binding.setSurfaceSize(viewport);
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        identityViewModelProvider.overrideWith(() => _Session(stage)),
        debtRepositoryProvider.overrideWith((_) async => _Receivable()),
        accountProfileProvider.overrideWith(
          (_) async => AccountProfile.fromJson({
            'email': 'qa@example.invalid',
            'display_name': 'Akun Uji',
            'timezone': 'Asia/Jakarta',
            'status': 'active',
          }, planKey: 'free'),
        ),
        walletRepositoryProvider.overrideWith(
          (_) async => wallets ?? _Wallets(),
        ),
        walletAccessProvider.overrideWith(
          (_) async => WalletAccess.fromJson([
            {
              'key': 'wallets.create',
              'allowed': allowed,
              'reason': allowed ? null : 'QUOTA_EXCEEDED',
            },
          ]),
        ),
        deviceSettingsProvider.overrideWithValue(device ?? _Device()),
        lockOwnerProvider.overrideWith((_) => Stream.value('fixture')),
      ],
      child: RepaintBoundary(
        key: _canvas,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('id'),
          theme: dark ? CakarTheme.dark : CakarTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    ),
  );
  if (loading) {
    await t.pump(const Duration(milliseconds: 300));
  } else {
    await t.pumpAndSettle();
  }
}

Future<void> _capture(WidgetTester t, String id, bool dark) async {
  expect(t.takeException(), isNull);
  if (!evidence) return;
  await t.runAsync(() async {
    for (final mark in t.widgetList<Image>(find.byType(Image))) {
      await precacheImage(mark.image, t.element(find.byType(Scaffold).first));
    }
  });
  await t.pump(const Duration(milliseconds: 200));
  final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(_canvas));
  await t.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    final dir = await Directory('build/visual-evidence')
        .create(recursive: true);
    await File('${dir.path}/M-$id-${dark ? 'dark' : 'light'}.png')
        .writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (evidence) {
    setUpAll(() async {
      for (final (family, path) in [
        ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
        (
          'packages/lucide_icons_flutter/Lucide',
          'packages/lucide_icons_flutter/assets/lucide.ttf',
        ),
        for (final name in ['Inter', 'Manrope'])
          (name, 'assets/fonts/$name.ttf'),
      ]) {
        await (FontLoader(family)..addFont(rootBundle.load(path))).load();
      }
    });
  }
  for (final dark in [false, true]) {
    for (final (id, stage) in <(String, IdentityStage?)>[
      ('01', IdentityStage.maintenance),
      ('02', IdentityStage.updateRequired),
      ('03', IdentityStage.login),
      ('05', IdentityStage.verify),
      ('07', IdentityStage.onboarding),
      ('82', IdentityStage.profile),
      ('90', null),
    ]) {
      testWidgets('M-$id compact 180% dark=$dark', (t) async {
        final dispatcher = t.binding.platformDispatcher;
        dispatcher.textScaleFactorTestValue = 1.8;
        addTearDown(dispatcher.clearTextScaleFactorTestValue);
        final semantics = t.ensureSemantics();
        try {
          await _render(
            t,
            stage: stage,
            dark: dark,
            viewport: const Size(320, 640),
          );
          expect(t.takeException(), isNull);
          if (stage == IdentityStage.onboarding || stage == null) {
            final s = AppLocalizations.of(
              t.element(find.byType(IdentityScreen)),
            )!;
            final title = stage == null ? s.recoveryHeading : s.onboardingTitle;
            expect(
              find.descendant(
                of: find.byType(SingleChildScrollView),
                matching: find.text(title),
              ),
              findsOneWidget,
            );
          }
          await _capture(t, "compact-$id", dark);
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        } finally {
          semantics.dispose();
        }
      });

      testWidgets('M-$id localized surface dark=$dark', (t) async {
        await _render(t, stage: stage, dark: dark);
        final s = AppLocalizations.of(t.element(find.byType(IdentityScreen)))!;
        await _capture(t, id, dark);
        if (stage != IdentityStage.profile) {
          expect(find.text('qa@example.invalid'), findsNothing);
        }
        if (stage == IdentityStage.login) {
          for (final (label, code) in [
            (s.register, '04'),
            (s.resetPassword, '06'),
          ]) {
            await t.tap(find.widgetWithText(TextButton, label));
            await t.pumpAndSettle();
            expect(
              find.byType(TextFormField),
              findsNWidgets(code == '04' ? 3 : 1),
            );
            await _capture(t, code, dark);
            await t.tap(find.byType(BackButton));
            await t.pumpAndSettle();
          }
        }
        if (stage == IdentityStage.profile &&
            const bool.fromEnvironment('CAKAR_ACCOUNT_DELETION_ENABLED')) {
          await t.tap(find.text(s.deleteAccount));
          await t.pumpAndSettle();
          expect(find.byType(CheckboxListTile), findsOneWidget);
          await _capture(t, '86', dark);
        }
        if (stage == null) expect(find.text(s.retryIdentity), findsOneWidget);
        if (stage == IdentityStage.maintenance ||
            stage == IdentityStage.updateRequired) {
          expect(find.byType(TextFormField), findsNothing);
          expect(find.text(s.updateLater), findsNothing);
        }
      });
    }
    testWidgets('M-51 to M-53 receivable dark=$dark', (t) async {
      await _render(
        t,
        stage: IdentityStage.profile,
        home: const DebtDetail('id'),
        dark: dark,
      );
      final s = AppLocalizations.of(t.element(find.byType(DebtDetail)))!;
      expect(find.text('Mitra Uji'), findsOneWidget);
      await _capture(t, '51', dark);
      await t.tap(find.text(s.debtCollect));
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(3));
      final fields = find.byType(TextField);
      await t.enterText(fields.first, '200000');
      await t.enterText(fields.at(1), '5000');
      await t.pumpAndSettle();
      expect(find.text(s.debtEstimate('Rp 400.000')), findsOneWidget);
      await _capture(t, '53', dark);
      await t.enterText(fields.first, '600001');
      await t.pump();
      expect(find.textContaining('Estimasi sisa pokok'), findsNothing);
    });
    testWidgets('M-00 bootstrap dark=$dark', (t) async {
      await _render(
        t,
        home: const BootstrapProgress(),
        dark: dark,
        loading: true,
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      await _capture(t, '00', dark);
    });
    testWidgets('M-08 keypad dark=$dark', (t) async {
      await _render(
        t,
        home: const DeviceLockGate(child: Text('private')),
        dark: dark,
      );
      expect(find.text('private'), findsNothing);
      await _capture(t, '08', dark);
      await t.tap(find.text('1'));
      await t.pump();
      expect(find.bySemanticsLabel('1 dari 6 digit terisi'), findsOneWidget);
      await t.tap(find.byTooltip('Hapus digit terakhir'));
      await t.pump();
      expect(find.bySemanticsLabel('0 dari 6 digit terisi'), findsOneWidget);
      expect(find.text('private'), findsNothing);
    });
    testWidgets('M-83 theme and language persist dark=$dark', (t) async {
      final device = _Device();
      await _render(
        t,
        home: const SettingsScreen(),
        dark: dark,
        device: device,
      );
      await _capture(t, '83', dark);
      await t.tap(find.text('Gelap'));
      await t.pumpAndSettle();
      await t.tap(find.text('English'));
      await t.pumpAndSettle();
      expect(device.value, (theme: 'dark', locale: 'en', hide: false));
    });
  }
  testWidgets('M-07 respects quota and allows skip', (t) async {
    final repo = _Wallets();
    await _render(
      t,
      stage: IdentityStage.onboarding,
      allowed: false,
      wallets: repo,
    );
    expect(find.byType(TextFormField), findsNothing);
    await t.tap(find.text('Nanti saja'));
    await t.pumpAndSettle();
    expect(find.byType(FirstWalletForm), findsNothing);
    expect(repo.writes, isEmpty);
  });
  testWidgets('M-07 submits wallet opening only after validation', (t) async {
    final repo = _Wallets();
    await _render(t, stage: IdentityStage.onboarding, wallets: repo);
    await t.tap(find.text('Buat dan lanjutkan'));
    await t.pumpAndSettle();
    expect(repo.writes, isEmpty);
    await t.enterText(find.byType(TextFormField).first, 'Dompet uji');
    await t.enterText(find.byType(TextFormField).at(1), '25000');
    await t.tap(find.text('Buat dan lanjutkan'));
    await t.pumpAndSettle();
    expect(repo.writes.single['opening_balance'], '25000');
    expect(repo.writes.single['type'], 'cash');
    expect(find.byType(FirstWalletForm), findsNothing);
  });
}
