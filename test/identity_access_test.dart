import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/features/identity/data/identity_repository.dart';
import 'package:cakar/features/identity/presentation/identity_screen.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AppAccessConfig config({bool maintenance = false, int minimum = 1}) =>
    AppAccessConfig.fromJson({
      'maintenance': maintenance,
      'maintenance_message': 'Uji pemeliharaan',
      'allow_registration': true,
      'min_supported_build': minimum,
      'latest_build': androidBuild + 1,
    });

const screen = MaterialApp(
  locale: Locale('id'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  home: IdentityScreen(),
);

final class OptionalUpdateModel extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.login,
    registrationAllowed: true,
    email: null,
    signedIn: false,
    access: config(),
  );
}

void main() {
  testWidgets(
    'Maintenance wins before authentication and retry shows required update',
    (tester) async {
      var revision = config(maintenance: true, minimum: androidBuild + 1);
      var identityRequested = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appAccessLoaderProvider.overrideWithValue(() async => revision),
            identityRepositoryProvider.overrideWith((ref) {
              identityRequested = true;
              throw StateError(
                'A blocked screen must not initialize Firebase.',
              );
            }),
          ],
          child: screen,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Uji pemeliharaan'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Nanti'), findsNothing);

      revision = config(minimum: androidBuild + 1);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Pembaruan wajib'), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Nanti'), findsNothing);
      expect(identityRequested, isFalse);
    },
  );

  testWidgets(
    'An optional update can be dismissed while login remains available',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            identityViewModelProvider.overrideWith(OptionalUpdateModel.new),
          ],
          child: screen,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Versi baru tersedia.'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      await tester.tap(find.text('Nanti'));
      await tester.pumpAndSettle();
      expect(find.text('Versi baru tersedia.'), findsNothing);
      expect(find.byType(TextFormField), findsNWidgets(2));
    },
  );
}
