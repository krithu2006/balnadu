import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'flutter_test_environment_stub.dart'
    if (dart.library.io) 'flutter_test_environment_io.dart';
import 'profile_service.dart';

/// Parent-zone gate and parental controls.
///
abstract class ParentSecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

enum RecoveryVerification { verified, incorrect, locked }

class DeviceParentSecretStore implements ParentSecretStore {
  DeviceParentSecretStore();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  final Map<String, String> _testFallback = {};

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on MissingPluginException {
      return _testFallback[key];
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on MissingPluginException {
      _testFallback[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } on MissingPluginException {
      _testFallback.remove(key);
    }
  }
}

class _VolatileParentSecretStore implements ParentSecretStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

/// Parent-zone gate and parental controls. PIN and recovery credentials live
/// in platform secure storage; ordinary, non-secret control values remain in
/// profile-scoped SharedPreferences.
class ParentService extends GetxService with WidgetsBindingObserver {
  static const _legacyKeyPin = 'parent_pin';
  static const _secureKeyPin = 'parent_pin_v2';
  static const _secureKeyRecoveryQuestion = 'parent_recovery_question_v2';
  static const _secureKeyRecoveryAnswer = 'parent_recovery_answer_v2';
  static const _keyPinLockEnabled = 'parent_pin_lock_enabled';
  static const _keyDailyLimitMinutes = 'parent_daily_limit_minutes';
  static const _keyWeeklyScreenTimeHours = 'parent_weekly_screen_time_hours';
  static const _keyLanguageLocked = 'parent_language_locked';
  static const _keyQuietHoursEnabled = 'quietHoursEnabled';
  static const _keyQuietHoursStart = 'quietHoursStart';
  static const _keyQuietHoursEnd = 'quietHoursEnd';

  late SharedPreferences _prefs;
  late ProfileService _profiles;
  final ParentSecretStore _secretStore;
  Worker? _profileWorker;

  final RxString _pin = ''.obs;
  final RxString recoveryQuestion = ''.obs;
  String _recoveryAnswer = '';
  int _recoveryAttemptsLeft = 3;
  DateTime? _recoveryLockedUntil;

  /// 0 means no limit.
  final RxInt dailyLimitMinutes = 0.obs;
  final RxInt weeklyScreenTimeHours = 0.obs;
  final RxBool languageLocked = false.obs;
  final RxBool quietHoursEnabled = false.obs;
  final RxInt quietHoursStart = (20 * 60).obs;
  final RxInt quietHoursEnd = (7 * 60).obs;
  final RxBool quietHoursActive = false.obs;
  final RxBool pinLockEnabled = false.obs;
  final RxBool dashboardSessionAuthenticated = false.obs;

  void beginDashboardSession() => dashboardSessionAuthenticated.value = true;

  void endDashboardSession() => dashboardSessionAuthenticated.value = false;

  ParentService({ParentSecretStore? secretStore})
    : _secretStore =
          secretStore ??
          (isFlutterTestEnvironment
              ? _VolatileParentSecretStore()
              : DeviceParentSecretStore());

  Future<ParentService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _profiles = Get.find<ProfileService>();
    await _loadSecrets();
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
    weeklyScreenTimeHours.value =
        _prefs.getInt(_key(_keyWeeklyScreenTimeHours)) ?? 0;
    languageLocked.value = _prefs.getBool(_key(_keyLanguageLocked)) ?? false;
  }

  void reloadFromStorage() => _loadActiveProfileControls();

  bool get isPinSet => _pin.value.length == 4;
  bool get hasRecoveryQuestion =>
      recoveryQuestion.value.trim().isNotEmpty && _recoveryAnswer.isNotEmpty;

