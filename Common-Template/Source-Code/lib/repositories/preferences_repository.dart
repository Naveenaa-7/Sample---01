import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../data/database_helper.dart';
import '../models/accessibility_profile.dart';

enum AppThemePreference {
  system('System default'),
  light('Light'),
  dark('Dark');

  const AppThemePreference(this.label);
  final String label;

  static AppThemePreference fromKey(String? key) =>
      AppThemePreference.values.firstWhere(
        (e) => e.name == key,
        orElse: () => AppThemePreference.system,
      );
}

class UiDisplaySettings {
  const UiDisplaySettings({
    this.themePreference = AppThemePreference.system,
    this.highContrast = false,
    this.reducedMotion = false,
    this.textScale = 1.0,
    this.locationPermissionOptIn = false,
    this.tripRemindersEnabled = true,
    this.accessAlertsEnabled = true,
    this.preferTextOnlyExplore = false,
    this.offlineModeSimulated = false,
  });

  final AppThemePreference themePreference;
  final bool highContrast;
  final bool reducedMotion;
  final double textScale;
  final bool locationPermissionOptIn;
  final bool tripRemindersEnabled;
  final bool accessAlertsEnabled;
  final bool preferTextOnlyExplore;
  final bool offlineModeSimulated;

  UiDisplaySettings copyWith({
    AppThemePreference? themePreference,
    bool? highContrast,
    bool? reducedMotion,
    double? textScale,
    bool? locationPermissionOptIn,
    bool? tripRemindersEnabled,
    bool? accessAlertsEnabled,
    bool? preferTextOnlyExplore,
    bool? offlineModeSimulated,
  }) {
    return UiDisplaySettings(
      themePreference: themePreference ?? this.themePreference,
      highContrast: highContrast ?? this.highContrast,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      textScale: textScale ?? this.textScale,
      locationPermissionOptIn:
          locationPermissionOptIn ?? this.locationPermissionOptIn,
      tripRemindersEnabled: tripRemindersEnabled ?? this.tripRemindersEnabled,
      accessAlertsEnabled: accessAlertsEnabled ?? this.accessAlertsEnabled,
      preferTextOnlyExplore:
          preferTextOnlyExplore ?? this.preferTextOnlyExplore,
      offlineModeSimulated: offlineModeSimulated ?? this.offlineModeSimulated,
    );
  }
}

class PreferencesRepository {
  PreferencesRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;
  AccessibilityProfile _webProfile = const AccessibilityProfile();

  static const _kTheme = 'ui_theme_pref';
  static const _kHighContrast = 'ui_high_contrast';
  static const _kReducedMotion = 'ui_reduced_motion';
  static const _kTextScale = 'ui_text_scale';
  static const _kLocationOptIn = 'privacy_location_opt_in';
  static const _kTripReminders = 'alerts_trip_reminders';
  static const _kAccessAlerts = 'alerts_access_changes';
  static const _kTextOnly = 'ui_prefer_text_only';
  static const _kOfflineSim = 'debug_offline_sim';

  Future<AccessibilityProfile> loadProfile() async {
    final db = await _dbHelper.database;
    if (db == null) return _webProfile;
    final rows = await db.query(
      'accessibility_profile',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return const AccessibilityProfile();
    return AccessibilityProfile.fromDbMap(rows.first);
  }

  Future<void> saveProfile(AccessibilityProfile profile) async {
    final db = await _dbHelper.database;
    if (db == null) {
      _webProfile = profile;
      return;
    }
    await db.insert(
      'accessibility_profile',
      profile.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<UiDisplaySettings> loadDisplaySettings() async {
    final prefs = await SharedPreferences.getInstance();
    return UiDisplaySettings(
      themePreference: AppThemePreference.fromKey(prefs.getString(_kTheme)),
      highContrast: prefs.getBool(_kHighContrast) ?? false,
      reducedMotion: prefs.getBool(_kReducedMotion) ?? false,
      textScale: (prefs.getDouble(_kTextScale) ?? 1.0).clamp(1.0, 2.0),
      locationPermissionOptIn: prefs.getBool(_kLocationOptIn) ?? false,
      tripRemindersEnabled: prefs.getBool(_kTripReminders) ?? true,
      accessAlertsEnabled: prefs.getBool(_kAccessAlerts) ?? true,
      preferTextOnlyExplore: prefs.getBool(_kTextOnly) ?? false,
      offlineModeSimulated: prefs.getBool(_kOfflineSim) ?? false,
    );
  }

  Future<void> saveDisplaySettings(UiDisplaySettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, s.themePreference.name);
    await prefs.setBool(_kHighContrast, s.highContrast);
    await prefs.setBool(_kReducedMotion, s.reducedMotion);
    await prefs.setDouble(_kTextScale, s.textScale);
    await prefs.setBool(_kLocationOptIn, s.locationPermissionOptIn);
    await prefs.setBool(_kTripReminders, s.tripRemindersEnabled);
    await prefs.setBool(_kAccessAlerts, s.accessAlertsEnabled);
    await prefs.setBool(_kTextOnly, s.preferTextOnlyExplore);
    await prefs.setBool(_kOfflineSim, s.offlineModeSimulated);
  }

  Future<void> resetDisplaySettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
