import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/private_api.dart';
import '../../design_system/cakar_icons.dart';
import '../../l10n/generated/app_localizations.dart';

final announcementsProvider = FutureProvider.autoDispose<List<Announcement>>((
  ref,
) async {
  final api = await ref.watch(privateApiProvider.future);
  final response = await api.request('GET', '/api/v1/announcements');
  return (response['data'] as List)
      .cast<Map<String, dynamic>>()
      .map(Announcement.fromJson)
      .toList(growable: false);
}, retry: (_, _) => null);

class Announcement {
  Announcement.fromJson(Map<String, dynamic> row)
    : title = row['title'] as String,
      body = row['body'] as String,
      startsAt = DateTime.parse(row['starts_at'] as String),
      expiresAt = row['expires_at'] == null
          ? null
          : DateTime.parse(row['expires_at'] as String);

  final String title, body;
  final DateTime startsAt;
  final DateTime? expiresAt;

  bool isActive(DateTime now) =>
      !startsAt.isAfter(now) && (expiresAt?.isAfter(now) ?? true);
}

class AnnouncementPanel extends ConsumerWidget {
  const AnnouncementPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final data = ref.watch(announcementsProvider);
    return data.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => TextButton(
        onPressed: () => ref.invalidate(announcementsProvider),
        child: Text(s.announcementRetry),
      ),
      data: (items) {
        final now = DateTime.now();
        final visible = items
            .where((item) => item.isActive(now))
            .toList(growable: false);
        if (visible.isEmpty) return const SizedBox.shrink();
        return Card(
          child: ListTile(
            title: Text(s.announcementTitle),
            subtitle: Text(
              visible.first.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            leading: Icon(CakarIcons.resolve('bell')),
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => const _AnnouncementList()),
            ),
          ),
        );
      },
    );
  }
}

class _AnnouncementList extends ConsumerWidget {
  const _AnnouncementList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.announcementTitle)),
      body: SafeArea(
        child: ref
            .watch(announcementsProvider)
            .when(
              loading: () => Center(
                child: CircularProgressIndicator(semanticsLabel: s.authLoading),
              ),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(announcementsProvider),
                  child: Text(s.announcementRetry),
                ),
              ),
              data: (items) {
                final now = DateTime.now();
                final visible = items
                    .where((item) => item.isActive(now))
                    .toList(growable: false);
                if (visible.isEmpty) {
                  return Center(child: Text(s.announcementEmpty));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final item = visible[index];
                    return Card(
                      child: ListTile(
                        title: Text(item.title),
                        subtitle: Text(item.body),
                      ),
                    );
                  },
                );
              },
            ),
      ),
    );
  }
}
