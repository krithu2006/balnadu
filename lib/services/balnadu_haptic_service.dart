import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Meaningful, completed actions. These are not vibration-pattern names.
enum BalnaduHapticEvent { selection, light, confirmation, warning }

/// The only physical signals allowed by the H1 rollout.
enum HapticSignal { selection, light }

abstract interface class HapticDriver {
  Future<void> play(HapticSignal signal);
}

/// Uses Flutter's Android view feedback, without forcing system settings.
/// Eligibility is not a claim that a particular device has haptic hardware.
class FlutterAndroidHapticDriver implements HapticDriver {
  FlutterAndroidHapticDriver({TargetPlatform? platform, bool? isWeb})
    : _platform = platform ?? defaultTargetPlatform,
      _isWeb = isWeb ?? kIsWeb;

  final TargetPlatform _platform;
  final bool _isWeb;

  @override
  Future<void> play(HapticSignal signal) async {
    // Guard the driver as well as the service: direct use must be safe on Web.
    if (_isWeb || _platform != TargetPlatform.android) return;
    switch (signal) {
      case HapticSignal.selection:
        await HapticFeedback.selectionClick();
      case HapticSignal.light:
        await HapticFeedback.lightImpact();
    }
  }
}

class NoopHapticDriver implements HapticDriver {
  const NoopHapticDriver();

  @override
  Future<void> play(HapticSignal signal) async {}
}

/// A semantic status is silent by default, never a stronger fallback.
@immutable
class HapticEventMapping {
  /// H3 adds restrained status feedback; the H1 constructor stays silent.
  static const confirmedActions = HapticEventMapping(
    confirmation: HapticSignal.selection,
    warning: HapticSignal.light,
  );

  const HapticEventMapping({
    this.selection = HapticSignal.selection,
    this.light = HapticSignal.light,
    this.confirmation,
    this.warning,
  });

  final HapticSignal? selection;
  final HapticSignal? light;
  final HapticSignal? confirmation;
  final HapticSignal? warning;

  HapticSignal? signalFor(BalnaduHapticEvent event) => switch (event) {
    BalnaduHapticEvent.selection => selection,
    BalnaduHapticEvent.light => light,
    BalnaduHapticEvent.confirmation => confirmation,
    BalnaduHapticEvent.warning => warning,
  };
}

@immutable
class HapticEventPolicy {
  const HapticEventPolicy({
    this.minimumSpacing = const Duration(milliseconds: 120),
    this.statusSpacing = const Duration(milliseconds: 500),
    this.tokenLifetime = const Duration(seconds: 2),
    this.tokenCapacity = 128,
  }) : assert(tokenCapacity > 0);

  final Duration minimumSpacing;
  final Duration statusSpacing;
  final Duration tokenLifetime;
  final int tokenCapacity;
}

/// Capture when an operation starts; invalidate in the owner's dispose method.
/// Backgrounding or switching feedback Off also invalidates existing scopes.
class HapticRequestScope {
  HapticRequestScope._(this._owner, this._generation);

  final Object _owner;
  final int _generation;
  bool _active = true;

  void invalidate() => _active = false;
}

/// Optional foreground touch feedback, independent of springs and UI callbacks.
///
/// H1 deliberately has no button call sites. A future integration calls request
/// only after an accepted activation or actual value change, never on press-down
/// or an animation tick. The method returns immediately and never queues work.
class BalnaduHapticService extends GetxService with WidgetsBindingObserver {
  BalnaduHapticService({
    required this.enabled,
    HapticDriver? driver,
    Duration Function()? clock,
    TargetPlatform? platform,
    bool? isWeb,
    this.policy = const HapticEventPolicy(),
    this.mapping = const HapticEventMapping(),
  }) : _platform = platform ?? defaultTargetPlatform,
       _isWeb = isWeb ?? kIsWeb,
       _driver =
           driver ??
           _defaultDriver(platform ?? defaultTargetPlatform, isWeb ?? kIsWeb),
       _clock = clock ?? _monotonicClock() {
    if (policy.minimumSpacing.isNegative ||
        policy.statusSpacing.isNegative ||
        policy.tokenLifetime <= Duration.zero ||
        policy.tokenCapacity <= 0) {
      throw ArgumentError('Haptic policy requires positive bounded limits.');
    }
  }

