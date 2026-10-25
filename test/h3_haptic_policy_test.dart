import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/tracked_preferences.dart';
import 'package:jain_stories_app/utils/verified_haptic_operation.dart';

import 'color_theme_test.dart' show initialize;

class _Driver implements HapticDriver {
  final signals = <HapticSignal>[];
  Future<void> Function()? result;

  @override
  Future<void> play(HapticSignal signal) {
    signals.add(signal);
    return result?.call() ?? Future<void>.value();
  }
}

class _Service extends BalnaduHapticService {
  _Service({
    required super.enabled,
    required super.driver,
    required super.clock,
    required super.platform,
    required super.isWeb,
  }) : super(mapping: HapticEventMapping.confirmedActions);

  final attempts = <String>[];

  @override
  void request(
    BalnaduHapticEvent event, {
    required Object token,
    HapticRequestScope? scope,
    bool accepted = true,
    bool actionEnabled = true,
    bool valueChanged = true,
    bool cancelled = false,
  }) {
    attempts.add(event.name);
    super.request(
      event,
      token: token,
      scope: scope,
      accepted: accepted,
      actionEnabled: actionEnabled,
      valueChanged: valueChanged,
      cancelled: cancelled,
    );
  }
}

class _Fixture {
  _Fixture({
    bool enabled = true,
    this.platform = TargetPlatform.android,
    this.isWeb = false,
  }) : enabled = enabled.obs {
    service = _Service(
      enabled: this.enabled,
      driver: driver,
      clock: () => now,
      platform: platform,
      isWeb: isWeb,
    );
    Get.put<BalnaduHapticService>(service);
    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
  }

  final RxBool enabled;
  final TargetPlatform platform;
  final bool isWeb;
  final driver = _Driver();
  late final _Service service;
  Duration now = Duration.zero;

  VerifiedHapticOperation operation({
    bool Function()? isCurrent,
    Object? token,
  }) => VerifiedHapticOperation.capture(
    isCurrent: isCurrent ?? () => true,
    token: token,
  );

  void advance(int milliseconds) => now += Duration(milliseconds: milliseconds);

  void record(String scenario) => _traces.add({
    'scenario': scenario,
    'preferenceEnabled': enabled.value,
    'targetPlatform': platform.name,
    'isWeb': isWeb,
    'semanticRequests': [...service.attempts],
    'semanticRequestCount': service.attempts.length,
    'driverSignals': driver.signals.map((signal) => signal.name).toList(),
    'driverSignalCount': driver.signals.length,
    'physicalVibrationVerified': false,
  });
}

