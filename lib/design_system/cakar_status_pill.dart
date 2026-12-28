import 'package:material_ui/material_ui.dart';

enum CakarStatusTone {
  positive,
  negative,
  warning,
  neutral;

  Color foreground(ColorScheme colors) {
    final dark = colors.brightness == Brightness.dark;
    return switch (this) {
      positive => dark ? const Color(0xFF75E2B0) : const Color(0xFF127149),
      negative => dark ? const Color(0xFFFFB1B2) : const Color(0xFFB83F44),
      warning => dark ? const Color(0xFFF1C475) : const Color(0xFF8B5C0B),
      neutral => colors.onSurfaceVariant,
    };
  }
}

class CakarStatusPill extends StatelessWidget {
  const CakarStatusPill(this.label, {required this.tone, super.key});

  final String label;
  final CakarStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = tone.foreground(theme.colorScheme);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
