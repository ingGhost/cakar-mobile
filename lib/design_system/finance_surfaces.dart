import 'package:material_ui/material_ui.dart';

import 'balance_visibility.dart';

const cakarBalanceGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [
    Color(0xFF222B2A),
    Color(0xFF222B2A),
    Color(0xFF293734),
    Color(0xFF222B2A),
  ],
  stops: [0, .62, .62, 1],
);

/// A decorative icon paired with a visible label, never a tap target of its own.
class CakarIconTile extends StatelessWidget {
  const CakarIconTile(this.icon, {super.key});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 20, color: colors.secondary),
    );
  }
}

class CakarBalancePanel extends StatelessWidget {
  const CakarBalancePanel({
    required this.label,
    required this.amount,
    this.caption,
    super.key,
  });
  final String label, amount;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: cakarBalanceGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF3A4C48)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            label,
            style: text.bodyMedium!.copyWith(color: const Color(0xFFECF7F3)),
          ),
          Text(
            BalanceVisibility.amount(context, amount),
            style: text.headlineSmall!.copyWith(
              color: Colors.white,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (caption case final value?)
            Text(
              value,
              style: text.bodySmall!.copyWith(color: const Color(0xFFECF7F3)),
            ),
        ],
      ),
    );
  }
}

class CakarMetricPair extends StatelessWidget {
  const CakarMetricPair({
    required this.first,
    required this.second,
    this.cashFlow = false,
    super.key,
  });
  final (String, String) first, second;
  final bool cashFlow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget metric((String, String) pair, Color color) => Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(
              pair.$1,
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              BalanceVisibility.amount(context, pair.$2),
              style: theme.textTheme.titleMedium!.copyWith(
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
    final left = metric(
      first,
      cashFlow ? theme.colorScheme.secondary : theme.colorScheme.onSurface,
    );
    final right = metric(
      second,
      cashFlow ? theme.colorScheme.error : theme.colorScheme.onSurface,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final amountWidth = (box.maxWidth - 12) / 2 - 32;
        bool fits(String value) {
          final p = TextPainter(
            text: TextSpan(
              text: BalanceVisibility.amount(context, value),
              style: theme.textTheme.titleMedium!.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            textScaler: MediaQuery.textScalerOf(context),
            textDirection: Directionality.of(context),
          )..layout();
          final ok = p.width <= amountWidth;
          p.dispose();
          return ok;
        }

        if (!fits(first.$2) ||
            !fits(second.$2) ||
            MediaQuery.textScalerOf(context).scale(16) >= 24) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [left, right],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(child: left),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}

/// Two mutually exclusive choices with space for scaled, translated labels.
class CakarChoicePair<T> extends StatelessWidget {
  const CakarChoicePair({
    required this.selected,
    required this.choices,
    required this.label,
    required this.icon,
    required this.onSelected,
    super.key,
  });
  final T selected;
  final (T, T) choices;
  final String Function(T) label;
  final IconData Function(T) icon;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget item(T value) {
      final active = selected == value;
      return Semantics(
        selected: active,
        button: true,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: active ? colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              if (!active) onSelected(value);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon(value),
                      size: 18,
                      color: active
                          ? colors.secondary
                          : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label(value),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth < MediaQuery.textScalerOf(context).scale(260)) {
            return Column(children: [item(choices.$1), item(choices.$2)]);
          }
          return Row(
            children: [
              Expanded(child: item(choices.$1)),
              Expanded(child: item(choices.$2)),
            ],
          );
        },
      ),
    );
  }
}
