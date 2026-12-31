import 'package:material_ui/material_ui.dart';

import '../core/network/connection_message.dart';
import '../l10n/generated/app_localizations.dart';
import 'cakar_icons.dart';

class LoadRetry extends StatelessWidget {
  const LoadRetry({required this.error, required this.retry, super.key});

  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (connectionMessage(error, s) case final message?)
              Semantics(
                liveRegion: true,
                child: Text(message, textAlign: TextAlign.center),
              ),
            TextButton.icon(
              onPressed: retry,
              icon: Icon(CakarIcons.resolve('refresh-cw')),
              label: Text(s.retryIdentity),
            ),
          ],
        ),
      ),
    );
  }
}
