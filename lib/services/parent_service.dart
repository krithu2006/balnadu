import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_service.dart';

/// Parent-zone gate and parental controls.
///
/// The PIN here is a soft lock to keep a child out of the dashboard, not a
/// security boundary — it's stored in plain SharedPreferences, same as the
/// rest of the app's local state, and anyone with the device can clear it by
/// reinstalling. It should never be reused as a password.
class ParentService extends GetxService {
  static const _keyPin = 'parent_pin';
  static const _keyDailyLimitMinutes = 'parent_daily_limit_minutes';
  static const _keyLanguageLocked = 'parent_language_locked';
  static const _keyChapterQuizzesEnabled = 'parent_chapter_quizzes_enabled';

  late SharedPreferences _prefs;
  late ProfileService _profiles;
  Worker? _profileWorker;

  final RxString _pin = ''.obs;

  /// 0 means no limit.
  final RxInt dailyLimitMinutes = 0.obs;
  final RxBool languageLocked = false.obs;

  /// Off by default: the per-chapter quiz that used to gate every "Continue"
  /// is now something a parent opts into, rather than something a child
  /// always has to clear. One flag for the whole app, not per story — a
  /// parent turning this on means all three stories get it.
  final RxBool chapterQuizzesEnabled = false.obs;

  Future<ParentService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _profiles = Get.find<ProfileService>();
    _pin.value = _prefs.getString(_keyPin) ?? '';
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
    chapterQuizzesEnabled.value =
        _prefs.getBool(_key(_keyChapterQuizzesEnabled)) ?? false;
  }

  bool get isPinSet => _pin.value.length == 4;

  bool verifyPin(String candidate) => isPinSet && candidate == _pin.value;

  Future<void> setPin(String pin) async {
    _pin.value = pin;
    await _prefs.setString(_keyPin, pin);
  }

  /// Used by the "Forgot PIN" flow, which also wipes progress so it can't be
  /// used as a quiet way around the gate.
  Future<void> clearPin() async {
    _pin.value = '';
    await _prefs.remove(_keyPin);
  }

  Future<void> setDailyLimitMinutes(int minutes) async {
    dailyLimitMinutes.value = minutes;
    await _prefs.setInt(_key(_keyDailyLimitMinutes), minutes);
  }

  Future<void> setLanguageLocked(bool locked) async {
    languageLocked.value = locked;
    await _prefs.setBool(_key(_keyLanguageLocked), locked);
  }

  Future<void> setChapterQuizzesEnabled(bool enabled) async {
    chapterQuizzesEnabled.value = enabled;
    await _prefs.setBool(_key(_keyChapterQuizzesEnabled), enabled);
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    super.onClose();
  }
}
