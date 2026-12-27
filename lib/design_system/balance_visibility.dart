import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';

class BalanceVisibility extends InheritedWidget {
  const BalanceVisibility({
    super.key,
    required this.hidden,
    required super.child,
  });
  final bool hidden;

  static bool isHidden(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BalanceVisibility>()?.hidden ??
      false;

  static String amount(BuildContext context, String amount) {
    if (isHidden(context)) return AppLocalizations.of(context)!.balanceHidden;
    return rupiahText(amount, Localizations.localeOf(context).languageCode);
  }

  @override
  bool updateShouldNotify(BalanceVisibility oldWidget) =>
      hidden != oldWidget.hidden;
}

String rupiahText(String value, String language) {
  final negative = value.startsWith('-');
  final number = negative ? value.substring(1) : value;
  final separator = language == 'id' ? '.' : ',';
  final grouped = StringBuffer();
  for (var index = 0; index < number.length; index++) {
    if (index > 0 && (number.length - index) % 3 == 0) grouped.write(separator);
    grouped.write(number[index]);
  }
  return 'Rp ${negative ? '−' : ''}$grouped';
}
