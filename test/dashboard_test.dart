import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/reports/data/dashboard_repository.dart';
import 'package:cakar/features/reports/presentation/dashboard_panel.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Reports extends DashboardRepository {
  _Reports() : super(PrivateApi(Dio(), (_) async => null));

  bool fail = true;
  final months = <String?>[];

  @override
  Future<Dashboard> read(String? month) async {
    months.add(month);
    if (fail) throw StateError('Synthetic network failure');
    return Dashboard.fromJson({
      'month': month ?? '2026-04',
      'current_month': '2026-04',
      'balance_as_of': '2026-04-01',
      'current_wallet_total': '7500000',
      'available_estimate': '-500000',
      'income': month == null ? '0' : '500000',
      'expense': '0',
      'debt_remaining': '6000000',
      'receivable_remaining': '0',
      'current_month_remaining_estimate': '8000000',
      'estimated_obligation_count': 1,
      'unknown_obligation_count': 2,
      'arrears_known_amount': '100000',
      'arrears_unknown_count': 1,
      'recent_transactions': [],
    });
  }
}

void main() {
  testWidgets(
    'Dashboard retries and labels negative estimates and unknown debt',
    (tester) async {
      final repo = _Reports();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dashboardRepositoryProvider.overrideWith((ref) async => repo),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: SingleChildScrollView(child: DashboardPanel()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Could not load the overview.'), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.byType(TextButton).first);
      await tester.pumpAndSettle();
      expect(repo.months, [null, null]);
      expect(find.text('Rp 7,500,000'), findsOneWidget);
      expect(find.text('2026-04 · Rp −500,000'), findsOneWidget);
      expect(find.text('Unknown 2'), findsOneWidget);
      expect(find.text('Arrears with unknown amounts 1'), findsOneWidget);
    },
  );
}
