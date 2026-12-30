import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../design_system/cakar_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/app_access.dart';
import 'identity_view_model.dart';

final _dismissedBuildProvider = NotifierProvider<_DismissedBuild, int?>(
  _DismissedBuild.new,
);

class _DismissedBuild extends Notifier<int?> {
  @override
  int? build() => null;

  void dismiss(int build) => state = build;
}

class OptionalUpdateNotice extends ConsumerWidget {
  const OptionalUpdateNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(identityViewModelProvider).value?.access;
    final dismissedBuild = ref.watch(_dismissedBuildProvider);
    if (access == null ||
        access.accessFor(androidBuild) != AppAccess.available ||
        access.latestBuild <= androidBuild ||
        access.latestBuild == dismissedBuild) {
      return const SizedBox.shrink();
    }

    final strings = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CakarIcon('download', label: strings.optionalUpdate),
        Text(access.updateMessage ?? strings.optionalUpdate),
        if (access.updateUrl case final Uri url) UpdateLink(url: url),
        TextButton(
          onPressed: () => ref
              .read(_dismissedBuildProvider.notifier)
              .dismiss(access.latestBuild),
          child: Text(strings.updateLater),
        ),
        const Divider(),
      ],
    );
  }
}

class UpdateLink extends StatelessWidget {
  const UpdateLink({required this.url, super.key});

  final Uri url;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return TextButton.icon(
      icon: Icon(CakarIcons.resolve('link')),
      label: Text(strings.copyUpdateLink),
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: url.toString()));
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(strings.updateLinkCopied)));
        }
      },
    );
  }
}
