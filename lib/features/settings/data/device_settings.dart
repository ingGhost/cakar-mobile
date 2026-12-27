import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Appearance = ({String? locale, String theme, bool hide});
typedef PinStatus = ({bool enabled, int seconds, bool exhausted});

final deviceSettingsProvider = Provider<DeviceSettings>(
  (_) => const DeviceSettings(),
);

class DeviceSettings {
  const DeviceSettings();

  static const _channel = MethodChannel('id.cakar.app/device');

  Future<Appearance> appearance() async {
    final settings = (await _channel.invokeMapMethod<String, Object?>(
      'readAppearance',
    ))!;
    return (
      locale: settings['locale'] as String?,
      theme: settings['theme'] as String,
      hide: settings['hide'] as bool,
    );
  }

  Future<void> saveAppearance(Appearance value) async {
    final ok = await _channel.invokeMethod<bool>('writeAppearance', {
      'locale': value.locale,
      'theme': value.theme,
      'hide': value.hide,
    });
    if (ok != true) throw StateError('Settings were not saved.');
  }

  Future<PinStatus> status(String owner) async {
    final state = (await _channel.invokeMapMethod<String, Object?>(
      'pinStatus',
      {'owner': owner},
    ))!;
    return (
      enabled: state['enabled'] as bool,
      seconds: state['seconds'] as int? ?? 0,
      exhausted: state['exhausted'] as bool? ?? false,
    );
  }

  Future<void> setPin(String owner, String pin, int seconds) =>
      _channel.invokeMethod<void>('setPin', {
        'owner': owner,
        'pin': pin,
        'seconds': seconds,
      });

  Future<String?> verify(String owner, String pin) =>
      _channel.invokeMethod<String>('verifyPin', {'owner': owner, 'pin': pin});

  Future<void> clear(String owner) =>
      _channel.invokeMethod<void>('clearPin', {'owner': owner});
}
