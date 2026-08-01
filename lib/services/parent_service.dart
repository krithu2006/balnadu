import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  late SharedPreferences _prefs;

  final RxString _pin = ''.obs;

  /// 0 means no limit.
  final RxInt dailyLimitMinutes = 0.obs;
  final RxBool languageLocked = false.obs;

  Future<ParentService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _pin.value = _prefs.getString(_keyPin) ?? '';
    dailyLimitMinutes.value = _prefs.getInt(_keyDailyLimitMinutes) ?? 0;
    languageLocked.value = _prefs.getBool(_keyLanguageLocked) ?? false;
    return this;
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
    await _prefs.setInt(_keyDailyLimitMinutes, minutes);
  }

  Future<void> setLanguageLocked(bool locked) async {
    languageLocked.value = locked;
    await _prefs.setBool(_keyLanguageLocked, locked);
  }
}
