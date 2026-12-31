import '../../design_system/collection_loading.dart';
import '../../design_system/cakar_content_state.dart';

import 'dart:async';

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

final announcementClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

// Rebuild both routes at the next boundary, even if the app stays in front.
final _activeAnnouncements =
    Provider.autoDispose<AsyncValue<List<Announcement>>>((ref) {
      final now = ref.watch(announcementClockProvider)();
      return ref.watch(announcementsProvider).whenData((items) {
        DateTime? boundary;
        for (final item in items) {
          final next = item.startsAt.isAfter(now)
              ? item.startsAt
              : item.expiresAt;
          if (next != null &&
              next.isAfter(now) &&
              (boundary == null || next.isBefore(boundary))) {
            boundary = next;
          }
        }
        if (boundary != null) {
          final timer = Timer(boundary.difference(now), ref.invalidateSelf);
          ref.onDispose(timer.cancel);
        }
        return items
            .where((item) => item.isActive(now))
            .toList(growable: false);
      });
    });

class AnnouncementPanel extends ConsumerWidget {
  const AnnouncementPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    final data = ref.watch(_activeAnnouncements);
    return data.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => TextButton(
        onPressed: () => ref.invalidate(announcementsProvider),
        child: Text(s.announcementRetry),
      ),
      data: (visible) {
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
              MaterialPageRoute(builder: (_) => const AnnouncementList()),
            ),
          ),
        );
      },
    );
  }
}

class AnnouncementList extends ConsumerWidget {
  const AnnouncementList({super.key});

  String _period(BuildContext context, Announcement item) {
    final labels = MaterialLocalizations.of(context);
    String format(DateTime value) {
      final local = value.toLocal();
      final time = labels.formatTimeOfDay(
        TimeOfDay.fromDateTime(local),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );
      return '${labels.formatShortDate(local)} · $time';
    }

    final start = format(item.startsAt);
    return item.expiresAt == null
        ? AppLocalizations.of(context)!.announcementSince(start)
        : '$start – ${format(item.expiresAt!)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.announcementTitle)),
      body: SafeArea(
        child: ref
            .watch(_activeAnnouncements)
            .when(
              loading: () => CollectionLoading(label: s.announcementTitle),
              error: (_, _) => Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(announcementsProvider),
                  child: Text(s.announcementRetry),
                ),
              ),
              data: (visible) {
                if (visible.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      CakarContentState(
                        icon: 'bell',
                        message: s.announcementEmpty,
                      ),
                    ],
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: visible.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          s.noticeHeading,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      );
                    }
                    final item = visible[index - 1];
                    return Card(
                      child: ListTile(
                        title: Text(item.title),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _period(context, item),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(item.body),
                          ],
                        ),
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
