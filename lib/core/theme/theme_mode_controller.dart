import 'package:flutter/material.dart';

import 'theme_mode_storage.dart';

/// Reactive controller managing the global [ThemeMode] (`system`, `light`,
/// `dark`) and persisting changes locally via [ThemeModeStorage].
class ThemeModeController extends ChangeNotifier {
  final ThemeModeStorage _storage;

  ThemeMode _themeMode;
  bool _isLoaded = false;
  int _mutationVersion = 0;

  ThemeModeController({
    required ThemeModeStorage storage,
    ThemeMode initialThemeMode = ThemeMode.system,
  })  : _storage = storage,
        _themeMode = initialThemeMode;

  /// Current active [ThemeMode]. Defaults to [ThemeMode.system].
  ThemeMode get themeMode => _themeMode;

  /// True once the initial persisted preference load has completed.
  bool get isLoaded => _isLoaded;

  /// Loads the persisted [ThemeMode] from local storage.
  ///
  /// If [setThemeMode] is called while [load] is in flight, the newer explicit
  /// user selection wins over the stale disk read.
  Future<void> load() async {
    final versionAtStart = _mutationVersion;
    final persisted = await _storage.readThemeMode();
    if (_mutationVersion != versionAtStart) {
      _isLoaded = true;
      return;
    }
    final changed = _themeMode != persisted;
    _themeMode = persisted;
    _isLoaded = true;
    if (changed) {
      notifyListeners();
    }
  }

  /// Updates the active [ThemeMode] immediately and persists the preference.
  Future<void> setThemeMode(ThemeMode mode) async {
    _mutationVersion++;
    _isLoaded = true;
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
    await _storage.writeThemeMode(mode);
  }
}
