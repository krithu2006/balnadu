import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';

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

    await Get.delete<ParentService>();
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
    expect(parent.verifyPin('1234'), isTrue);

    await parent.resetPinLock();
    expect(parent.pinLockEnabled.value, isFalse);
    expect(parent.isPinSet, isFalse);
  });
}
