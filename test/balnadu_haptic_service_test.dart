import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';

class _RecordingDriver implements HapticDriver {
  final signals = <HapticSignal>[];
  Future<void> Function()? result;

  @override
  Future<void> play(HapticSignal signal) {
    signals.add(signal);
    return result?.call() ?? Future<void>.value();
  }
}

class _Clock {
  Duration now = Duration.zero;
  Duration read() => now;
  void advance(int milliseconds) => now += Duration(milliseconds: milliseconds);
}

class _Fixture {
  _Fixture({
    bool enabled = true,
    TargetPlatform platform = TargetPlatform.android,
    bool isWeb = false,
    HapticEventMapping mapping = const HapticEventMapping(),
    HapticEventPolicy policy = const HapticEventPolicy(),
  }) : enabled = enabled.obs {
    service = BalnaduHapticService(
      enabled: this.enabled,
      driver: driver,
      clock: clock.read,
      platform: platform,
      isWeb: isWeb,
      mapping: mapping,
      policy: policy,
    )..onInit();
    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
    addTearDown(service.onClose);
  }

  final RxBool enabled;
  final driver = _RecordingDriver();
  final clock = _Clock();
  late final BalnaduHapticService service;
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Android driver', () {
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    test(
      'only selection and light map to the expected Flutter calls',
      () async {
        final driver = FlutterAndroidHapticDriver(
          platform: TargetPlatform.android,
          isWeb: false,
        );
        await driver.play(HapticSignal.selection);
        await driver.play(HapticSignal.light);
        expect(calls.map((call) => call.method), [
          'HapticFeedback.vibrate',
          'HapticFeedback.vibrate',
        ]);
        expect(calls.map((call) => call.arguments), [
          'HapticFeedbackType.selectionClick',
          'HapticFeedbackType.lightImpact',
        ]);
      },
    );

    test(
      'Web driver never invokes a platform method even with Android target',
      () async {
        final driver = FlutterAndroidHapticDriver(
          platform: TargetPlatform.android,
          isWeb: true,
        );
        for (final signal in HapticSignal.values) {
          await driver.play(signal);
        }
        expect(calls, isEmpty);
      },
    );

