import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Persistence contract for the user's selected [ThemeMode].
abstract interface class ThemeModeStorage {
  Future<ThemeMode> readThemeMode();
  Future<void> writeThemeMode(ThemeMode mode);

  static ThemeMode parse(String? raw) {
    return switch (raw?.trim().toLowerCase()) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String serialize(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }
}

/// Persists the selected [ThemeMode] locally in Android `SharedPreferences`
/// via the existing `com.dormnet/device` [MethodChannel].
///
/// Defaults safely to [ThemeMode.system] when unset, malformed, or running in
/// hostless test environments.
class NativePrefsThemeModeStorage implements ThemeModeStorage {
  static const MethodChannel _defaultChannel = MethodChannel(
    'com.dormnet/device',
  );

  final MethodChannel _channel;

  const NativePrefsThemeModeStorage({MethodChannel? channel})
      : _channel = channel ?? _defaultChannel;

  @override
  Future<ThemeMode> readThemeMode() async {
    try {
      final raw = await _channel.invokeMethod<String>('getThemeMode');
      return ThemeModeStorage.parse(raw);
    } on MissingPluginException {
      return ThemeMode.system;
    } on PlatformException {
      return ThemeMode.system;
    } catch (_) {
      return ThemeMode.system;
    }
  }

  @override
  Future<void> writeThemeMode(ThemeMode mode) async {
    try {
      await _channel.invokeMethod<bool>(
        'setThemeMode',
        <String, dynamic>{'mode': ThemeModeStorage.serialize(mode)},
      );
    } on MissingPluginException {
      // No-op in hostless test runs where no platform handler is registered.
    } on PlatformException {
      // Preserve in-memory theme state even if native persistence fails.
    }
  }
}

/// In-memory [ThemeModeStorage] for isolated unit and widget tests.
class InMemoryThemeModeStorage implements ThemeModeStorage {
  ThemeMode _stored;

  InMemoryThemeModeStorage([this._stored = ThemeMode.system]);

  ThemeMode get current => _stored;

  @override
  Future<ThemeMode> readThemeMode() async => _stored;

  @override
  Future<void> writeThemeMode(ThemeMode mode) async {
    _stored = mode;
  }
}
