import 'package:material_ui/material_ui.dart';

import 'cakar_card.dart';
import 'cakar_icons.dart';

class CakarContentState extends StatelessWidget {
  const CakarContentState({
    required this.icon,
    required this.message,
    this.action,
    super.key,
  });

  final String icon, message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => CakarCard(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Icon(
          CakarIcons.resolve(icon),
          color: Theme.of(context).colorScheme.secondary,
        ),
        Semantics(
          liveRegion: action != null,
          child: Text(message, textAlign: TextAlign.center),
        ),
        if (action case final button?) Center(child: button),
      ],
    ),
  );
}
