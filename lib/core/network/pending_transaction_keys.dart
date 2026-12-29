import 'dart:convert';

import 'package:flutter/services.dart';

abstract interface class PendingTransactionKeys {
  Future<String> acquire(String intent, String proposedKey);
  Future<void> resolve(String intent, String key);
}

final class AndroidPendingTransactionKeys implements PendingTransactionKeys {
  const AndroidPendingTransactionKeys({
    required this.origin,
    required this.uid,
  });

  static const _channel = MethodChannel('id.cakar.app/device');
  final String origin, uid;

  Map<String, String> _arguments(String intent, String key) => {
    'intent': jsonEncode([origin, uid, intent]),
    'key': key,
  };

  @override
  Future<String> acquire(String intent, String proposedKey) async {
    final key = await _channel.invokeMethod<String>(
      'acquirePendingTransaction',
      _arguments(intent, proposedKey),
    );
    if (key == null) throw StateError('Pending transaction key unavailable.');
    return key;
  }

  @override
  Future<void> resolve(String intent, String key) => _channel
      .invokeMethod<void>('resolvePendingTransaction', _arguments(intent, key));
}
