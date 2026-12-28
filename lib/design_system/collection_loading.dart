import 'package:material_ui/material_ui.dart';

import 'cakar_theme.dart';

/// First-load placeholder with no invented values or animated shimmer.
class CollectionLoading extends StatelessWidget {
  const CollectionLoading({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      liveRegion: true,
      child: ExcludeSemantics(
        child: ListView.separated(
          padding: const EdgeInsets.all(CakarGeometry.pagePadding),
          itemCount: 5,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => Container(
            height: index == 0 ? 96 : 64,
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: BorderRadius.circular(CakarGeometry.cardRadius),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.all(16),
            child: FractionallySizedBox(
              widthFactor: index == 0 ? .68 : .42,
              child: ColoredBox(
                color: colors.outlineVariant,
                child: const SizedBox(height: 12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CakarCardLoading extends StatelessWidget {
  const CakarCardLoading({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    liveRegion: true,
    child: ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final fraction in [.62, .38])
              FractionallySizedBox(
                widthFactor: fraction,
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  child: const SizedBox(height: 12),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
