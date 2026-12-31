import 'dart:typed_data';
import 'dart:convert';

import 'package:cakar/features/transactions/data/receipt_picker.dart';
import 'package:cakar/features/transactions/data/transaction_repository.dart';
import 'package:cakar/features/transactions/presentation/history_screen.dart';
import 'package:cakar/features/transactions/presentation/receipt_editor.dart';
import 'package:cakar/features/wallets/presentation/wallet_view_model.dart';
import 'package:cakar/features/wallets/data/wallet_repository.dart';
import 'package:cakar/features/identity/data/app_access.dart';
import 'package:cakar/core/network/private_api.dart';
import 'package:cakar/features/bills/presentation/bill_screen.dart';
import 'package:cakar/features/debts/presentation/debt_screen.dart';
import 'package:cakar/features/catalog/data/catalog_repository.dart';
import 'package:cakar/features/identity/presentation/identity_view_model.dart';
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

Entry entry(String id, {bool linked = false, bool bill = false}) =>
    Entry.fromJson({
      'id': id,
      'kind': bill ? 'bill_payment' : 'expense',
      'amount': '50000',
      'revision': 1,
      'effective_date': '2026-12-26',
      'source_kind': bill ? 'bill_payment' : 'manual',
      'wallet_id': 'wallet',
      'category_id': 'category',
      'category_name': 'Lunch',
      'wallet_name': 'Cash',
      'linked': linked,
    });

class _Picker extends ReceiptPicker {
  @override
  Future<Uint8List?> pick({required bool camera}) async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );
}

class _Transactions extends TransactionRepository {
  _Transactions() : super(PrivateApi(Dio(), (_) async => null));
  Entry? single;
  bool failHistory = false;
  bool emptyHistory = false;
  bool conflict = false;
  bool offline = false;
  final inputs = <Map<String, Object?>>[];
  final filters = <HistoryFilter>[];
  final uploads = <String>[];
  @override
  Future<void> attach(Entry row, Uint8List bytes, String key) async {
    uploads.add(key);
    if (uploads.length == 1) throw StateError('Interrupted');
  }

  @override
  Future<HistoryPage> history(HistoryFilter filter, String? cursor) async {
    filters.add(filter);
    if (emptyHistory || filter.query == 'Missing') {
      return (income: '0', expense: '0', items: <Entry>[], next: null);
    }
    if (failHistory) throw StateError('Interrupted');
    return (
      income: '0',
      expense: '9223372036854775808',
      items: cursor == null
          ? [single ?? entry('a')]
          : [entry('a'), entry('b'), entry('c', bill: true)],
      next: cursor == null ? 'cursor' : null,
    );
  }

  @override
  Future<Suggestions> suggestions(CatalogKind type) async => (
    categories: [
      CatalogItem(
        id: 'category',
        name: 'Lunch',
        kind: type,
        icon: 'coffee',
        archived: false,
      ),
    ],
    places: <CatalogItem>[],
    walletId: 'wallet',
  );
  @override
  Future<Entry> write(
    Map<String, Object?> input, {
    Entry? prior,
    bool cancel = false,
    String? confirmation,
  }) async {
    inputs.add(input);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: RequestOptions(path: '/transactions'),
        reason: 'offline',
      );
    }
    if (conflict) {
      final request = RequestOptions(path: '/transactions/${prior!.id}');
      throw DioException.badResponse(
        statusCode: 409,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 409,
          data: {'code': 'REVISION_CONFLICT'},
        ),
      );
    }
    return entry('new');
  }
}

