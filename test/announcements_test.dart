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
}