    test(
      'every unsupported target and the no-op driver make zero calls',
      () async {
        for (final platform in TargetPlatform.values) {
          if (platform == TargetPlatform.android) continue;
          final driver = FlutterAndroidHapticDriver(
            platform: platform,
            isWeb: false,
          );
          for (final signal in HapticSignal.values) {
            await driver.play(signal);
            await const NoopHapticDriver().play(signal);
          }
        }
        expect(calls, isEmpty);
      },
    );
  });

  group('Eligibility and semantic boundaries', () {
    test(
      'disabled preference blocks all requests and enabling makes no pulse',
      () {
        final f = _Fixture(enabled: false);
        for (final event in BalnaduHapticEvent.values) {
          f.service.request(event, token: event);
        }
        expect(f.driver.signals, isEmpty);
        f.enabled.value = true;
        expect(f.driver.signals, isEmpty);
        f.service.request(BalnaduHapticEvent.selection, token: 'accepted');
        expect(f.driver.signals, [HapticSignal.selection]);
      },
    );

    test('Web service suppresses even an injected recording driver', () {
      final f = _Fixture(isWeb: true);
      expect(f.service.isSupported, isFalse);
      f.service.request(BalnaduHapticEvent.light, token: 1);
      expect(f.driver.signals, isEmpty);
    });

    test('desktop and iOS services suppress injected drivers', () {
      for (final platform in TargetPlatform.values) {
        if (platform == TargetPlatform.android) continue;
        final f = _Fixture(platform: platform);
        expect(f.service.isSupported, isFalse);
        f.service.request(BalnaduHapticEvent.light, token: platform);
        expect(f.driver.signals, isEmpty);
      }
    });

    test('Android eligibility is true without claiming hardware detection', () {
      final f = _Fixture(enabled: false);
      expect(f.service.isSupported, isTrue);
    });

    test('default semantic status events remain silent', () {
      final f = _Fixture();
      f.service.request(BalnaduHapticEvent.confirmation, token: 1);
      f.service.request(BalnaduHapticEvent.warning, token: 2);
      expect(f.driver.signals, isEmpty);
    });

    test('selection and light default mappings are exact', () async {
      final f = _Fixture();
      f.service.request(BalnaduHapticEvent.selection, token: 1);
      await _flush();
      f.clock.advance(120);
      f.service.request(BalnaduHapticEvent.light, token: 2);
      expect(f.driver.signals, [HapticSignal.selection, HapticSignal.light]);
    });

    test(
      'cancelled, disabled, unaccepted and unchanged actions consume no token',
      () {
        final f = _Fixture();
        f.service.request(
          BalnaduHapticEvent.selection,
          token: 'action',
          accepted: false,
        );
        f.service.request(
          BalnaduHapticEvent.selection,
          token: 'action',
          actionEnabled: false,
        );
        f.service.request(
          BalnaduHapticEvent.selection,
          token: 'action',
          valueChanged: false,
        );
        f.service.request(
          BalnaduHapticEvent.selection,
          token: 'action',
          cancelled: true,
        );
        expect(f.driver.signals, isEmpty);
        f.service.request(BalnaduHapticEvent.selection, token: 'action');
        expect(f.driver.signals, [HapticSignal.selection]);
      },
    );

    test(
      'mapping can suppress an ordinary signal without invoking a driver',
      () {
        final f = _Fixture(mapping: const HapticEventMapping(light: null));
        f.service.request(BalnaduHapticEvent.light, token: 1);
        expect(f.driver.signals, isEmpty);
      },
    );
  });

  group('Bounded deduplication and rate policy', () {
    test('one token deduplicates repeated and cross-event delivery', () async {
      final f = _Fixture();
      f.service.request(BalnaduHapticEvent.selection, token: 'same');
      await _flush();
      f.clock.advance(500);
      f.service.request(BalnaduHapticEvent.light, token: 'same');
      f.service.request(BalnaduHapticEvent.selection, token: 'same');
      expect(f.driver.signals, [HapticSignal.selection]);
    });

    test('normal requests obey the exact 120 ms boundary', () async {
      final f = _Fixture();
      f.service.request(BalnaduHapticEvent.light, token: 1);
      await _flush();
      f.clock.advance(119);
      f.service.request(BalnaduHapticEvent.light, token: 2);
      expect(f.driver.signals, hasLength(1));
      f.clock.advance(1);
      f.service.request(BalnaduHapticEvent.selection, token: 3);
      expect(f.driver.signals, [HapticSignal.light, HapticSignal.selection]);
    });

    test('a rate-dropped token cannot retry as a delayed buzz', () async {
      final f = _Fixture();
      f.service.request(BalnaduHapticEvent.light, token: 1);
      await _flush();
      f.clock.advance(10);
      f.service.request(BalnaduHapticEvent.light, token: 'dropped');
      f.clock.advance(200);
      f.service.request(BalnaduHapticEvent.light, token: 'dropped');
      expect(f.driver.signals, hasLength(1));
      f.service.request(BalnaduHapticEvent.light, token: 'new');
      expect(f.driver.signals, hasLength(2));
    });

    test(
      'configured status events obey 500 ms as well as global spacing',
      () async {
        final f = _Fixture(
          mapping: const HapticEventMapping(
            confirmation: HapticSignal.selection,
            warning: HapticSignal.light,
          ),
        );
        f.service.request(BalnaduHapticEvent.confirmation, token: 1);
        await _flush();
        f.clock.advance(120);
        f.service.request(BalnaduHapticEvent.light, token: 2);
        await _flush();
        f.clock.advance(379);
        f.service.request(BalnaduHapticEvent.warning, token: 3);
        expect(f.driver.signals, hasLength(2));
        f.clock.advance(1);
        f.service.request(BalnaduHapticEvent.warning, token: 4);
        expect(f.driver.signals, [
          HapticSignal.selection,
          HapticSignal.light,
          HapticSignal.light,
        ]);
      },
    );

    test('status events cannot bypass ordinary global spacing', () async {
      final f = _Fixture(
        mapping: const HapticEventMapping(confirmation: HapticSignal.selection),
      );
      f.service.request(BalnaduHapticEvent.light, token: 1);
      await _flush();
      f.clock.advance(119);
      f.service.request(BalnaduHapticEvent.confirmation, token: 2);
      expect(f.driver.signals, hasLength(1));
    });

    test('default token lifetime expires at two seconds', () async {
      final f = _Fixture();
      f.service.request(BalnaduHapticEvent.selection, token: 'same');
      await _flush();
      f.clock.advance(1999);
      f.service.request(BalnaduHapticEvent.selection, token: 'same');
      expect(f.driver.signals, hasLength(1));
      f.clock.advance(1);
      f.service.request(BalnaduHapticEvent.selection, token: 'same');
      expect(f.driver.signals, hasLength(2));
    });

    test(
      'cache evicts oldest at the configured bound, without needing TTL',
      () async {
        final f = _Fixture(
          policy: const HapticEventPolicy(
            minimumSpacing: Duration.zero,
            tokenCapacity: 2,
          ),
        );
        for (final token in [1, 2, 3]) {
          f.service.request(BalnaduHapticEvent.selection, token: token);
          await _flush();
        }
        f.service.request(BalnaduHapticEvent.light, token: 2);
        expect(f.driver.signals, hasLength(3));
        f.service.request(BalnaduHapticEvent.light, token: 1);
        expect(f.driver.signals, hasLength(4));
      },
    );

    test('default capacity is 128 tokens and all limits are explicit', () {
      const policy = HapticEventPolicy();
      expect(policy.tokenCapacity, 128);
      expect(policy.tokenLifetime, const Duration(seconds: 2));
      expect(policy.minimumSpacing, const Duration(milliseconds: 120));
      expect(policy.statusSpacing, const Duration(milliseconds: 500));
    });

    test('backward clock movement cannot bypass spacing', () async {
      final f = _Fixture();
      f.clock.advance(200);
      f.service.request(BalnaduHapticEvent.light, token: 1);
      await _flush();
      f.clock.now = const Duration(milliseconds: 10);
      f.service.request(BalnaduHapticEvent.light, token: 2);
      expect(f.driver.signals, hasLength(1));
      f.clock.now = const Duration(milliseconds: 320);
      f.service.request(BalnaduHapticEvent.light, token: 3);
      expect(f.driver.signals, hasLength(2));
    });
  });

  group('Lifetimes and nonblocking failures', () {
    test(
      'a never-completing driver does not block callbacks or create more requests',
      () {
        final f = _Fixture();
        f.driver.result = () => Completer<void>().future;
        var callbacks = 0;
        for (var action = 0; action < 2000; action++) {
          f.clock.advance(120);
          f.service.request(BalnaduHapticEvent.light, token: action);
          callbacks++;
        }
        expect(callbacks, 2000);
        expect(f.driver.signals, hasLength(1));
      },
    );

    test(
      'in-flight drops are never queued and their token cannot retry',
      () async {
        final f = _Fixture();
        final pending = Completer<void>();
        f.driver.result = () => pending.future;
        f.service.request(BalnaduHapticEvent.light, token: 1);
        f.clock.advance(120);
        f.service.request(BalnaduHapticEvent.light, token: 2);
        pending.complete();
        await _flush();
        expect(f.driver.signals, hasLength(1));
        f.service.request(BalnaduHapticEvent.light, token: 2);
        expect(f.driver.signals, hasLength(1));
        f.driver.result = null;
        f.service.request(BalnaduHapticEvent.light, token: 3);
        expect(f.driver.signals, hasLength(2));
      },
    );

    for (final error in <Object>[
      MissingPluginException('No haptic plugin'),
      PlatformException(code: 'no_haptics'),
      StateError('Injected driver failed'),
    ]) {
      test(
        'asynchronous ${error.runtimeType} is swallowed and does not retry',
        () async {
          final f = _Fixture();
          f.driver.result = () => Future<void>.error(error);
          expect(
            () => f.service.request(BalnaduHapticEvent.light, token: 1),
            returnsNormally,
          );
          await _flush();
          expect(f.driver.signals, hasLength(1));
          f.clock.advance(120);
          f.driver.result = null;
          f.service.request(BalnaduHapticEvent.selection, token: 2);
          expect(f.driver.signals, hasLength(2));
        },
      );
    }

    test(
      'synchronous driver throw is swallowed, consumes its token and recovers',
      () async {
        final f = _Fixture();
        f.driver.result = () => throw StateError('Synchronous failure');
        expect(
          () => f.service.request(BalnaduHapticEvent.light, token: 1),
          returnsNormally,
        );
        f.clock.advance(120);
        f.driver.result = null;
        f.service.request(BalnaduHapticEvent.light, token: 1);
        expect(f.driver.signals, hasLength(1));
        f.service.request(BalnaduHapticEvent.selection, token: 2);
        expect(f.driver.signals, hasLength(2));
        await _flush();
      },
    );

    test('invalidated owner scope suppresses an async completion', () {
      final f = _Fixture();
      final scope = f.service.createScope();
      scope.invalidate();
      f.service.request(BalnaduHapticEvent.selection, token: 1, scope: scope);
      expect(f.driver.signals, isEmpty);
      f.service.request(
        BalnaduHapticEvent.selection,
        token: 1,
        scope: f.service.createScope(),
      );
      expect(f.driver.signals, hasLength(1));
    });

    test('scope from a different service is rejected', () {
      final first = _Fixture();
      final second = _Fixture();
      second.service.request(
        BalnaduHapticEvent.light,
        token: 1,
        scope: first.service.createScope(),
      );
      expect(second.driver.signals, isEmpty);
    });

    test('Off immediately blocks requests and invalidates previous scopes', () {
      final f = _Fixture();
      final beforeOff = f.service.createScope();
      f.enabled.value = false;
      f.service.request(BalnaduHapticEvent.light, token: 1);
      f.enabled.value = true;
      f.service.request(BalnaduHapticEvent.light, token: 1, scope: beforeOff);
      expect(f.driver.signals, isEmpty);
      f.service.request(
        BalnaduHapticEvent.light,
        token: 1,
        scope: f.service.createScope(),
      );
      expect(f.driver.signals, hasLength(1));
    });

    for (final transition in ['Off/On', 'pause/resume']) {
      test('$transition preserves token history and global spacing', () async {
        final f = _Fixture();
        f.service.request(BalnaduHapticEvent.light, token: 'original');
        await _flush();
        f.clock.advance(10);
        if (transition == 'Off/On') {
          f.enabled.value = false;
          f.enabled.value = true;
        } else {
          f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
          f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        }
        f.service.request(BalnaduHapticEvent.selection, token: 'original');
        f.service.request(BalnaduHapticEvent.selection, token: 'too-soon');
        expect(f.driver.signals, [HapticSignal.light]);
        f.clock.advance(110);
        f.service.request(BalnaduHapticEvent.selection, token: 'original');
        f.service.request(BalnaduHapticEvent.selection, token: 'too-soon');
        expect(f.driver.signals, [HapticSignal.light]);
        f.service.request(BalnaduHapticEvent.selection, token: 'new-action');
        expect(f.driver.signals, [HapticSignal.light, HapticSignal.selection]);
      });
    }

    for (final lifecycle in AppLifecycleState.values.where(
      (state) => state != AppLifecycleState.resumed,
    )) {
      test(
        '${lifecycle.name} drops requests and old scopes stay invalid after resume',
        () {
          final f = _Fixture();
          final scope = f.service.createScope();
          f.service.didChangeAppLifecycleState(lifecycle);
          f.service.request(BalnaduHapticEvent.light, token: 1);
          f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
          f.service.request(BalnaduHapticEvent.light, token: 1, scope: scope);
          expect(f.driver.signals, isEmpty);
          f.service.request(
            BalnaduHapticEvent.light,
            token: 1,
            scope: f.service.createScope(),
          );
          expect(f.driver.signals, hasLength(1));
        },
      );
    }

    test(
      'closing the service prevents later requests and safely absorbs late errors',
      () async {
        final enabled = true.obs;
        final driver = _RecordingDriver();
        final pending = Completer<void>();
        driver.result = () => pending.future;
        final service = BalnaduHapticService(
          enabled: enabled,
          driver: driver,
          platform: TargetPlatform.android,
          isWeb: false,
        )..onInit();
        service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        service.request(BalnaduHapticEvent.light, token: 1);
        service.onClose();
        service.request(BalnaduHapticEvent.light, token: 2);
        enabled.value = false;
        pending.completeError(PlatformException(code: 'late_error'));
        await _flush();
        expect(driver.signals, hasLength(1));
      },
    );

    test(
      'Off and background do not release an unresolved driver for more calls',
      () {
        final f = _Fixture();
        f.driver.result = () => Completer<void>().future;
        f.service.request(BalnaduHapticEvent.light, token: 1);
        f.enabled.value = false;
        f.enabled.value = true;
        f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
        f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        f.clock.advance(1000);
        f.service.request(BalnaduHapticEvent.light, token: 2);
        expect(f.driver.signals, hasLength(1));
      },
    );
  });
}
