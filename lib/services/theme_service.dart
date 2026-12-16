import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import 'profile_service.dart';
import 'tracked_preferences.dart';

/// Legacy preferences remain readable across older backups.
enum AppThemeMode { light, dark, system }

class AppThemeService extends GetxService {
  static const _keyThemeMode = 'settings_theme_mode';
  static const _keyColorTheme = 'settings_color_theme';

  late TrackedPreferences _prefs;
  late ProfileService _profiles;
  Worker? _profileWorker;

  final Rx<AppThemeMode> mode = AppThemeMode.light.obs;
  final Rx<AppColorTheme> colorTheme = AppColorTheme.signature.obs;

  final RxBool isDark = false.obs;

  Future<AppThemeService> init() async {
    _prefs = TrackedPreferences(await SharedPreferences.getInstance());
    _profiles = Get.find<ProfileService>();
    _loadActiveProfile();

    _profileWorker = ever<String>(
      _profiles.activeProfileId,
      (_) => _loadActiveProfile(),
    );
    return this;
  }

  String _key(String key) => _profiles.scopedKey(key);

  void _loadActiveProfile() {
    final stored = _prefs.getString(_key(_keyThemeMode));
    if (stored != null && stored != 'light') {
      _prefs.setString(_key(_keyThemeMode), 'light');
    }
    final storedColor = _prefs.getString(_key(_keyColorTheme));
    final restored = AppColorTheme.fromStored(storedColor);
    colorTheme.value = restored;
    if (storedColor != null && storedColor != restored.name) {
      _prefs.setString(_key(_keyColorTheme), restored.name);
    }
    _apply();
  }

  ThemeData get themeData => AppTheme.forLocale(Get.locale, activePalette);

  AppPalette get activePalette => colorTheme.value.palette(false);

  void setColorTheme(AppColorTheme value) {
    if (colorTheme.value == value) return;
    AppColors.palette = value.palette(false);
    colorTheme.value = value;
    _prefs.setString(_key(_keyColorTheme), value.name);
  }

  // Compatibility entry point for existing clients and imported preferences.
  void setMode(AppThemeMode value) {
    _prefs.setString(_key(_keyThemeMode), 'light');
  }

  Map<String, String> exportBackupData() => {
    'mode': 'light',
    'colorTheme': colorTheme.value.name,
  };

  Future<void> restoreBackupData(Map<String, dynamic> data) async {
    colorTheme.value = AppColorTheme.values.byName(
      data['colorTheme'] as String,
    );
    _apply();
    await Future.wait([
      _prefs.setString(_key(_keyThemeMode), 'light'),
      _prefs.setString(_key(_keyColorTheme), colorTheme.value.name),
    ]);
  }

  void _apply() {
    AppColors.palette = colorTheme.value.palette(false);
  }

  void reloadFromStorage() => _loadActiveProfile();

  @override
  void onClose() {
    _profileWorker?.dispose();
    super.onClose();
  }
}
