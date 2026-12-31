import 'package:material_ui/material_ui.dart';

import 'cakar_icons.dart';
import 'cakar_theme.dart';

class CakarBottomNavigation extends StatelessWidget {
  const CakarBottomNavigation({
    required this.destinations,
    required this.activeIndex,
    required this.recordLabel,
    required this.onNavigate,
    required this.onRecord,
    super.key,
  });

  final List<({String icon, String label})> destinations;
  final int activeIndex;
  final String recordLabel;
  final ValueChanged<int> onNavigate;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget destination(int index) => _Destination(
      icon: destinations[index].icon,
      label: destinations[index].label,
      selected: index == activeIndex,
      onTap: () => onNavigate(index),
    );
    // Keep Record centered while letting a longer tab borrow spare space
    // from its neighbour. Reserve bold width so labels do not shift on tap.
    Widget pair(int first, int second) => Expanded(
      flex: 2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final half = constraints.maxWidth / 2;
          final spare = (half - CakarGeometry.minimumTouchTarget).clamp(
            0.0,
            half,
          );
          double width(int index) {
            final painter = TextPainter(
              text: TextSpan(
                text: destinations[index].label,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0),
              ),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
            )..layout();
            final width = painter.width.ceilToDouble();
            painter.dispose();
            return width;
          }

          final left = width(first);
          final right = width(second);
          final shift =
              (left - half).clamp(0.0, spare) -
              (right - half).clamp(0.0, spare);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: half + shift, child: destination(first)),
              Expanded(child: destination(second)),
            ],
          );
        },
      ),
    );
    return Material(
      color: colors.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, box) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                pair(0, 1),
                SizedBox(
                  width: box.maxWidth < 360
                      ? CakarGeometry.minimumTouchTarget
                      : box.maxWidth / 5,
                  child: _Destination(
                    icon: 'plus',
                    label: recordLabel,
                    onTap: onRecord,
                  ),
                ),
                pair(2, 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Destination extends StatelessWidget {
  const _Destination({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected,
  });

  final String icon, label;
  final VoidCallback onTap;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final record = selected == null;
    final active = selected == true;
    final foreground = active ? colors.secondary : colors.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: CakarGeometry.minimumTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 32,
                    decoration: BoxDecoration(
                      color: record
                          ? colors.tertiary
                          : active
                          ? colors.surfaceContainer
                          : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      CakarIcons.resolve(icon),
                      color: record ? colors.onTertiary : foreground,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Tooltip(
                      message: label,
                      excludeFromSemantics: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: foreground,
                            letterSpacing: 0,
                            fontWeight: active || record
                                ? FontWeight.w700
                                : null,
                          ),
                        ),
                      ),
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
}
