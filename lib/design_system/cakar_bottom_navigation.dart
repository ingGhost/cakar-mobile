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
    Widget destination(int index) => Expanded(
      child: _Destination(
        icon: destinations[index].icon,
        label: destinations[index].label,
        selected: index == activeIndex,
        onTap: () => onNavigate(index),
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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              destination(0),
              destination(1),
              Expanded(
                child: _Destination(
                  icon: 'plus',
                  label: recordLabel,
                  onTap: onRecord,
                ),
              ),
              destination(2),
              destination(3),
            ],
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
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: foreground,
                      fontWeight: active || record ? FontWeight.w700 : null,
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
