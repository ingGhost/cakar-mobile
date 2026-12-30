import 'package:cakar/core/network/pending_transaction_keys.dart';
import 'package:cakar/core/network/private_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('id.cakar.app/device');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final pending = <String, String>{};
  final sent = <String>[];
  int? responseStatus;
  Map<String, Object?>? problem;

  setUp(() {
    pending.clear();
    sent.clear();
    responseStatus = null;
    problem = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      final arguments = Map<String, String>.from(call.arguments as Map);
      final intent = arguments['intent']!;
      final key = arguments['key']!;
      if (call.method == 'acquirePendingTransaction') {
        return pending.putIfAbsent(intent, () => key);
      }
      if (call.method == 'resolvePendingTransaction' &&
          pending[intent] == key) {
        pending.remove(intent);
        return null;
      }
      throw StateError('Unexpected call.');
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  PrivateApi start({
    String uid = 'synthetic-user',
    String origin = 'https://one.example.invalid',
  }) {
    final dio = Dio(BaseOptions(baseUrl: origin));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          sent.add(request.headers['Idempotency-Key'] as String);
          final status = responseStatus;
          if (status != 200) {
            handler.reject(
              DioException(
                requestOptions: request,
                type: status == null
                    ? DioExceptionType.receiveTimeout
                    : DioExceptionType.badResponse,
                response: status == null
                    ? null
                    : Response(
                        requestOptions: request,
                        statusCode: status,
                        data: problem,
                      ),
              ),
            );
          } else {
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: status,
                data: {
                  'data': {'id': 'same-result'},
                },
              ),
            );
          }
        },
      ),
    );
    return PrivateApi(
      dio,
      (_) async => 'test-only',
      transactionKeys: AndroidPendingTransactionKeys(origin: origin, uid: uid),
    );
  }

  Future<Map<String, dynamic>> send(
    PrivateApi api,
    String proposed, {
    Map<String, Object?>? payload,
  }) => api.mutate(
    'POST',
    '/api/v1/transactions',
    payload ?? {'kind': 'expense', 'amount': '3000'},
    proposed,
    null,
  );

  test('ambiguous manual write replays from a new session object and clears after success', () async {
    await expectLater(send(start(), 'original'), throwsA(isA<DioException>()));
    responseStatus = 200;
    await send(
      start(),
      'regenerated',
      payload: {'amount': '3000', 'kind': 'expense'},
    );
    await send(start(), 'intentional-next');
    expect(sent, ['original', 'original', 'intentional-next']);
    expect(pending, isEmpty);
  });

  test(
    'a different account, API origin, or payload cannot reuse another intent',
    () async {
      await expectLater(
        send(start(), 'original'),
        throwsA(isA<DioException>()),
      );
      responseStatus = 200;
      await send(start(uid: 'other'), 'other-user');
      await send(start(origin: 'https://two.example.invalid'), 'other-origin');
      await send(
        start(),
        'changed-amount',
        payload: {'kind': 'expense', 'amount': '4000'},
      );
      expect(sent, [
        'original',
        'other-user',
        'other-origin',
        'changed-amount',
      ]);
      expect(pending.values, ['original']);
    },
  );

  test(
    'a definitive first validation failure does not occupy an unresolved slot',
    () async {
      responseStatus = 422;
      await expectLater(
        send(start(), 'validation'),
        throwsA(isA<DioException>()),
      );
      expect(pending, isEmpty);
    },
  );

  test(
    'a 422 preview retains the key bound to the confirmation token',
    () async {
      final api = start();
      responseStatus = 422;
      problem = {'confirmation_token': 'proof'};
      const data = {'principal': '7000'};
      const path = '/api/v1/debts/loan/payments';
      await expectLater(
        api.mutate('POST', path, data, 'preview', null),
        throwsA(isA<DioException>()),
      );
      expect(pending, isEmpty);
      responseStatus = null;
      await expectLater(
        api.mutate('POST', path, data, 'new', 'proof'),
        throwsA(isA<DioException>()),
      );
      responseStatus = 200;
      await start().mutate('POST', path, data, 'after-restart', null);
      expect(sent, ['preview', 'preview', 'preview']);
      expect(pending, isEmpty);
    },
  );

  test('financial mutations survive interrupted responses without sharing keys across routes', () async {
    const routes = [
      'wallets',
      'transfers',
      'adjustments',
      'debts',
      'debts/id/payments',
      'bill-templates/id/early-payoff',
      'bill-occurrences/id/link',
      'bill-payments/id/cancel',
    ];
    for (final route in routes) {
      await expectLater(
        start().mutate(
          'POST',
          '/api/v1/$route',
          {
            'allocations': [
              {'revision': 1, 'amount': '500'},
            ],
          },
          route,
          null,
        ),
        throwsA(isA<DioException>()),
      );
    }
    responseStatus = 200;
    for (final route in routes) {
      await start().mutate(
        'POST',
        '/api/v1/$route',
        {
          'allocations': [
            {'amount': '500', 'revision': 1},
          ],
        },
        'new',
        null,
      );
    }
    expect(sent, [...routes, ...routes]);
    expect(pending, isEmpty);
  });
}
