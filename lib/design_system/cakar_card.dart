import 'package:material_ui/material_ui.dart';

import 'cakar_theme.dart';

class CakarCard extends StatelessWidget {
  const CakarCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(CakarGeometry.cardPadding),
      child: child,
    ),
  );
}
