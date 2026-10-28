import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'flutter_test_environment_stub.dart'
    if (dart.library.io) 'flutter_test_environment_io.dart';
import 'profile_service.dart';
import 'auth_service.dart';

/// Parent-zone gate and parental controls.
///
abstract class ParentSecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

enum ParentCredentialState { fresh, available, unavailable, migrationRequired }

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
      if (!isFlutterTestEnvironment) rethrow;
      return _testFallback[key];
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on MissingPluginException {
      if (!isFlutterTestEnvironment) rethrow;
      _testFallback[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } on MissingPluginException {
      if (!isFlutterTestEnvironment) rethrow;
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
  Worker? _accountWorker;
  final credentialState = ParentCredentialState.unavailable.obs;
  final DateTime Function() _now;
  int _sessionEpoch = 0;
  int _targetEpoch = 0;
  bool _pinBusy = false;
  int _pinFailures = 0;
  DateTime? _pinUntil;
  DateTime? _pinLast;
  static const _attemptKey = 'parent_pin_attempts_v1';

  void invalidateTarget() {
    _targetEpoch++;
    endDashboardSession();
  }

  void bindAccountSession(AuthService auth) {
    _accountWorker?.dispose();
    _accountWorker = ever(auth.account, (_) => invalidateTarget());
  }

  bool get credentialsAvailable =>
      credentialState.value == ParentCredentialState.fresh ||
      credentialState.value == ParentCredentialState.available;
  bool get requiresDestructiveAuthorization =>
      !credentialsAvailable || isPinSet;
  bool get canManage =>
      credentialsAvailable &&
      (!pinLockEnabled.value || dashboardSessionAuthenticated.value);
  void requireAuthorization({bool destructive = false}) {
    if (!credentialsAvailable ||
        ((destructive ? isPinSet : pinLockEnabled.value) &&
            !dashboardSessionAuthenticated.value)) {
      throw StateError('Parent authorization required');
    }
  }

  /// Captured before a picker/dialog. Epoch also rejects switch-away-and-back.
  bool Function() captureTarget({bool includeSession = true}) {
    final profile = _profiles.activeProfileId.value;
    final space = _prefs.getString('cloud_sync_active_space_v1');
    final uid = Get.isRegistered<AuthService>()
        ? Get.find<AuthService>().account.value?.uid
        : null;
    final epoch = _sessionEpoch;
    final targetEpoch = _targetEpoch;
    return () =>
        (!includeSession || epoch == _sessionEpoch) &&
        targetEpoch == _targetEpoch &&
        profile == _profiles.activeProfileId.value &&
        space == _prefs.getString('cloud_sync_active_space_v1') &&
        _prefs.getString('cloud_sync_space_transition_v1') == null &&
        uid ==
            (Get.isRegistered<AuthService>()
                ? Get.find<AuthService>().account.value?.uid
                : null);
  }

  Duration get pinLockoutRemaining {
    final until = _pinUntil;
    if (until == null) return Duration.zero;
    final now = _now();
    if (_pinLast != null && now.isBefore(_pinLast!)) {
      _pinUntil = now.add(const Duration(seconds: 300));
      _pinLast = now;
    }
    // A backwards clock jump cannot make an existing delay longer than 5 minutes.
    final remaining =
        ((_pinUntil!.difference(now).inMilliseconds + 999) ~/ 1000).clamp(
          0,
          300,
        );
    return Duration(seconds: remaining);
  }

  bool get pinIsLocked => pinLockoutRemaining > Duration.zero;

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

  void beginDashboardSession() {
    if (credentialsAvailable && !isPinSet) {
      dashboardSessionAuthenticated.value = true;
    }
  }

  void endDashboardSession() {
    _sessionEpoch++;
    dashboardSessionAuthenticated.value = false;
  }

  ParentService({ParentSecretStore? secretStore, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      _secretStore =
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
    _profileWorker?.dispose();
    _accountWorker?.dispose();
    if (Get.isRegistered<AuthService>()) {
      bindAccountSession(Get.find<AuthService>());
    }
    _profileWorker = ever<String>(_profiles.activeProfileId, (_) {
      _targetEpoch++;
      endDashboardSession();
      _loadActiveProfileControls();
    });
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

  Future<bool> verifyPin(String candidate) async {
    if (_pinBusy || !credentialsAvailable || !isPinSet) return false;
    _pinBusy = true;
    final current = captureTarget();
    try {
      if (pinIsLocked) return false;
      final now = _now();
      if (_pinLast != null && now.isBefore(_pinLast!)) {
        _pinUntil = now.add(const Duration(seconds: 300));
      }
      if (pinIsLocked) {
        await _saveAttempts();
        return false;
      }
      _pinFailures++;
      _pinLast = now;
      if (_pinFailures >= 3) {
        final seconds = _pinFailures == 3
            ? 30
            : _pinFailures == 4
            ? 60
            : _pinFailures == 5
            ? 120
            : 300;
        _pinUntil = now.add(Duration(seconds: seconds));
      }
      // Persist the charged attempt before checking the secret; failed writes deny access.
      await _saveAttempts();
      if (!current() || candidate != _pin.value) return false;
      _pinFailures = 0;
      _pinUntil = null;
      await _saveAttempts();
      if (!current()) return false;
      dashboardSessionAuthenticated.value = true;
      return true;
    } catch (_) {
      credentialState.value = ParentCredentialState.unavailable;
      endDashboardSession();
      return false;
    } finally {
      _pinBusy = false;
    }
  }

  Future<void> _saveAttempts() => _secretStore.write(
    _attemptKey,
    jsonEncode({
      'failures': _pinFailures,
      'until': _pinUntil?.toIso8601String(),
      'last': _pinLast?.toIso8601String(),
    }),
  );

  Future<void> retryCredentials() async {
    endDashboardSession();
    await _loadSecrets();
  }

  Future<void> setPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw const FormatException('PIN must contain exactly four digits.');
    }
    requireAuthorization(destructive: true);
    try {
      await _secretStore.write(_secureKeyPin, pin);
    } catch (_) {
      credentialState.value = ParentCredentialState.unavailable;
      endDashboardSession();
      rethrow;
    }
    await _prefs.setBool('parent_credentials_configured_v1', true);
    _pin.value = pin;
    credentialState.value = ParentCredentialState.available;
    await _prefs.remove(_legacyKeyPin);
  }

  Future<void> configurePin({
    required String pin,
    required String question,
    required String answer,
  }) async {
    requireAuthorization(destructive: true);
    final current = captureTarget();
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
    try {
      await Future.wait([
        _secretStore.write(_secureKeyRecoveryQuestion, cleanQuestion),
        _secretStore.write(_secureKeyRecoveryAnswer, cleanAnswer),
      ]);
      await _secretStore.write(_secureKeyPin, pin);
      await _prefs.setBool('parent_credentials_configured_v1', true);
      if (!current()) throw StateError('Parent target changed');
      credentialState.value = ParentCredentialState.available;
      dashboardSessionAuthenticated.value = true;
      _pinFailures = 0;
      _pinUntil = null;
      await _saveAttempts();
      _pin.value = pin;
      recoveryQuestion.value = cleanQuestion;
      _recoveryAnswer = cleanAnswer;
      await _prefs.remove(_legacyKeyPin);
    } catch (_) {
      credentialState.value = ParentCredentialState.unavailable;
      endDashboardSession();
      rethrow;
    }
  }

  /// Explicit authenticated credential removal. Recovery replaces credentials
  /// through configurePin and never clears child progress.
  Future<void> clearPin() async {
    requireAuthorization(destructive: true);
    try {
      await Future.wait([
        _secretStore.delete(_secureKeyPin),
        _secretStore.delete(_secureKeyRecoveryQuestion),
        _secretStore.delete(_secureKeyRecoveryAnswer),
      ]);
      await _prefs.remove(_legacyKeyPin);
      await _prefs.setBool('parent_credentials_configured_v1', false);
      _pin.value = '';
      recoveryQuestion.value = '';
      _recoveryAnswer = '';
      credentialState.value = ParentCredentialState.fresh;
    } catch (_) {
      credentialState.value = ParentCredentialState.unavailable;
      endDashboardSession();
      rethrow;
    }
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
    if (!credentialsAvailable) return RecoveryVerification.locked;
    if (verifyRecoveryAnswer(candidate)) {
      dashboardSessionAuthenticated.value = true;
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
    if (!canManage) return;
    pinLockEnabled.value = enabled;
    await _prefs.setBool(_keyPinLockEnabled, enabled);
  }

  Future<void> resetPinLock() async {
    await clearPin();
    await setPinLockEnabled(false);
  }

  Future<void> setQuietHoursEnabled(bool enabled) async {
    if (!canManage) return;
    quietHoursEnabled.value = enabled;
    await _prefs.setBool(_keyQuietHoursEnabled, enabled);
    refreshQuietHours();
  }

  Future<void> setQuietHoursRange({
    required int start,
    required int end,
  }) async {
    if (!canManage) return;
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
    if (!canManage) return;
    dailyLimitMinutes.value = minutes;
    await _prefs.setInt(_key(_keyDailyLimitMinutes), minutes);
  }

  Future<void> setWeeklyScreenTimeHours(int hours) async {
    if (!canManage) return;
    weeklyScreenTimeHours.value = hours.clamp(0, 168);
    await _prefs.setInt(
      _key(_keyWeeklyScreenTimeHours),
      weeklyScreenTimeHours.value,
    );
  }

  Future<void> _loadSecrets() async {
    credentialState.value = ParentCredentialState.unavailable;
    try {
      final pin = await _secretStore.read(_secureKeyPin) ?? '';
      final question =
          await _secretStore.read(_secureKeyRecoveryQuestion) ?? '';
      final answer = await _secretStore.read(_secureKeyRecoveryAnswer) ?? '';
      final attempts = await _secretStore.read(_attemptKey);
      if (attempts != null) {
        final data = jsonDecode(attempts) as Map;
        _pinFailures = (data['failures'] as int).clamp(0, 1000000);
        _pinUntil = DateTime.tryParse(data['until'] as String? ?? '');
        _pinLast = DateTime.tryParse(data['last'] as String? ?? '');
        if (_pinLast != null && _now().isBefore(_pinLast!)) {
          _pinUntil = _now().add(const Duration(seconds: 300));
          _pinLast = _now();
          await _saveAttempts();
        }
      }
      final legacy = _prefs.getString(_legacyKeyPin) ?? '';
      var loadedPin = pin;
      if (pin.isEmpty && RegExp(r'^\d{4}$').hasMatch(legacy)) {
        credentialState.value = ParentCredentialState.migrationRequired;
        await _secretStore.write(_secureKeyPin, legacy);
        await _prefs.setBool('parent_credentials_configured_v1', true);
        await _prefs.remove(_legacyKeyPin);
        loadedPin = legacy;
      }
      if (loadedPin.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(loadedPin)) {
        return;
      }
      if (loadedPin.isEmpty &&
          (question.isNotEmpty ||
              answer.isNotEmpty ||
              _prefs.getBool('parent_credentials_configured_v1') == true ||
              _prefs.getBool(_keyPinLockEnabled) == true)) {
        return;
      }
      _pin.value = loadedPin;
      recoveryQuestion.value = question;
      _recoveryAnswer = answer;
      credentialState.value = loadedPin.isEmpty
          ? ParentCredentialState.fresh
          : ParentCredentialState.available;
    } catch (_) {
      // Unknown is never evidence of a fresh installation. Keep credentials intact.
      endDashboardSession();
    }
  }

  static String _normalizeAnswer(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<void> setLanguageLocked(bool locked) async {
    if (!canManage) return;
    languageLocked.value = locked;
    await _prefs.setBool(_key(_keyLanguageLocked), locked);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _profileWorker?.dispose();
    _accountWorker?.dispose();
    super.onClose();
  }
}
