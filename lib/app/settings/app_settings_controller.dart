import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted language choices exposed in Settings.
enum AppLanguagePreference { system, english, arabic }

/// App-wide preferences that are not part of the traffic database.
///
/// Language and onboarding completion live in SharedPreferences so they are
/// available before the first frame and do not require a Drift migration.
class AppSettingsController extends ChangeNotifier {
  static const String languagePreferenceKey = 'app_language_preference_v1';
  static const String onboardingCompletedKey = 'onboarding_completed_v1';

  final SharedPreferences? _preferences;
  AppLanguagePreference _languagePreference;
  bool _onboardingCompleted;

  AppSettingsController._({
    SharedPreferences? preferences,
    AppLanguagePreference languagePreference = AppLanguagePreference.system,
    bool onboardingCompleted = false,
  })  : _preferences = preferences,
        _languagePreference = languagePreference,
        _onboardingCompleted = onboardingCompleted;

  /// Loads persisted preferences. Missing onboarding state means "not shown",
  /// and missing language override means "follow system default".
  static Future<AppSettingsController> load() async {
    final prefs = await SharedPreferences.getInstance();
    final storedLanguage = prefs.getString(languagePreferenceKey);
    final language = switch (storedLanguage) {
      'english' || 'en' => AppLanguagePreference.english,
      'arabic' || 'ar' => AppLanguagePreference.arabic,
      _ => AppLanguagePreference.system,
    };
    return AppSettingsController._(
      preferences: prefs,
      languagePreference: language,
      onboardingCompleted: prefs.getBool(onboardingCompletedKey) ?? false,
    );
  }

  /// Lightweight controller for widget tests and direct construction.
  ///
  /// Defaults to [onboardingCompleted] = true so existing tests built around
  /// [DormNetApp] do not suddenly gain an extra Dashboard card. Production
  /// code always uses [load], which defaults to false.
  factory AppSettingsController.inMemory({
    AppLanguagePreference languagePreference = AppLanguagePreference.system,
    bool onboardingCompleted = true,
  }) {
    return AppSettingsController._(
      languagePreference: languagePreference,
      onboardingCompleted: onboardingCompleted,
    );
  }

  AppLanguagePreference get languagePreference => _languagePreference;
  bool get onboardingCompleted => _onboardingCompleted;

  /// Concrete locale for an explicit choice; null means system resolution.
  Locale? get explicitLocale {
    switch (_languagePreference) {
      case AppLanguagePreference.system:
        return null;
      case AppLanguagePreference.english:
        return const Locale('en');
      case AppLanguagePreference.arabic:
        return const Locale('ar');
    }
  }

  /// Locale the app will actually render with, used for non-widget services
  /// (for example localized notification text).
  Locale get resolvedLocale {
    final explicit = explicitLocale;
    if (explicit != null) return explicit;
    return resolveSystemLocale();
  }

  /// Resolves the system preference to the first supported locale, else English.
  static Locale resolveSystemLocale() {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    for (final locale in dispatcher.locales) {
      if (locale.languageCode == 'ar') return const Locale('ar');
      if (locale.languageCode == 'en') return const Locale('en');
    }
    return const Locale('en');
  }

  Future<void> setLanguagePreference(AppLanguagePreference value) async {
    if (_languagePreference == value) return;
    _languagePreference = value;
    notifyListeners();
    final prefs = _preferences;
    if (prefs != null) {
      if (value == AppLanguagePreference.system) {
        // Selecting System removes the explicit override rather than storing a language.
        await prefs.remove(languagePreferenceKey);
      } else {
        await prefs.setString(languagePreferenceKey, value.name);
      }
    }
  }

  Future<void> completeOnboarding() async {
    if (_onboardingCompleted) return;
    _onboardingCompleted = true;
    notifyListeners();
    final prefs = _preferences;
    if (prefs != null) {
      await prefs.setBool(onboardingCompletedKey, true);
    }
  }

  /// Allows Settings to replay the lightweight first-launch intro.
  Future<void> resetOnboarding() async {
    if (!_onboardingCompleted) return;
    _onboardingCompleted = false;
    notifyListeners();
    final prefs = _preferences;
    if (prefs != null) {
      await prefs.setBool(onboardingCompletedKey, false);
    }
  }
}
