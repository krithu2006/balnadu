import 'package:get/get.dart';

import '../services/balnadu_haptic_service.dart';

/// Optional feedback for one activation already accepted by its native control.
/// Call only at the action owner, immediately before its original callback work.
void requestAcceptedLightHaptic() {
  try {
    if (!Get.isRegistered<BalnaduHapticService>()) return;
    Get.find<BalnaduHapticService>().request(
      BalnaduHapticEvent.light,
      token: Object(),
    );
  } catch (_) {
    // Missing/disposed registration or optional feedback must not block actions.
  }
}

/// Optional feedback after an accepted selection actually changed its value.
/// The native action owner checks the previous and committed values first.
void requestAcceptedSelectionHaptic() {
  try {
    if (!Get.isRegistered<BalnaduHapticService>()) return;
    Get.find<BalnaduHapticService>().request(
      BalnaduHapticEvent.selection,
      token: Object(),
    );
  } catch (_) {
    // Optional feedback must not prevent the original selection or persistence.
  }
}
