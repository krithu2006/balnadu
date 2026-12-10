import 'dart:async';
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

class ParentPinRecovery {
  const ParentPinRecovery._(this._isCurrent);

  final bool Function() _isCurrent;
}

typedef PinRecoveryResult = ({
  RecoveryVerification outcome,
  ParentPinRecovery? permit,
});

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
  static const _secureKeyRecoveryOwner = 'parent_recovery_owner_v1';
  static const _keyPinLockEnabled = 'parent_pin_lock_enabled';
  static const _keyDailyLimitMinutes = 'parent_daily_limit_minutes';
  static const _keyDailyLimitEnforced = 'parent_daily_limit_enforced';
  static const _keyWeeklyScreenTimeHours = 'parent_weekly_screen_time_hours';
  static const _keyLanguageLocked = 'parent_language_locked';
  static const _keyQuietHoursEnabled = 'quietHoursEnabled';
  static const _keyQuietHoursStart = 'quietHoursStart';
  static const _keyQuietHoursEnd = 'quietHoursEnd';
  static const _defaultQuietStart = 20 * 60;
  static const _defaultQuietEnd = 7 * 60;

  late SharedPreferences _prefs;
  late ProfileService _profiles;
  final ParentSecretStore _secretStore;
  Worker? _profileWorker;
  Worker? _accountWorker;
  Timer? _quietBoundary;
  bool _monitorQuietHours = false;
  final credentialState = ParentCredentialState.unavailable.obs;
  final DateTime Function() _now;
  int _sessionEpoch = 0;
  int _targetEpoch = 0;
  bool _pinBusy = false;
  bool _recoveryBusy = false;
  bool _writingCredentials = false;
  int _pinFailures = 0;
  DateTime? _pinUntil;
  DateTime? _pinLast;
  static const _attemptKey = 'parent_pin_attempts_v1';
  static const _recoveryAttemptKey = 'parent_recovery_attempts_v1';
  ParentPinRecovery? _pinRecovery;

  void invalidateTarget() {
    _targetEpoch++;
    endDashboardSession();
  }

  void bindAccountSession(AuthService auth) {
    _accountWorker?.dispose();
    _accountWorker = everAll([
      auth.account,
      auth.guest,
      auth.resolved,
      auth.signInAgainRequired,
    ], (_) => invalidateTarget());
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
  final _recoveryOwner = RxnString();
  int _recoveryAttemptsLeft = 3;
  DateTime? _recoveryLockedUntil;
  DateTime? _lastRecoveryAttempt;

  /// 0 means no limit.
  final RxInt dailyLimitMinutes = 0.obs;
  final RxBool dailyLimitEnforced = false.obs;
  final RxInt weeklyScreenTimeHours = 0.obs;
  final RxBool languageLocked = false.obs;
  final RxBool quietHoursEnabled = false.obs;
  final RxInt quietHoursStart = _defaultQuietStart.obs;
  final RxInt quietHoursEnd = _defaultQuietEnd.obs;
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
    _pinRecovery = null;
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
    quietHoursEnabled.value = _prefs.get(_keyQuietHoursEnabled) == true;
    quietHoursStart.value = _readRange(
      _keyQuietHoursStart,
      _defaultQuietStart,
      1439,
    );
    quietHoursEnd.value = _readRange(_keyQuietHoursEnd, _defaultQuietEnd, 1439);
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

  int _readRange(String key, int fallback, int maximum) {
    final value = _prefs.get(key);
    return value is int && value >= 0 && value <= maximum ? value : fallback;
  }

  void _loadActiveProfileControls() {
    dailyLimitMinutes.value = _readRange(_key(_keyDailyLimitMinutes), 0, 1440);
    dailyLimitEnforced.value = _prefs.get(_key(_keyDailyLimitEnforced)) == true;
    weeklyScreenTimeHours.value =
        _prefs.getInt(_key(_keyWeeklyScreenTimeHours)) ?? 0;
    languageLocked.value = _prefs.getBool(_key(_keyLanguageLocked)) ?? false;
  }

  void reloadFromStorage() => _loadActiveProfileControls();

  bool get isPinSet => _pin.value.length == 4;
  bool get hasRecoveryQuestion =>
      recoveryQuestion.value.trim().isNotEmpty && _recoveryAnswer.isNotEmpty;
  AuthService? get _auth =>
      Get.isRegistered<AuthService>() ? Get.find<AuthService>() : null;
  bool get recoveryNeedsDeviceAnswer => _recoveryOwner.value == null;
  bool get canRecoverPin {
    if (!credentialsAvailable || !isPinSet) return false;
    final auth = _auth;
    final account = auth?.account.value;
    if (account == null) {
      return recoveryNeedsDeviceAnswer && hasRecoveryQuestion;
    }
    return auth!.canConfirmParentRecovery &&
        (recoveryNeedsDeviceAnswer
            ? hasRecoveryQuestion
            : _recoveryOwner.value == account.uid);
  }

  Future<bool> verifyPin(
    String candidate, {
    bool Function()? acceptResult,
  }) async {
    if (_pinBusy || _writingCredentials || !credentialsAvailable || !isPinSet) {
      return false;
    }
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
      if (!current() ||
          acceptResult?.call() == false ||
          candidate != _pin.value) {
        return false;
      }
      _pinFailures = 0;
      _pinUntil = null;
      await _saveAttempts();
      if (!current() || acceptResult?.call() == false) return false;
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
    ParentPinRecovery? recovery,
  }) async {
    if (_pinBusy || _recoveryBusy || _writingCredentials) {
      throw StateError('Parent credentials are busy');
    }
    if (recovery == null) {
      requireAuthorization(destructive: true);
    } else if (!isPinRecoveryCurrent(recovery)) {
      throw StateError('PIN replacement authorization expired');
    }
    final current = captureTarget();
    final owner = _auth?.account.value?.uid;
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
    final oldPin = _pin.value;
    final oldQuestion = recoveryQuestion.value;
    final oldAnswer = _recoveryAnswer;
    final oldOwner = _recoveryOwner.value;
    if (recovery != null) _pinRecovery = null;
    _writingCredentials = true;
    try {
      await Future.wait([
        _secretStore.write(_secureKeyRecoveryQuestion, cleanQuestion),
        _secretStore.write(_secureKeyRecoveryAnswer, cleanAnswer),
      ]);
      if (!current()) throw StateError('Parent target changed');
      if (owner != null) {
        await _secretStore.write(_secureKeyRecoveryOwner, owner);
      }
      if (!current()) throw StateError('Parent target changed');
      await _secretStore.write(_secureKeyPin, pin);
      await _prefs.setBool('parent_credentials_configured_v1', true);
      if (!current()) throw StateError('Parent target changed');
      _pinFailures = 0;
      _pinUntil = null;
      await _saveAttempts();
      if (!current()) throw StateError('Parent target changed');
      _pin.value = pin;
      recoveryQuestion.value = cleanQuestion;
      _recoveryAnswer = cleanAnswer;
      if (owner != null) _recoveryOwner.value = owner;
      credentialState.value = ParentCredentialState.available;
      dashboardSessionAuthenticated.value = true;
      await _prefs.remove(_legacyKeyPin);
    } catch (_) {
      if (!current()) {
        try {
          await Future.wait([
            _restoreSecret(_secureKeyPin, oldPin),
            _restoreSecret(_secureKeyRecoveryQuestion, oldQuestion),
            _restoreSecret(_secureKeyRecoveryAnswer, oldAnswer),
            _restoreSecret(_secureKeyRecoveryOwner, oldOwner),
          ]);
          await _prefs.setBool(
            'parent_credentials_configured_v1',
            oldPin.isNotEmpty,
          );
        } catch (_) {
          credentialState.value = ParentCredentialState.unavailable;
        }
      } else {
        credentialState.value = ParentCredentialState.unavailable;
      }
      endDashboardSession();
      rethrow;
    } finally {
      _writingCredentials = false;
    }
  }

  Future<void> _restoreSecret(String key, String? value) =>
      value == null || value.isEmpty
      ? _secretStore.delete(key)
      : _secretStore.write(key, value);

  /// Explicit authenticated credential removal. Recovery replaces credentials
  /// through configurePin and never clears child progress.
  Future<void> clearPin() async {
    requireAuthorization(destructive: true);
    try {
      await Future.wait([
        _secretStore.delete(_secureKeyPin),
        _secretStore.delete(_secureKeyRecoveryQuestion),
        _secretStore.delete(_secureKeyRecoveryAnswer),
        _secretStore.delete(_secureKeyRecoveryOwner),
      ]);
      await _prefs.remove(_legacyKeyPin);
      await _prefs.setBool('parent_credentials_configured_v1', false);
      _pin.value = '';
      recoveryQuestion.value = '';
      _recoveryAnswer = '';
      _recoveryOwner.value = null;
      credentialState.value = ParentCredentialState.fresh;
    } catch (_) {
      credentialState.value = ParentCredentialState.unavailable;
      endDashboardSession();
      rethrow;
    }
  }

  /// Keep the device PIN and unrelated credentials. Only recovery explicitly
  /// associated with the deleted Firebase identity is removed.
  Future<void> discardDeletedAccountRecovery(String uid) async {
    if (_recoveryOwner.value != uid) return;
    if (_writingCredentials) {
      throw StateError('Parent credentials are changing');
    }
    _writingCredentials = true;
    try {
      await _secretStore.delete(_secureKeyRecoveryQuestion);
      await _secretStore.delete(_secureKeyRecoveryAnswer);
      await _secretStore.delete(_secureKeyRecoveryOwner);
      recoveryQuestion.value = '';
      _recoveryAnswer = '';
      _recoveryOwner.value = null;
      endDashboardSession();
    } finally {
      _writingCredentials = false;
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
    return until == null ? Duration.zero : until.difference(_now());
  }

  bool isPinRecoveryCurrent(ParentPinRecovery permit) =>
      identical(_pinRecovery, permit) && permit._isCurrent();

  void cancelPinRecovery(ParentPinRecovery permit) {
    if (identical(_pinRecovery, permit)) _pinRecovery = null;
  }

  ParentPinRecovery _grantPinRecovery() {
    final current = captureTarget();
    final issued = _now();
    return _pinRecovery = ParentPinRecovery._(() {
      final age = _now().difference(issued);
      return current() && !age.isNegative && age < const Duration(minutes: 5);
    });
  }

  Future<ParentPinRecovery?> verifyAccountRecovery({
    String? password,
    String? deviceAnswer,
  }) async {
    final auth = _auth;
    final target = captureTarget(includeSession: false);
    if (_recoveryBusy ||
        _writingCredentials ||
        !canRecoverPin ||
        auth?.account.value == null) {
      return null;
    }
    _recoveryBusy = true;
    try {
      if (recoveryNeedsDeviceAnswer &&
          (deviceAnswer == null ||
              await _checkDeviceAnswer(deviceAnswer) !=
                  RecoveryVerification.verified)) {
        return null;
      }
      if (!target() ||
          !await auth!.confirmParentRecovery(password: password) ||
          !target()) {
        return null;
      }
      return _grantPinRecovery();
    } finally {
      _recoveryBusy = false;
    }
  }

  Future<PinRecoveryResult> verifyRecoveryAnswerWithLimit(
    String candidate,
  ) async {
    const denied = (outcome: RecoveryVerification.locked, permit: null);
    if (_recoveryBusy ||
        _writingCredentials ||
        !canRecoverPin ||
        _auth?.account.value != null) {
      return denied;
    }
    final current = captureTarget();
    _recoveryBusy = true;
    try {
      final result = await _checkDeviceAnswer(candidate);
      if (!current()) return denied;
      return (
        outcome: result,
        permit: result == RecoveryVerification.verified
            ? _grantPinRecovery()
            : null,
      );
    } finally {
      _recoveryBusy = false;
    }
  }

  Future<RecoveryVerification> _checkDeviceAnswer(String candidate) async {
    _refreshRecoveryLockout();
    if (_recoveryLockedUntil != null) return RecoveryVerification.locked;
    final current = captureTarget();
    try {
      _lastRecoveryAttempt = _now();
      _recoveryAttemptsLeft--;
      if (_recoveryAttemptsLeft == 0) {
        _recoveryLockedUntil = _now().add(const Duration(seconds: 30));
      }
      await _saveRecoveryAttempts();
      if (!current()) return RecoveryVerification.locked;
      if (verifyRecoveryAnswer(candidate)) {
        _recoveryLockedUntil = null;
        _recoveryAttemptsLeft = 3;
        await _saveRecoveryAttempts();
        return current()
            ? RecoveryVerification.verified
            : RecoveryVerification.locked;
      }
      return _recoveryLockedUntil == null
          ? RecoveryVerification.incorrect
          : RecoveryVerification.locked;
    } catch (_) {
      credentialState.value = ParentCredentialState.unavailable;
      endDashboardSession();
      return RecoveryVerification.locked;
    }
  }

  Future<void> _saveRecoveryAttempts() => _secretStore.write(
    _recoveryAttemptKey,
    jsonEncode({
      'remaining': _recoveryAttemptsLeft,
      'until': _recoveryLockedUntil?.toIso8601String(),
      'last': _lastRecoveryAttempt?.toIso8601String(),
    }),
  );

  void _refreshRecoveryLockout() {
    final until = _recoveryLockedUntil;
    final now = _now();
    final last = _lastRecoveryAttempt;
    if (last != null && now.isBefore(last)) {
      _recoveryAttemptsLeft = 0;
      _recoveryLockedUntil = now.add(const Duration(seconds: 30));
      _lastRecoveryAttempt = now;
    } else if (until != null && !now.isBefore(until)) {
      _recoveryLockedUntil = null;
      _recoveryAttemptsLeft = 3;
    }
  }

  Future<void> setPinLockEnabled(bool enabled) async {
    if (!canManage || (enabled && !isPinSet)) return;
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
    refreshQuietHours();
    await _prefs.setBool(_keyQuietHoursEnabled, enabled);
  }

  Future<void> setQuietHoursRange({
    required int start,
    required int end,
  }) async {
    if (!canManage) return;
    final validStart = start.clamp(0, 1439);
    final validEnd = end.clamp(0, 1439);
    quietHoursStart.value = validStart;
    quietHoursEnd.value = validEnd;
    refreshQuietHours();
    await Future.wait([
      _prefs.setInt(_keyQuietHoursStart, validStart),
      _prefs.setInt(_keyQuietHoursEnd, validEnd),
    ]);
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

  bool get quietHoursBlockAccess =>
      quietHoursActive.value || isInsideQuietHours(_now());

  /// Begins monitoring in the real app, where a foreground route can stay open
  /// across a quiet-hours boundary without any lifecycle or navigation event.
  void monitorQuietHours() {
    _monitorQuietHours = true;
    refreshQuietHours();
  }

  void refreshQuietHours([DateTime? now]) {
    final localNow = now ?? _now();
    quietHoursActive.value = isInsideQuietHours(localNow);
    _quietBoundary?.cancel();
    if (!_monitorQuietHours ||
        !quietHoursEnabled.value ||
        quietHoursStart.value == quietHoursEnd.value) {
      return;
    }
    final minute = quietHoursActive.value
        ? quietHoursEnd.value
        : quietHoursStart.value;
    final date = localNow.isUtc ? DateTime.utc : DateTime.new;
    DateTime boundary(int offset) => date(
      localNow.year,
      localNow.month,
      localNow.day + offset,
      minute ~/ 60,
      minute % 60,
    );
    final today = boundary(0);
    final next = today.isAfter(localNow) ? today : boundary(1);
    _quietBoundary = Timer(next.difference(localNow), refreshQuietHours);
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
    final target = _key(_keyDailyLimitMinutes);
    final bounded = minutes.clamp(0, 1440);
    dailyLimitMinutes.value = bounded;
    await _prefs.setInt(target, bounded);
  }

  Future<void> setDailyLimitEnforced(bool enforced) async {
    if (!canManage) return;
    final target = _key(_keyDailyLimitEnforced);
    dailyLimitEnforced.value = enforced;
    await _prefs.setBool(target, enforced);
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
      final owner = await _secretStore.read(_secureKeyRecoveryOwner);
      final attempts = await _secretStore.read(_attemptKey);
      final recoveryAttempts = await _secretStore.read(_recoveryAttemptKey);
      if (recoveryAttempts != null) {
        final data = jsonDecode(recoveryAttempts) as Map;
        _recoveryAttemptsLeft = (data['remaining'] as int).clamp(0, 3);
        _recoveryLockedUntil = DateTime.tryParse(
          data['until'] as String? ?? '',
        );
        _lastRecoveryAttempt = DateTime.tryParse(data['last'] as String? ?? '');
        _refreshRecoveryLockout();
      }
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
              owner != null ||
              _prefs.getBool('parent_credentials_configured_v1') == true ||
              _prefs.getBool(_keyPinLockEnabled) == true)) {
        return;
      }
      _pin.value = loadedPin;
      recoveryQuestion.value = question;
      _recoveryAnswer = answer;
      _recoveryOwner.value = owner;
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
    _quietBoundary?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _profileWorker?.dispose();
    _accountWorker?.dispose();
    super.onClose();
  }
}
