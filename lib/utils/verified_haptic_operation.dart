import 'package:get/get.dart';

import '../services/balnadu_haptic_service.dart';

/// One terminal result owned by a live screen, using the existing haptic service.
/// Capture before asynchronous work. Dispose when that owner/run ends.
/// This helper never queues or retries a request.
class VerifiedHapticOperation {
  VerifiedHapticOperation._(
    this._service,
    this._scope,
    this._isCurrent,
    this._token,
  );

  factory VerifiedHapticOperation.capture({
    required bool Function() isCurrent,
    Object? token,
  }) {
    BalnaduHapticService? service;
    HapticRequestScope? scope;
    try {
      if (Get.isRegistered<BalnaduHapticService>()) {
        service = Get.find<BalnaduHapticService>();
        scope = service.createScope();
      }
    } catch (_) {
      // Optional feedback must not block the original operation.
      service = null;
      scope = null;
    }
    return VerifiedHapticOperation._(
      service,
      scope,
      isCurrent,
      token ?? Object(),
    );
  }

  final BalnaduHapticService? _service;
  final HapticRequestScope? _scope;
  final bool Function() _isCurrent;
  final Object _token;
  bool _consumed = false;

  /// Call only after the owner's original result is verified and accepted.
  void confirmation() => _finish(BalnaduHapticEvent.confirmation);

  /// Call only beside an existing user-visible validated warning or failure.
  void warning() => _finish(BalnaduHapticEvent.warning);

  void _finish(BalnaduHapticEvent event) {
    if (_consumed) return;
    _consumed = true;
    try {
      if (_service == null || _scope == null || !_isCurrent()) return;
      _service.request(event, token: _token, scope: _scope);
    } catch (_) {
      // Owner probes and optional service registration can expire independently.
    } finally {
      _scope?.invalidate();
    }
  }

  void dispose() {
    _consumed = true;
    _scope?.invalidate();
  }
}
