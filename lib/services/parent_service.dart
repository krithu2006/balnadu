import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_service.dart';

/// Parent-zone gate and parental controls.
///
/// The PIN here is a soft lock to keep a child out of the dashboard, not a
/// security boundary — it's stored in plain SharedPreferences, same as the
/// rest of the app's local state, and anyone with the device can clear it by
/// reinstalling. It should never be reused as a password.
class ParentService extends GetxService with WidgetsBindingObserver {
  static const _keyPin = 'parent_pin';
  static const _keyPinLockEnabled = 'parent_pin_lock_enabled';
  static const _keyDailyLimitMinutes = 'parent_daily_limit_minutes';
  static const _keyLanguageLocked = 'parent_language_locked';
  static const _keyQuietHoursEnabled = 'quietHoursEnabled';
  static const _keyQuietHoursStart = 'quietHoursStart';
  static const _keyQuietHoursEnd = 'quietHoursEnd';

  late SharedPreferences _prefs;
  late ProfileService _profiles;
  Worker? _profileWorker;

  final RxString _pin = ''.obs;

  /// 0 means no limit.
  final RxInt dailyLimitMinutes = 0.obs;
  final RxBool languageLocked = false.obs;
  final RxBool quietHoursEnabled = false.obs;
  final RxInt quietHoursStart = (20 * 60).obs;
  final RxInt quietHoursEnd = (7 * 60).obs;
  final RxBool quietHoursActive = false.obs;
  final RxBool pinLockEnabled = false.obs;

  Future<ParentService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _profiles = Get.find<ProfileService>();
    _pin.value = _prefs.getString(_keyPin) ?? '';
    pinLockEnabled.value = _prefs.getBool(_keyPinLockEnabled) ?? false;
    quietHoursEnabled.value = _prefs.getBool(_keyQuietHoursEnabled) ?? false;
    quietHoursStart.value = _prefs.getInt(_keyQuietHoursStart) ?? (20 * 60);
    quietHoursEnd.value = _prefs.getInt(_keyQuietHoursEnd) ?? (7 * 60);
    refreshQuietHours();
    WidgetsBinding.instance.addObserver(this);
    _loadActiveProfileControls();
    _profileWorker = ever<String>(
      _profiles.activeProfileId,
      (_) => _loadActiveProfileControls(),
    );
    return this;
  }

  String _key(String key) => _profiles.scopedKey(key);

  void _loadActiveProfileControls() {
    dailyLimitMinutes.value = _prefs.getInt(_key(_keyDailyLimitMinutes)) ?? 0;
    languageLocked.value = _prefs.getBool(_key(_keyLanguageLocked)) ?? false;
  }

  bool get isPinSet => _pin.value.length == 4;

  bool verifyPin(String candidate) => isPinSet && candidate == _pin.value;

  Future<void> setPin(String pin) async {
    _pin.value = pin;
    // Local-only convenience lock; this is not secure-enclave-grade storage.
    await _prefs.setString(_keyPin, pin);
  }

  /// Used by the "Forgot PIN" flow, which also wipes progress so it can't be
  /// used as a quiet way around the gate.
  Future<void> clearPin() async {
    _pin.value = '';
    await _prefs.remove(_keyPin);
  }

  Future<void> setPinLockEnabled(bool enabled) async {
    pinLockEnabled.value = enabled;
    await _prefs.setBool(_keyPinLockEnabled, enabled);
  }

  Future<void> resetPinLock() async {
    await clearPin();
    await setPinLockEnabled(false);
  }

  Future<void> setQuietHoursEnabled(bool enabled) async {
    quietHoursEnabled.value = enabled;
    await _prefs.setBool(_keyQuietHoursEnabled, enabled);
    refreshQuietHours();
  }

  Future<void> setQuietHoursRange({
    required int start,
    required int end,
  }) async {
    quietHoursStart.value = start.clamp(0, 1439);
    quietHoursEnd.value = end.clamp(0, 1439);
    await _prefs.setInt(_keyQuietHoursStart, quietHoursStart.value);
    await _prefs.setInt(_keyQuietHoursEnd, quietHoursEnd.value);
    refreshQuietHours();
  }

  /// Uses an inclusive start and exclusive end. The `start > end` branch is
  /// the important overnight case (for example 8 PM–7 AM).
  bool isInsideQuietHours(DateTime now) {
    if (!quietHoursEnabled.value) return false;
    final minute = now.hour * 60 + now.minute;
    final start = quietHoursStart.value;
    final end = quietHoursEnd.value;
    if (start == end) return false;
    return start < end
        ? minute >= start && minute < end
        : minute >= start || minute < end;
  }

  void refreshQuietHours([DateTime? now]) {
    quietHoursActive.value = isInsideQuietHours(now ?? DateTime.now());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshQuietHours();
  }

  Future<void> setDailyLimitMinutes(int minutes) async {
    dailyLimitMinutes.value = minutes;
    await _prefs.setInt(_key(_keyDailyLimitMinutes), minutes);
  }

  Future<void> setLanguageLocked(bool locked) async {
    languageLocked.value = locked;
    await _prefs.setBool(_key(_keyLanguageLocked), locked);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _profileWorker?.dispose();
    super.onClose();
  }
}