Future<void> _launch(
  WidgetTester tester,
  _Transactions server, {
  WalletRepository? wallets,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletAccessProvider.overrideWith(
          (ref) async => WalletAccess.fromJson([
            {'key': 'wallets.create', 'allowed': true},
          ]),
        ),
        if (wallets != null)
          walletRepositoryProvider.overrideWith((ref) async => wallets),
        receiptPickerProvider.overrideWithValue(_Picker()),
        identityViewModelProvider.overrideWith(_Profile.new),
        transactionRepositoryProvider.overrideWith((ref) async => server),
        walletDetailProvider.overrideWith(
          (ref, id) async => (
            wallet: Wallet.fromJson({
              'id': id,
              'name': 'Cash',
              'balance': '100000',
              'opening_date': '2026-01-01',
              'type': 'cash',
              'archived': false,
              'revision': 1,
            }),
            openingBalance: '100000',
            history: <Map<String, dynamic>>[],
          ),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final offline in [false, true]) {
    testWidgets(
      '${offline ? "Connection loss" : "Revision conflict"} keeps the draft without resending or reporting success',
      (tester) async {
        final server = _Transactions()
          ..conflict = !offline
          ..offline = offline;
        await _launch(tester, server);
        await tester.tap(find.text('Lunch'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        final notes = find.widgetWithText(TextField, 'Notes (optional)');
        await tester.ensureVisible(notes);
        await tester.enterText(notes, 'Keep my draft');
        await tester.ensureVisible(find.text('Save'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            offline
                ? 'Transaction unconfirmed. Reconnect and check history before retrying.'
                : 'This entry changed. Refresh history.',
          ),
          findsOneWidget,
        );
        expect(find.text('Transaction saved'), findsNothing);
        expect(find.text('Keep my draft'), findsOneWidget);
        expect(server.inputs.single['note'], 'Keep my draft');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          find.text('Discard unsaved transaction changes?'),
          findsOneWidget,
        );
        expect(server.inputs, hasLength(1));
      },
    );
  }
  testWidgets('An empty period is distinct from an unmatched search', (
    tester,
  ) async {
    final server = _Transactions()..emptyHistory = true;
    await _launch(tester, server);
    expect(find.text('No transactions in this period'), findsOneWidget);
    expect(find.text('No matches'), findsNothing);
    server.emptyHistory = false;
    await tester.enterText(find.byType(TextField), 'Missing');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('No transactions in this period'), findsNothing);
    expect(find.text('No matches'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('No matches')).flagsCollection.isLiveRegion,
      isTrue,
    );
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);
    expect(find.text('Missing'), findsNothing);
    expect(server.filters.map((filter) => filter.query), ['', 'Missing', '']);
  });

  testWidgets('Retry preserves the first page and does not duplicate rows', (
    tester,
  ) async {
    final server = _Transactions()..failHistory = true;
    await _launch(tester, server);
    final retry = find.text('Could not load transaction history. Try again');
    expect(retry, findsOneWidget);
    server.failHistory = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);
    server.failHistory = true;
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.text('Lunch'), findsOneWidget);
    expect(retry, findsOneWidget);
    server.failHistory = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(retry, findsNothing);
    expect(find.text('Lunch'), findsNWidgets(2));
    expect(server.filters, hasLength(4));
  });

  testWidgets('Reversing an entry confirms cancellation instead of saving', (
    tester,
  ) async {
    final server = _Transactions();
    await _launch(tester, server);
    await tester.tap(find.text('Lunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel transaction'));
    await tester.pumpAndSettle();
    expect(server.inputs, isEmpty);
    await tester.tap(
      find.descendant(
        of: find.byType(ListView),
        matching: find.text('Cancel transaction'),
      ),
    );
    await tester.pumpAndSettle();
    expect(server.inputs, hasLength(1));
    expect(find.text('Transaction cancelled'), findsOneWidget);
    expect(find.text('Transaction saved'), findsNothing);
  });

  testWidgets('Floating history search label clears the app bar at 320 dp', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _launch(tester, _Transactions());
    await tester.enterText(find.byType(TextField), 'Lunch');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Search notes or places')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(find.byType(AppBar)).dy),
    );
  });

  testWidgets('Creating a wallet preserves the draft until explicit discard', (
    tester,
  ) async {
    final server = _Transactions();
    final dio = Dio();
    var writes = 0;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/api/v1/wallets');
          final create = options.method == 'POST';
          if (create) writes++;
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: create ? 201 : 200,
              data: {
                'data': create
                    ? <String, dynamic>{
                        ...options.data as Map<String, dynamic>,
                        'id': 'new',
                        'balance': '0',
                        'archived': false,
                        'revision': 1,
                      }
                    : [],
                'meta': {'total_balance': '0', 'has_more': false},
              },
            ),
          );
        },
      ),
    );
    await _launch(
      tester,
      server,
      wallets: WalletRepository(PrivateApi(dio, (_) async => 'fixture')),
    );
    Future<void> tap(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await tap('New transaction');
    await tester.enterText(find.byType(TextField).first, '24000');
    await tap('Cash');
    await tap('Add wallet');
    await tester.enterText(find.byType(TextFormField).first, 'Spare cash');
    await tap('Save');
    expect(writes, 1);
    expect(find.text('Spare cash'), findsOneWidget);
    expect(find.text('24000'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Cancel');
    expect(find.text('Spare cash'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Discard');
    expect(find.text('New transaction'), findsOneWidget);
    expect(server.inputs, isEmpty);
  });

  for (final bill in [true, false]) {
    testWidgets(
      'source opens exact ${bill ? 'bill period' : 'loan'} from a loan repayment',
      (tester) async {
        final server = _Transactions()
          ..single = Entry.fromJson({
            'id': 'cash',
            'kind': 'debt_payment',
            'amount': '400',
            'effective_date': '2026-12-01',
            'source_kind': 'debt_payment',
            'revision': 1,
            'debt_id': 'loan',
            'source_id': 'repayment',
            if (bill) 'bill_occurrence_id': 'period',
          });
        await _launch(tester, server);
        await tester.tap(find.text('Payment history'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(bill ? 'Bills' : 'Loans'));
        await tester.pumpAndSettle();
        if (bill) {
          expect(
            tester.widget<BillDetail>(find.byType(BillDetail)).id,
            'period',
          );
        } else {
          expect(tester.widget<DebtDetail>(find.byType(DebtDetail)).id, 'loan');
        }
      },
    );
  }

  test(
    'Linked source cannot be edited or canceled by a manual command',
    () async {
      final repo = TransactionRepository(PrivateApi(Dio(), (_) async => null));
      expect(entry('a', linked: true).editable, isFalse);
      await expectLater(
        repo.write({}, prior: entry('a', linked: true), cancel: true),
        throwsStateError,
      );
    },
  );

  testWidgets(
    'Server totals are not recomputed across pages and search changes the cursor scope',
    (tester) async {
      final server = _Transactions();
      await _launch(tester, server);
      expect(find.textContaining('9,223,372,036,854,775,808'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.text('Lunch'), findsNWidgets(2));
      expect(find.text('Filtered manual transactions'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -230));
      await tester.pumpAndSettle();
      expect(find.text('Bills · Lunch'), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.textContaining('9,223,372,036,854,775,808'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'eat');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(server.filters.last.query, 'eat');
      expect(find.text('Lunch'), findsOneWidget);
    },
  );

  testWidgets(
    'First entry uses suggested wallet, category and exact IDR, place optional',
    (tester) async {
      final server = _Transactions();
      await _launch(tester, server);
      await tester.tap(find.text('New transaction'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '0');
      await tester.scrollUntilVisible(
        find.text('Save'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(server.inputs, isEmpty);
      await tester.enterText(find.byType(TextField).first, '70000');
      await tester.tap(find.text('Lunch'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Save'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(server.inputs.single, containsPair('amount', '70000'));
      expect(server.inputs.single, containsPair('wallet_id', 'wallet'));
      expect(server.inputs.single, containsPair('merchant_id', null));
      expect(server.inputs.single, containsPair('category_id', 'category'));
    },
  );

  test(
    '401 rebuilds multipart once with stable key and exact attachment revision',
    () async {
      final dio = Dio();
      final requests = <RequestOptions>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requests.add(options);
            if (requests.length == 1) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  response: Response(requestOptions: options, statusCode: 401),
                ),
              );
            } else {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: <String, dynamic>{},
                ),
              );
            }
          },
        ),
      );
      final repo = TransactionRepository(
        PrivateApi(dio, (refresh) async => refresh ? 'second' : 'first'),
      );
      final row = Entry.fromJson({
        'id': 'a',
        'revision': 1,
        'amount': '10',
        'kind': 'income',
        'effective_date': '2026-12-26',
        'source_kind': 'manual',
        'receipt': {'id': 'photo', 'revision': 2},
      });
      await repo.attach(row, Uint8List.fromList([255, 216, 255]), 'stable');
      expect(requests, hasLength(2));
      expect(requests.first.data, isNot(same(requests.last.data)));
      for (final req in requests) {
        expect(req.headers['If-Match'], '"photo:2"');
        expect(req.headers['Idempotency-Key'], 'stable');
        expect((req.data as FormData).fields.single.value, '2');
        expect((req.data as FormData).files.single.key, 'file');
      }
      expect(requests.last.headers['Authorization'], 'Bearer second');
    },
  );
  testWidgets('Receipt card previews, replaces and removes an unsaved photo', (
    tester,
  ) async {
    Uint8List? draft;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          receiptPickerProvider.overrideWithValue(_Picker()),
          interruptedReceiptProvider.overrideWith((_) async => true),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => PhotoChoice(
                bytes: draft,
                select: (bytes) => setState(() => draft = bytes),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final interrupted = find.text(
      'The previous photo selection was interrupted. Choose a photo again for this transaction.',
    );
    expect(interrupted, findsOneWidget);
    expect(draft, isNull);
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(interrupted, findsNothing);
    final original = draft;
    expect(original, isNotNull);

    await tester.tap(find.byType(ReceiptThumbnail));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Replace photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(draft, isNot(same(original)));

    await tester.tap(find.text('Delete photo'));
    await tester.pumpAndSettle();
    expect(draft, isNull);
    expect(find.byType(ReceiptThumbnail), findsNothing);
    expect(find.text('Gallery'), findsOneWidget);
  });

  testWidgets(
    'A failed receipt retries only the upload, with the original key',
    (tester) async {
      final server = _Transactions();
      await _launch(tester, server);
      Future<void> press(String label) async {
        final target = find.text(label);
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            target,
            150,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await press('New transaction');
      await tester.enterText(find.byType(TextField).first, '15000');
      await press('Lunch');
      await press('Optional details');
      await press('Gallery');
      await press('Save');
      expect(find.textContaining('Photo upload unconfirmed'), findsOneWidget);
      expect(server.inputs, hasLength(1));
      await press('Try again');
      expect(server.inputs, hasLength(1));
      expect(server.uploads, hasLength(2));
      expect(server.uploads.toSet(), hasLength(1));
      expect(find.text('New transaction'), findsOneWidget);
    },
  );
}
