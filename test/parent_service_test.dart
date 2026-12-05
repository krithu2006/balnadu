import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';

class _MemorySecretStore implements ParentSecretStore {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

void main() {
  tearDown(Get.reset);

  test('quiet hours persist and correctly cover an overnight range', () async {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    await Get.putAsync(() => ProfileService().init());
    final parent = await Get.putAsync(() => ParentService().init());

    await parent.setQuietHoursRange(start: 20 * 60, end: 7 * 60);
    await parent.setQuietHoursEnabled(true);

    expect(parent.isInsideQuietHours(DateTime(2026, 1, 1, 20)), isTrue);
    expect(parent.isInsideQuietHours(DateTime(2026, 1, 2, 6, 59)), isTrue);
    expect(parent.isInsideQuietHours(DateTime(2026, 1, 2, 7)), isFalse);
    expect(parent.isInsideQuietHours(DateTime(2026, 1, 1, 12)), isFalse);

    await Get.delete<ParentService>(force: true);
    final restored = await Get.putAsync(() => ParentService().init());
    expect(restored.quietHoursEnabled.value, isTrue);
    expect(restored.quietHoursStart.value, 20 * 60);
    expect(restored.quietHoursEnd.value, 7 * 60);
  });

  test('quiet hours correctly cover a same-day range', () async {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    await Get.putAsync(() => ProfileService().init());
    final parent = await Get.putAsync(() => ParentService().init());
    await parent.setQuietHoursRange(start: 9 * 60, end: 17 * 60);
    await parent.setQuietHoursEnabled(true);

    expect(parent.isInsideQuietHours(DateTime(2026, 1, 1, 8, 59)), isFalse);
    expect(parent.isInsideQuietHours(DateTime(2026, 1, 1, 9)), isTrue);
    expect(parent.isInsideQuietHours(DateTime(2026, 1, 1, 16, 59)), isTrue);
    expect(parent.isInsideQuietHours(DateTime(2026, 1, 1, 17)), isFalse);
  });

  test('PIN lock is explicitly enabled and can be reset locally', () async {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    await Get.putAsync(() => ProfileService().init());
    final parent = await Get.putAsync(() => ParentService().init());

    expect(parent.pinLockEnabled.value, isFalse);
    await parent.setPin('1234');
    await parent.setPinLockEnabled(true);
    expect(parent.pinLockEnabled.value, isTrue);
    expect(await parent.verifyPin('1234'), isTrue);

    await parent.resetPinLock();
    expect(parent.pinLockEnabled.value, isFalse);
    expect(parent.isPinSet, isFalse);
  });

  test('PIN and normalized recovery answer use the secure store', () async {
    SharedPreferences.setMockInitialValues({});
    Get.testMode = true;
    await Get.putAsync(() => ProfileService().init());
    final secrets = _MemorySecretStore();
    final parent = await Get.putAsync(
      () => ParentService(secretStore: secrets).init(),
    );

    await parent.configurePin(
      pin: '2468',
      question: 'A private question?',
      answer: '  Blue   Lotus ',
    );
    await parent.setWeeklyScreenTimeHours(4);

    expect(await parent.verifyPin('2468'), isTrue);
    expect(parent.verifyRecoveryAnswer('blue lotus'), isTrue);
    expect(parent.verifyRecoveryAnswer('wrong'), isFalse);
    expect(parent.weeklyScreenTimeHours.value, 4);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('parent_pin'), isNull);
    expect(secrets.values.values, containsAll(['2468', 'blue lotus']));

    await Get.delete<ParentService>(force: true);
    final restored = await Get.putAsync(
      () => ParentService(secretStore: secrets).init(),
    );
    expect(await restored.verifyPin('2468'), isTrue);
    expect(restored.verifyRecoveryAnswer('BLUE LOTUS'), isTrue);
  });

  test(
    'recovery soft lockout cannot be bypassed by reopening the screen',
    () async {
      SharedPreferences.setMockInitialValues({});
      Get.testMode = true;
      await Get.putAsync(() => ProfileService().init());
      final parent = await Get.putAsync(
        () => ParentService(secretStore: _MemorySecretStore()).init(),
      );
      await parent.configurePin(
        pin: '2468',
        question: 'A private question?',
        answer: 'blue lotus',
      );

      expect(
        (await parent.verifyRecoveryAnswerWithLimit('wrong')).outcome,
        RecoveryVerification.incorrect,
      );
      expect(
        (await parent.verifyRecoveryAnswerWithLimit('wrong')).outcome,
        RecoveryVerification.incorrect,
      );
      expect(
        (await parent.verifyRecoveryAnswerWithLimit('wrong')).outcome,
        RecoveryVerification.locked,
      );
      expect(parent.recoveryAttemptsLeft, 0);
      expect(parent.recoveryIsLocked, isTrue);
      expect(
        (await parent.verifyRecoveryAnswerWithLimit('blue lotus')).outcome,
        RecoveryVerification.locked,
      );
    },
  );
}
