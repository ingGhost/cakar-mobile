import 'package:material_ui/material_ui.dart';

import '../../../design_system/balance_visibility.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/dashboard_repository.dart';

/// Current obligations and arrears remain separate even for historical reports.
class ObligationBreakdown extends StatelessWidget {
  const ObligationBreakdown(this.row, {super.key});

  final Dashboard row;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
          '${s.billLeft} · ${BalanceVisibility.amount(context, row.obligations)}',
        ),
        if (row.estimated > 0) Text('${s.billEstimate} ${row.estimated}'),
        if (row.unknown > 0) Text('${s.billUnknown} ${row.unknown}'),
        Text(
          '${s.billArrears} · ${BalanceVisibility.amount(context, row.arrears)}',
        ),
        if (row.arrearsUnknown > 0)
          Text('${s.reportArrearsUnknown} ${row.arrearsUnknown}'),
      ],
    );
  }
}
