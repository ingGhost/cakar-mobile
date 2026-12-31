import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/design_system/cakar_icons.dart';
import 'package:cakar/features/catalog/data/catalog_repository.dart';
import 'package:cakar/features/catalog/presentation/catalog_screen.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
import 'package:cakar/features/transactions/presentation/transaction_view_model.dart';
import 'package:cakar/l10n/generated/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final class _Profile extends IdentityViewModel {
  @override
  Future<IdentityView> build() async => (
    stage: IdentityStage.profile,
    displayName: null,
    registrationAllowed: false,
    email: 'fixture@example.invalid',
    signedIn: true,
    timezone: 'Asia/Jakarta',
    access: AppAccessConfig.fromJson({
      'maintenance': false,
      'allow_registration': false,
      'min_supported_build': 1,
      'latest_build': 1,
    }),
  );
}

class _Catalog extends CatalogRepository {
  _Catalog() : super(PrivateApi(Dio(), (_) async => null));
  final queries = <CatalogFilter>[];
  final saved = <CatalogItem>[];
  @override
  Future<CatalogPage> list(CatalogFilter filter, int page) async {
    queries.add(filter);
    final row = CatalogItem(
      id: 'a',
      name: filter.kind.name,
      kind: filter.kind,
      icon: 'legacy',
      archived: false,
    );
    return (items: [row, ...saved], hasMore: page == 1);
  }

  @override
  Future<CatalogItem> save(
    CatalogKind kind, {
    CatalogItem? item,
    String? name,
    String? icon,
    String? action,
  }) async {
    final added = CatalogItem(
      id: 'added',
      name: name!,
      kind: kind,
      icon: icon!,
      archived: false,
    );
    saved.add(added);
    return added;
  }
}

void main() {
  testWidgets(
    'Picker prioritizes active type-specific suggestions without polluting search or pagination',
    (tester) async {
      final repository = _Catalog();
      CatalogItem item(
        String id, {
        CatalogKind kind = CatalogKind.expense,
        bool archived = false,
      }) => CatalogItem(
        id: id,
        name: id,
        icon: 'tag',
        kind: kind,
        archived: archived,
      );
      repository.saved.addAll([item('Middle'), item('Frequent')]);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            identityViewModelProvider.overrideWith(_Profile.new),
            catalogRepositoryProvider.overrideWith((ref) async => repository),
            suggestionsProvider(CatalogKind.expense).overrideWith(
              (ref) async => (
                categories: [
                  item('Wrong', kind: CatalogKind.income),
                  item('Old', archived: true),
                  item('Frequent'),
                  item('Frequent'),
                ],
                places: <CatalogItem>[],
                walletId: null,
              ),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CatalogScreen(pick: CatalogKind.expense),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Frequently used'), findsOneWidget);
      expect(find.text('Old'), findsNothing);
      expect(find.text('Wrong'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Frequent')).dy,
        lessThan(tester.getTopLeft(find.text('Middle')).dy),
      );
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.text('Frequent'), findsOneWidget);
      repository.saved.removeLast();
      await tester.enterText(find.byType(TextField), 'Middle');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(repository.queries.last.query, 'Middle');
      expect(find.text('Frequently used'), findsNothing);
      expect(find.text('Frequent'), findsNothing);
    },
  );

  testWidgets(
    'Category picker validates the icon, refreshes and deduplicates pages',
    (tester) async {
      final repository = _Catalog();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            identityViewModelProvider.overrideWith(_Profile.new),
            catalogRepositoryProvider.overrideWith((ref) async => repository),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CatalogScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(CakarIcons.resolve('tag')), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.text('expense'), findsOneWidget);
      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();
      expect(repository.queries.last.kind, CatalogKind.income);
      await tester.tap(find.byTooltip('Add'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Project');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repository.saved, isEmpty);
      await tester.tap(find.byTooltip('activity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repository.saved.single.icon, 'activity');
      expect(find.text('Project'), findsOneWidget);
    },
  );

  test('A mismatched category cannot be selected', () {
    expect(
      () => CatalogItem.parse({'type': 'expense'}, CatalogKind.income),
      throwsFormatException,
    );
  });

  test(
    'A timed-out merchant create keeps its key and repeated 401 signs out once',
    () async {
      final dio = Dio();
      final keys = <String>[];
      int rejected = 0;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            keys.add(options.headers['Idempotency-Key'] as String);
            if (keys.length == 1) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.receiveTimeout,
                ),
              );
            } else {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 401),
                ),
              );
            }
          },
        ),
      );
      final repo = CatalogRepository(
        PrivateApi(
          dio,
          (_) async => 'synthetic',
          onRejected: () async {
            rejected++;
          },
        ),
      );
      for (int i = 0; i < 2; i++) {
        await expectLater(
          repo.save(CatalogKind.merchant, name: 'A'),
          throwsA(isA<DioException>()),
        );
      }
      expect(keys, hasLength(3));
      expect(keys.toSet(), hasLength(1));
      expect(rejected, 1);
    },
  );
}