  bool verifyPin(String candidate) => isPinSet && candidate == _pin.value;

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const FormatException('PIN must contain exactly four digits.');
    }
    _pin.value = pin;
    await _secretStore.write(_secureKeyPin, pin);
    await _prefs.remove(_legacyKeyPin);
  }

  Future<void> configurePin({
    required String pin,
    required String question,
    required String answer,
  }) async {
    final cleanQuestion = question.trim();
    final cleanAnswer = _normalizeAnswer(answer);
    if (cleanQuestion.isEmpty || cleanAnswer.isEmpty) {
      throw const FormatException(
        'A recovery question and answer are required.',
      );
    }
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const FormatException('PIN must contain exactly four digits.');
    }
    await Future.wait([
      _secretStore.write(_secureKeyRecoveryQuestion, cleanQuestion),
      _secretStore.write(_secureKeyRecoveryAnswer, cleanAnswer),
    ]);
    await _secretStore.write(_secureKeyPin, pin);
    _pin.value = pin;
    recoveryQuestion.value = cleanQuestion;
    _recoveryAnswer = cleanAnswer;
    await _prefs.remove(_legacyKeyPin);
  }

  /// Used by the "Forgot PIN" flow, which also wipes progress so it can't be
  /// used as a quiet way around the gate.
  Future<void> clearPin() async {
    _pin.value = '';
    recoveryQuestion.value = '';
    _recoveryAnswer = '';
    await Future.wait([
      _secretStore.delete(_secureKeyPin),
      _secretStore.delete(_secureKeyRecoveryQuestion),
      _secretStore.delete(_secureKeyRecoveryAnswer),
      _prefs.remove(_legacyKeyPin),
    ]);
  }

  bool verifyRecoveryAnswer(String candidate) =>
      hasRecoveryQuestion && _normalizeAnswer(candidate) == _recoveryAnswer;

  int get recoveryAttemptsLeft {
    _refreshRecoveryLockout();
    return _recoveryAttemptsLeft;
  }

  bool get recoveryIsLocked {
    _refreshRecoveryLockout();
    return _recoveryLockedUntil != null;
  }

  Duration get recoveryLockoutRemaining {
    _refreshRecoveryLockout();
    final until = _recoveryLockedUntil;
    return until == null ? Duration.zero : until.difference(DateTime.now());
  }

  /// Applies the recovery flow's process-wide three-attempt soft lockout.
  /// Keeping this state on the service prevents dismissing and reopening the
  /// screen from immediately bypassing the cooldown.
  RecoveryVerification verifyRecoveryAnswerWithLimit(String candidate) {
    _refreshRecoveryLockout();
    if (_recoveryLockedUntil != null) return RecoveryVerification.locked;
    if (verifyRecoveryAnswer(candidate)) {
      _recoveryAttemptsLeft = 3;
      return RecoveryVerification.verified;
    }
    _recoveryAttemptsLeft--;
    if (_recoveryAttemptsLeft <= 0) {
      _recoveryAttemptsLeft = 0;
      _recoveryLockedUntil = DateTime.now().add(const Duration(seconds: 30));
      return RecoveryVerification.locked;
    }
    return RecoveryVerification.incorrect;
  }

  void _refreshRecoveryLockout() {
    final until = _recoveryLockedUntil;
    if (until != null && !DateTime.now().isBefore(until)) {
      _recoveryLockedUntil = null;
      _recoveryAttemptsLeft = 3;
    }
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
    if (state == AppLifecycleState.resumed) {
      refreshQuietHours();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      endDashboardSession();
    }
  }

  Future<void> setDailyLimitMinutes(int minutes) async {
    dailyLimitMinutes.value = minutes;
    await _prefs.setInt(_key(_keyDailyLimitMinutes), minutes);
  }

  Future<void> setWeeklyScreenTimeHours(int hours) async {
    weeklyScreenTimeHours.value = hours.clamp(0, 168);
    await _prefs.setInt(
      _key(_keyWeeklyScreenTimeHours),
      weeklyScreenTimeHours.value,
    );
  }

  Future<void> _loadSecrets() async {
    try {
      _pin.value = await _secretStore.read(_secureKeyPin) ?? '';
      recoveryQuestion.value =
          await _secretStore.read(_secureKeyRecoveryQuestion) ?? '';
      _recoveryAnswer = await _secretStore.read(_secureKeyRecoveryAnswer) ?? '';
    } catch (_) {
      // Widget/unit tests and unsupported desktop keyrings can lack a plugin.
      // Keep the in-memory gate usable without writing secrets to preferences.
      _pin.value = '';
      recoveryQuestion.value = '';
      _recoveryAnswer = '';
    }

    final legacyPin = _prefs.getString(_legacyKeyPin) ?? '';
    if (_pin.value.isNotEmpty || !RegExp(r'^\d{4}$').hasMatch(legacyPin)) {
      return;
    }
    _pin.value = legacyPin;
    try {
      await _secretStore.write(_secureKeyPin, legacyPin);
      await _prefs.remove(_legacyKeyPin);
    } catch (_) {
      // Preserve the legacy value until secure storage becomes available;
      // deleting it here would lock an existing parent out after an upgrade.
    }
  }

  static String _normalizeAnswer(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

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