final _traces = <Map<String, Object?>>[];
Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => Get.testMode = true);
  tearDown(Get.reset);
  tearDownAll(() {
    final file = File(
      '.codex-review/final_ui_h3/haptic_test_traces/h3_policy_trace.json',
    );
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'evidence': 'asserted injectable service/driver observations',
        'physicalVibrationVerified': false,
        'generatedBy': 'test/h3_haptic_policy_test.dart',
        'scenarios': _traces,
      }),
    );
  });

  test('named H3 mapping preserves the silent H1 default and H2 signals', () {
    const base = HapticEventMapping();
    const h3 = HapticEventMapping.confirmedActions;
    expect(base.confirmation, isNull);
    expect(base.warning, isNull);
    expect(h3.selection, base.selection);
    expect(h3.light, base.light);
    expect(h3.confirmation, HapticSignal.selection);
    expect(h3.warning, HapticSignal.light);
  });

  test('confirmed terminal success makes exactly one selection request', () {
    final f = _Fixture();
    final operation = f.operation();
    expect(f.driver.signals, isEmpty, reason: 'capture is silent');
    operation.confirmation();
    expect(f.service.attempts, ['confirmation']);
    expect(f.driver.signals, [HapticSignal.selection]);
    f.record('enabled confirmation');
  });

  test('existing terminal warning makes exactly one light request', () {
    final f = _Fixture();
    f.operation().warning();
    expect(f.service.attempts, ['warning']);
    expect(f.driver.signals, [HapticSignal.light]);
    f.record('enabled warning');
  });

  test(
    'duplicate callbacks stay consumed after central token expiry',
    () async {
      final f = _Fixture();
      final operation = f.operation();
      operation.confirmation();
      await _flush();
      f.advance(3000);
      operation.confirmation();
      operation.warning();
      expect(f.service.attempts, ['confirmation']);
      expect(f.driver.signals, [HapticSignal.selection]);
      f.record('deduplication beyond two-second token lifetime');
    },
  );

  test('explicitly disposed or cancelled operation is silent forever', () {
    final f = _Fixture();
    final operation = f.operation()..dispose();
    operation.confirmation();
    operation.warning();
    expect(f.service.attempts, isEmpty);
    expect(f.driver.signals, isEmpty);
  });

  test('noncurrent owner consumes result without delayed retry', () {
    final f = _Fixture();
    var current = false;
    final operation = f.operation(isCurrent: () => current);
    operation.confirmation();
    current = true;
    f.advance(3000);
    operation.confirmation();
    expect(f.service.attempts, isEmpty);
    expect(f.driver.signals, isEmpty);
  });

  test('throwing owner probe cannot block the original completed action', () {
    final f = _Fixture();
    final operation = f.operation(
      isCurrent: () => throw StateError('disposed'),
    );
    expect(operation.confirmation, returnsNormally);
    expect(f.driver.signals, isEmpty);
  });

  test('missing registration is safe and never recaptured at completion', () {
    final operation = VerifiedHapticOperation.capture(isCurrent: () => true);
    final f = _Fixture();
    operation.confirmation();
    expect(f.service.attempts, isEmpty);
    expect(f.driver.signals, isEmpty);
  });

  test('disabled preference makes zero driver calls and consumes outcome', () {
    final f = _Fixture(enabled: false);
    final operation = f.operation();
    operation.confirmation();
    expect(f.driver.signals, isEmpty);
    expect(f.service.attempts, ['confirmation']);
    f.record('preference disabled');
    f.enabled.value = true;
    f.advance(3000);
    operation.confirmation();
    expect(f.driver.signals, isEmpty);
    expect(f.service.attempts, ['confirmation']);
  });

  test('OFF then ON invalidates a previously captured completion scope', () {
    final f = _Fixture();
    final operation = f.operation();
    f.enabled.value = false;
    f.enabled.value = true;
    operation.confirmation();
    expect(f.driver.signals, isEmpty);
  });

  for (final lifecycle in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.detached,
  ]) {
    test('$lifecycle invalidates completion even after resume', () {
      final f = _Fixture();
      final operation = f.operation();
      f.service.didChangeAppLifecycleState(lifecycle);
      f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      operation.confirmation();
      expect(f.driver.signals, isEmpty);
    });
  }

  for (final platform in TargetPlatform.values) {
    if (platform == TargetPlatform.android) continue;
    test('$platform never physically dispatches confirmation or warning', () {
      final f = _Fixture(platform: platform);
      f.operation().confirmation();
      f.advance(600);
      f.operation().warning();
      expect(f.driver.signals, isEmpty);
      f.record('unsupported platform ${platform.name}');
    });
  }

  test('Web with Android target is still a physical no-op', () {
    final f = _Fixture(isWeb: true);
    f.operation().confirmation();
    f.advance(600);
    f.operation().warning();
    expect(f.driver.signals, isEmpty);
    f.record('Web no-op');
  });

  test(
    'status spacing remains 500ms and dropped result never retries',
    () async {
      final f = _Fixture();
      f.operation().confirmation();
      await _flush();
      f.advance(499);
      final dropped = f.operation();
      dropped.warning();
      expect(f.driver.signals, [HapticSignal.selection]);
      f.advance(1);
      dropped.warning();
      f.operation().warning();
      expect(f.driver.signals, [HapticSignal.selection, HapticSignal.light]);
    },
  );

  test('H3 respects global spacing after existing H2 light feedback', () async {
    final f = _Fixture();
    f.service.request(BalnaduHapticEvent.light, token: Object());
    await _flush();
    f.advance(119);
    f.operation().confirmation();
    expect(f.driver.signals, [HapticSignal.light]);
    f.advance(1);
    f.operation().confirmation();
    expect(f.driver.signals, [HapticSignal.light, HapticSignal.selection]);
  });

  test(
    'explicit phases can reuse a flow token with existing dedup policy',
    () async {
      final f = _Fixture();
      final token = Object();
      f.operation(token: token).warning();
      await _flush();
      f.advance(600);
      f.operation(token: token).confirmation();
      expect(f.driver.signals, [HapticSignal.light]);
    },
  );

  test(
    'service disposal prevents a previously captured operation dispatch',
    () {
      final f = _Fixture();
      final operation = f.operation();
      f.service.onClose();
      expect(operation.confirmation, returnsNormally);
      expect(f.driver.signals, isEmpty);
    },
  );

  test('pending driver drops another status without queueing', () async {
    final f = _Fixture();
    final pending = Completer<void>();
    f.driver.result = () => pending.future;
    f.operation().confirmation();
    f.advance(600);
    final dropped = f.operation();
    dropped.warning();
    pending.complete();
    await _flush();
    f.advance(600);
    dropped.warning();
    expect(f.driver.signals, [HapticSignal.selection]);
  });

  test('synchronous driver failure cannot fail completed business action', () {
    final f = _Fixture();
    f.driver.result = () => throw StateError('hardware unavailable');
    expect(f.operation().confirmation, returnsNormally);
    expect(f.driver.signals, [HapticSignal.selection]);
  });

  test('both terminal events remain physically silent with preference OFF', () {
    final f = _Fixture(enabled: false);
    f.operation().confirmation();
    f.advance(600);
    f.operation().warning();
    expect(f.service.attempts, ['confirmation', 'warning']);
    expect(f.driver.signals, isEmpty);
    f.record('both confirmation and warning while preference OFF');
  });

  test('background result is consumed and never replayed on resume', () {
    final f = _Fixture();
    f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
    final operation = f.operation();
    operation.warning();
    f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
    f.advance(3000);
    operation.warning();
    expect(f.service.attempts, ['warning']);
    expect(f.driver.signals, isEmpty);
    f.record('background warning dropped without delayed resume pulse');
  });

  test('late Future completion after owner disposal cannot dispatch', () async {
    final f = _Fixture();
    final pending = Completer<void>();
    final operation = f.operation();
    final completion = pending.future.then((_) => operation.confirmation());
    operation.dispose();
    pending.complete();
    await completion;
    expect(f.service.attempts, isEmpty);
    expect(f.driver.signals, isEmpty);
    f.record('late completion after disposed owner');
  });

  test(
    'asynchronous driver failure is swallowed without a queued retry',
    () async {
      final f = _Fixture();
      f.driver.result = () =>
          Future<void>.error(StateError('hardware rejected'));
      final failed = f.operation();
      failed.confirmation();
      await _flush();
      f.advance(3000);
      failed.confirmation();
      expect(f.driver.signals, [HapticSignal.selection]);
      f.driver.result = null;
      f.operation().warning();
      expect(f.driver.signals, [HapticSignal.selection, HapticSignal.light]);
      f.record(
        'asynchronous driver rejection no retry and later action available',
      );
    },
  );

  test(
    'exact shared device preference stays outside backup and tracked state',
    () async {
      await initialize();
      await Get.find<LanguageService>().init();
      final settings = Get.find<SettingsService>();
      expect(settings.appTouchFeedbackEnabled.value, isFalse);
      final driver = _Driver();
      var now = Duration.zero;
      final service = Get.put<BalnaduHapticService>(
        _Service(
          enabled: settings.appTouchFeedbackEnabled,
          driver: driver,
          clock: () => now,
          platform: TargetPlatform.android,
          isWeb: false,
        ),
      );
      service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(service.enabled, same(settings.appTouchFeedbackEnabled));
      await _flush();
      final changes = <String>[];
      final subscription = TrackedPreferences.changes.stream.listen(
        (change) => changes.add(change.key),
      );
      addTearDown(subscription.cancel);
      VerifiedHapticOperation.capture(isCurrent: () => true).confirmation();
      expect(driver.signals, isEmpty);
      expect(await settings.setAppTouchFeedbackEnabled(true), isTrue);
      await _flush();
      expect(changes, isEmpty);
      VerifiedHapticOperation.capture(isCurrent: () => true).confirmation();
      expect(driver.signals, [HapticSignal.selection]);
      await _flush();
      final backup = BackupService().createBackup();
      final encoded = jsonEncode(backup);
      expect(encoded, isNot(contains('haptic')));
      expect(encoded, isNot(contains('appTouchFeedback')));
      expect(await settings.setAppTouchFeedbackEnabled(false), isTrue);
      await BackupService().restore(BackupService.decodeAndValidate(encoded));
      expect(settings.appTouchFeedbackEnabled.value, isFalse);
      now += const Duration(seconds: 3);
      VerifiedHapticOperation.capture(isCurrent: () => true).warning();
      expect(driver.signals, [HapticSignal.selection]);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getKeys().where((key) => key.contains('haptic')), [
        SettingsService.appTouchFeedbackPreferenceKey,
      ]);
      _traces.add({
        'scenario':
            'one shared device preference default OFF and excluded from backup',
        'sameRxBoolInstance': identical(
          service.enabled,
          settings.appTouchFeedbackEnabled,
        ),
        'backupContainsHapticPreference': false,
        'restoredDevicePreference': settings.appTouchFeedbackEnabled.value,
        'driverSignals': driver.signals.map((signal) => signal.name).toList(),
        'physicalVibrationVerified': false,
      });
    },
  );

  group('production Android method channel with named H3 mapping', () {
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
      'confirmed status signals invoke only selectionClick and lightImpact',
      () async {
        var now = Duration.zero;
        final service = Get.put<BalnaduHapticService>(
          BalnaduHapticService(
            enabled: true.obs,
            clock: () => now,
            platform: TargetPlatform.android,
            isWeb: false,
            mapping: HapticEventMapping.confirmedActions,
          ),
        );
        service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        VerifiedHapticOperation.capture(isCurrent: () => true).confirmation();
        await _flush();
        now += const Duration(milliseconds: 500);
        VerifiedHapticOperation.capture(isCurrent: () => true).warning();
        await _flush();
        now += const Duration(milliseconds: 120);
        service.request(BalnaduHapticEvent.selection, token: Object());
        await _flush();
        now += const Duration(milliseconds: 120);
        service.request(BalnaduHapticEvent.light, token: Object());
        await _flush();
        expect(calls.map((call) => call.method), [
          'HapticFeedback.vibrate',
          'HapticFeedback.vibrate',
          'HapticFeedback.vibrate',
          'HapticFeedback.vibrate',
        ]);
        expect(calls.map((call) => call.arguments), [
          'HapticFeedbackType.selectionClick',
          'HapticFeedbackType.lightImpact',
          'HapticFeedbackType.selectionClick',
          'HapticFeedbackType.lightImpact',
        ]);
        _traces.add({
          'scenario':
              'named H3 mapping through production Flutter Android driver',
          'events': ['confirmation', 'warning', 'selection', 'light'],
          'mockedPlatformMethods': calls.map((call) => call.method).toList(),
          'mockedPlatformArguments': calls
              .map((call) => call.arguments)
              .toList(),
          'physicalVibrationVerified': false,
        });
      },
    );

    test(
      'OFF Android, Web Android and desktop make zero platform calls',
      () async {
        for (final config in [
          (false, false, TargetPlatform.android),
          (true, true, TargetPlatform.android),
          (true, false, TargetPlatform.windows),
          (true, false, TargetPlatform.linux),
          (true, false, TargetPlatform.macOS),
        ]) {
          Get.reset();
          var now = Duration.zero;
          final service = Get.put<BalnaduHapticService>(
            BalnaduHapticService(
              enabled: config.$1.obs,
              clock: () => now,
              platform: config.$3,
              isWeb: config.$2,
              mapping: HapticEventMapping.confirmedActions,
            ),
          );
          service.didChangeAppLifecycleState(AppLifecycleState.resumed);
          VerifiedHapticOperation.capture(isCurrent: () => true).confirmation();
          await _flush();
          now += const Duration(milliseconds: 600);
          VerifiedHapticOperation.capture(isCurrent: () => true).warning();
          await _flush();
          expect(calls, isEmpty, reason: '$config');
          _traces.add({
            'scenario': 'production driver guarded physical no-op',
            'preferenceEnabled': config.$1,
            'isWeb': config.$2,
            'targetPlatform': config.$3.name,
            'mockedPlatformCallCount': calls.length,
            'physicalVibrationVerified': false,
          });
        }
      },
    );

    test(
      'missing Android plugin remains safe and never retries old result',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              calls.add(call);
              throw MissingPluginException('no haptic implementation');
            });
        var now = Duration.zero;
        final service = Get.put<BalnaduHapticService>(
          BalnaduHapticService(
            enabled: true.obs,
            clock: () => now,
            platform: TargetPlatform.android,
            isWeb: false,
            mapping: HapticEventMapping.confirmedActions,
          ),
        );
        service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        final operation = VerifiedHapticOperation.capture(
          isCurrent: () => true,
        );
        expect(operation.confirmation, returnsNormally);
        await _flush();
        now += const Duration(seconds: 3);
        operation.confirmation();
        expect(calls, hasLength(1));
        VerifiedHapticOperation.capture(isCurrent: () => true).warning();
        await _flush();
        expect(calls, hasLength(2));
        expect(calls.map((call) => call.arguments), [
          'HapticFeedbackType.selectionClick',
          'HapticFeedbackType.lightImpact',
        ]);
        _traces.add({
          'scenario':
              'missing plugin caught with no retry or blocked later action',
          'mockedPlatformArguments': calls
              .map((call) => call.arguments)
              .toList(),
          'physicalVibrationVerified': false,
        });
      },
    );
  });
}
