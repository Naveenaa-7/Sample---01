import 'package:flutter/material.dart';

import '../models/accessibility_profile.dart';
import '../repositories/preferences_repository.dart';

class SettingsController extends ChangeNotifier {
  SettingsController({PreferencesRepository? repository})
      : _repository = repository ?? PreferencesRepository();

  final PreferencesRepository _repository;

  AccessibilityProfile _profile = const AccessibilityProfile();
  UiDisplaySettings _display = const UiDisplaySettings();
  bool _loaded = false;

  AccessibilityProfile get profile => _profile;
  UiDisplaySettings get display => _display;
  bool get isLoaded => _loaded;

  ThemeMode get themeMode {
    switch (_display.themePreference) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  Future<void> load() async {
    try {
      _profile = await _repository.loadProfile();
      _display = await _repository.loadDisplaySettings();
    } catch (_) {
      // Keep safe defaults if storage is unavailable.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> updateProfile(AccessibilityProfile next) async {
    _profile = next;
    notifyListeners();
    await _repository.saveProfile(next);
  }

  Future<void> updateDisplay(UiDisplaySettings next) async {
    _display = next;
    notifyListeners();
    await _repository.saveDisplaySettings(next);
  }

  Future<void> resetAll() async {
    _profile = const AccessibilityProfile();
    _display = const UiDisplaySettings();
    await _repository.saveProfile(_profile);
    await _repository.resetDisplaySettings();
    notifyListeners();
  }
}
