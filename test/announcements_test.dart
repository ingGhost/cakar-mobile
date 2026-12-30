import 'package:cakar/features/announcements/announcement_panel.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'An active announcement opens details and expired messages stay hidden',
    (tester) async {
      final now = DateTime.now();
      Announcement item(String title, DateTime expiry) => Announcement.fromJson(
        {
          'title': title,
          'body': 'Synthetic details for $title',
          'starts_at': now.subtract(const Duration(hours: 2)).toIso8601String(),
          'expires_at': expiry.toIso8601String(),
        },
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            announcementsProvider.overrideWith(
              (_) async => [
                item('Expired', now.subtract(const Duration(hours: 1))),
                item('Active', now.add(const Duration(hours: 1))),
              ],
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: AnnouncementPanel()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Expired'), findsNothing);
      await tester.tap(find.text('Announcements'));
      await tester.pumpAndSettle();
      expect(find.text('Synthetic details for Active'), findsOneWidget);
      expect(find.text('Expired'), findsNothing);
    },
  );

  testWidgets('expiry updates the open detail and the dashboard together', (
    tester,
  ) async {
    final start = DateTime(2026, 12, 30, 9);
    var now = start;
    final end = start.add(const Duration(minutes: 2));
    var reads = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          announcementClockProvider.overrideWithValue(() => now),
          announcementsProvider.overrideWith((_) async {
            reads++;
            return [
              Announcement.fromJson({
                'title': 'Limited',
                'body': 'Temporary',
                'starts_at': start.toIso8601String(),
                'expires_at': end.toIso8601String(),
              }),
              Announcement.fromJson({
                'title': 'Ongoing',
                'body': 'No expiry',
                'starts_at': start.toIso8601String(),
              }),
            ];
          }),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: AnnouncementPanel()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Announcements'));
    await tester.pumpAndSettle();
    expect(find.textContaining('9:02'), findsOneWidget);
    expect(find.textContaining('Since '), findsOneWidget);
    now = end;
    await tester.pump(const Duration(minutes: 2));
    await tester.pumpAndSettle();
    expect(find.text('Temporary'), findsNothing);
    expect(find.text('No expiry'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Ongoing'), findsOneWidget);
    expect(find.text('Limited'), findsNothing);
    expect(reads, 1);
  });
}