  final RxBool enabled;
  final HapticDriver _driver;
  final Duration Function() _clock;
  final TargetPlatform _platform;
  final bool _isWeb;
  final HapticEventPolicy policy;
  final HapticEventMapping mapping;
  final _scopeOwner = Object();
  final _tokens = <Object, Duration>{};
  Worker? _preferenceWorker;
  Duration _observedTime = Duration.zero;
  Duration? _lastDispatch;
  Duration? _lastStatusDispatch;
  int _generation = 0;
  bool _foreground = true;
  bool _driverPending = false;
  bool _closed = false;

  /// Android platform eligibility only; hardware/OS settings may still be silent.
  bool get isSupported => !_isWeb && _platform == TargetPlatform.android;

  @override
  void onInit() {
    super.onInit();
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _preferenceWorker = ever<bool>(enabled, (enabled) {
      if (!enabled) _invalidateScopes();
    });
  }

  HapticRequestScope createScope() =>
      HapticRequestScope._(_scopeOwner, _generation);

  /// Fire and forget: neither navigation nor the original action waits for this.
  ///
  /// Use one stable token per accepted action, shared by nested/semantic hooks.
  /// For a delayed result, capture a scope BEFORE starting the operation and
  /// invalidate it on disposal. No scope can cancel a pulse already sent to OS.
  void request(
    BalnaduHapticEvent event, {
    required Object token,
    HapticRequestScope? scope,
    bool accepted = true,
    bool actionEnabled = true,
    bool valueChanged = true,
    bool cancelled = false,
  }) {
    if (_closed ||
        !_foreground ||
        !enabled.value ||
        !isSupported ||
        !accepted ||
        !actionEnabled ||
        !valueChanged ||
        cancelled ||
        (scope != null && !_isScopeCurrent(scope))) {
      return;
    }
    final signal = mapping.signalFor(event);
    if (signal == null) return;
    final now = _now();
    _tokens.removeWhere((_, created) => now - created >= policy.tokenLifetime);
    if (_tokens.containsKey(token)) return;
    if (_tokens.length == policy.tokenCapacity) {
      _tokens.remove(_tokens.keys.first);
    }
    // Consume a valid request even when busy/rate-limited. Re-delivering that
    // action later must not turn a dropped request into a delayed buzz.
    _tokens[token] = now;
    final isStatus =
        event == BalnaduHapticEvent.confirmation ||
        event == BalnaduHapticEvent.warning;
    if (_driverPending ||
        (_lastDispatch != null &&
            now - _lastDispatch! < policy.minimumSpacing) ||
        (isStatus &&
            _lastStatusDispatch != null &&
            now - _lastStatusDispatch! < policy.statusSpacing)) {
      return;
    }
    _lastDispatch = now;
    if (isStatus) _lastStatusDispatch = now;
    _driverPending = true;
    try {
      final pending = _driver.play(signal);
      // At most one driver Future/listener is retained. A never-completing
      // driver makes subsequent requests drop, without retries or more Futures.
      unawaited(
        pending.then<void>(
          (_) {
            _driverPending = false;
          },
          onError: (Object error, StackTrace stack) {
            _driverPending = false;
          },
        ),
      );
    } catch (_) {
      // Includes a synchronous throw from an injected/platform driver.
      _driverPending = false;
    }
  }

  bool _isScopeCurrent(HapticRequestScope scope) =>
      scope._active &&
      identical(scope._owner, _scopeOwner) &&
      scope._generation == _generation;

  Duration _now() {
    final current = _clock();
    // The default Stopwatch is monotonic. Clamp an injected clock moving back
    // so it cannot bypass spacing or make cached actions appear expired.
    if (current > _observedTime) _observedTime = current;
    return _observedTime;
  }

  void _invalidateScopes() {
    _generation++;
    // Preserve recent tokens/cooldowns across Off/On and background/resume.
    // Neither transition may replay an action or bypass minimum spacing.
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _invalidateScopes();
  }

  @override
  void onClose() {
    _closed = true;
    _invalidateScopes();
    _tokens.clear();
    _lastDispatch = null;
    _lastStatusDispatch = null;
    _preferenceWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}

HapticDriver _defaultDriver(TargetPlatform platform, bool isWeb) =>
    !isWeb && platform == TargetPlatform.android
    ? FlutterAndroidHapticDriver(platform: platform, isWeb: isWeb)
    : const NoopHapticDriver();

Duration Function() _monotonicClock() {
  final stopwatch = Stopwatch()..start();
  return () => stopwatch.elapsed;
}
