import 'tracked_preferences.dart';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import 'profile_service.dart';

/// What the child (or their parent) picked in Settings. [system] defers to
/// the device's own light/dark setting and follows it as it changes.
enum AppThemeMode { light, dark, system }

/// Owns the active [AppPalette] and the Light/Dark/System preference behind
/// it. The choice is stored in SharedPreferences, so it survives a restart.
class AppThemeService extends GetxService {
  static const _keyThemeMode = 'settings_theme_mode';
  static const _keyColorTheme = 'settings_color_theme';

  late TrackedPreferences _prefs;
  late ProfileService _profiles;
  Worker? _profileWorker;

  final Rx<AppThemeMode> mode = AppThemeMode.system.obs;
  final Rx<AppColorTheme> colorTheme = AppColorTheme.signature.obs;

  /// The resolved answer — what [mode] means right now, with [AppThemeMode
  /// .system] already folded into a concrete brightness. Widgets watch this.
  final RxBool isDark = false.obs;

  Future<AppThemeService> init() async {
    _prefs = TrackedPreferences(await SharedPreferences.getInstance());
    _profiles = Get.find<ProfileService>();
    _loadActiveProfile();

    // Under "System", the device setting can change while the app is open.
    _dispatcher.onPlatformBrightnessChanged = () {
      if (mode.value == AppThemeMode.system) _apply();
    };
    _profileWorker = ever<String>(
      _profiles.activeProfileId,
      (_) => _loadActiveProfile(),
    );
    return this;
  }

  String _key(String key) => _profiles.scopedKey(key);

  void _loadActiveProfile() {
    final stored = _prefs.getString(_key(_keyThemeMode));
    mode.value = AppThemeMode.values.firstWhere(
      (m) => m.name == stored,
      orElse: () => AppThemeMode.system,
    );
    final storedColor = _prefs.getString(_key(_keyColorTheme));
    final restored = AppColorTheme.fromStored(storedColor);
    colorTheme.value = restored;
    // Migrate each profile when loaded. Keep brightness and other profiles'
    // choices intact, and persist the canonical name for subsequent launches.
    if (storedColor != null && storedColor != restored.name) {
      _prefs.setString(_key(_keyColorTheme), restored.name);
    }
    _apply();
  }

  PlatformDispatcher get _dispatcher =>
      WidgetsBinding.instance.platformDispatcher;

  ThemeData get themeData => AppTheme.forLocale(Get.locale, activePalette);

  AppPalette get activePalette => colorTheme.value.palette(isDark.value);

  void setColorTheme(AppColorTheme value) {
    if (colorTheme.value == value) return;
    AppColors.palette = value.palette(isDark.value);
    colorTheme.value = value;
    _prefs.setString(_key(_keyColorTheme), value.name);
    _apply();
  }

  void setMode(AppThemeMode value) {
    if (mode.value == value) return;
    mode.value = value;
    _prefs.setString(_key(_keyThemeMode), value.name);
    _apply();
  }

  Map<String, String> exportBackupData() => {
    'mode': mode.value.name,
    'colorTheme': colorTheme.value.name,
  };

  Future<void> restoreBackupData(Map<String, dynamic> data) async {
    mode.value = AppThemeMode.values.byName(data['mode'] as String);
    colorTheme.value = AppColorTheme.values.byName(
      data['colorTheme'] as String,
    );
    _apply();
    await Future.wait([
      _prefs.setString(_key(_keyThemeMode), mode.value.name),
      _prefs.setString(_key(_keyColorTheme), colorTheme.value.name),
    ]);
  }

  void _apply() {
    final dark = switch (mode.value) {
      AppThemeMode.light => false,
      AppThemeMode.dark => true,
      AppThemeMode.system => _dispatcher.platformBrightness == Brightness.dark,
    };

    // Set the static palette *before* notifying, so any rebuild triggered by
    // `isDark` already reads the new colours.
    AppColors.palette = colorTheme.value.palette(dark);
    isDark.value = dark;
  }

  void reloadFromStorage() => _loadActiveProfile();

  @override
  void onClose() {
    _dispatcher.onPlatformBrightnessChanged = null;
    _profileWorker?.dispose();
    super.onClose();
  }
}
