import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart' show XFile;
import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/data/sample_quiz.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/screens/interactive_quiz_screen.dart';
import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';

import 'color_theme_test.dart' show initialize;

class _Driver implements HapticDriver {
  final calls = <HapticSignal>[];
  @override
  Future<void> play(HapticSignal signal) async => calls.add(signal);
}

class _Service extends BalnaduHapticService {
  _Service({
    required super.enabled,
    required super.driver,
    required super.clock,
    required super.platform,
    required super.isWeb,
  }) : super(mapping: HapticEventMapping.confirmedActions);

  final events = <BalnaduHapticEvent>[];
  final tokens = <Object>[];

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
    events.add(event);
    tokens.add(token);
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

class _ControlledProgress extends ProgressService {
  bool failRecord = false;
  bool failRestore = false;
  Completer<void>? restoreGate;
  int recordCalls = 0;
  int restoreCalls = 0;

  @override
  void recordQuizResult({
    required String storyId,
    required String storyTitle,
    required int score,
    required int total,
    String? quizId,
    Map<String, QuizAnswer> answers = const {},
  }) {
    recordCalls++;
    if (failRecord) throw StateError('injected result rejection');
    super.recordQuizResult(
      storyId: storyId,
      storyTitle: storyTitle,
      score: score,
      total: total,
      quizId: quizId,
      answers: answers,
    );
  }

  @override
  Future<void> restoreBackupData(Map<String, dynamic> data) async {
    restoreCalls++;
    if (restoreGate case final gate?) await gate.future;
    if (failRestore) throw StateError('injected restore failure');
    await super.restoreBackupData(data);
  }
}

final class _PickedFile extends PlatformFile {
  _PickedFile(this.bytes, {this.reportedLength, this.readGate, this.readError});
  final Uint8List bytes;
  final int? reportedLength;
  final Completer<Uint8List>? readGate;
  final Object? readError;
  @override
  String get name => 'Balnadu_Backup_fixture.json';
  @override
  Uri get uri => Uri.parse('memory:Balnadu_Backup_fixture.json');
  @override
  XFile get xFile => XFile.fromData(bytes, name: name);
  @override
  int? lengthSync() => reportedLength ?? bytes.length;
  @override
  Future<int?> length() async => lengthSync();
  @override
  Future<Uint8List> readAsBytes() async {
    if (readError case final error?) throw error;
    if (readGate case final gate?) return gate.future;
    return bytes;
  }

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

class _Picker extends FilePickerPlatform {
  Future<PlatformFile?> Function()? result;
  int picks = 0;
  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    picks++;
    expect(type, FileType.custom);
    expect(allowedExtensions, ['json']);
    return result?.call();
  }
}

class _Fixture {
  _Fixture({
    required this.progress,
    required this.service,
    required this.driver,
  });
  final _ControlledProgress progress;
  final _Service service;
  final _Driver driver;
  Duration now = Duration.zero;
  void advance([int milliseconds = 600]) =>
      now += Duration(milliseconds: milliseconds);
  void record(String scenario) => _traces.add({
    'scenario': scenario,
    'semanticRequests': service.events.map((event) => event.name).toList(),
    'driverSignals': driver.calls.map((signal) => signal.name).toList(),
    'recordCalls': progress.recordCalls,
    'restoreCalls': progress.restoreCalls,
    'physicalVibrationVerified': false,
  });
}

final _traces = <Map<String, Object?>>[];

Future<_Fixture> _mount(
  WidgetTester tester, {
  Widget Function()? screen,
  bool enabled = true,
  TargetPlatform platform = TargetPlatform.android,
  bool isWeb = false,
}) async {
  final theme = await initialize();
  final language = Get.find<LanguageService>();
  await language.init();
  await Get.delete<ProgressService>(force: true);
  final progress = _ControlledProgress();
  await progress.init();
  progress.earnedBadgeIds.addAll(allBadges.map((badge) => badge.id));
  progress.earlyBirdAchieved.value = true;
  progress.nightOwlAchieved.value = true;
  Get.put<ProgressService>(progress);
  final settings = Get.find<SettingsService>();
  await settings.setAppTouchFeedbackEnabled(enabled);
  final driver = _Driver();
  late _Fixture fixture;
  final service = _Service(
    enabled: settings.appTouchFeedbackEnabled,
    driver: driver,
    clock: () => fixture.now,
    platform: platform,
    isWeb: isWeb,
  );
  fixture = _Fixture(progress: progress, service: service, driver: driver);
  Get.put<BalnaduHapticService>(service);
  service.didChangeAppLifecycleState(AppLifecycleState.resumed);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: LanguageService.english,
      fallbackLocale: LanguageService.english,
      theme: theme.themeData,
      home: screen?.call() ?? const SettingsScreen(),
    ),
  );
  await tester.pumpAndSettle();
  return fixture;
}

Future<void> _show(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      control,
      300,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 60,
    );
  }
  await Scrollable.ensureVisible(tester.element(control), alignment: .4);
  await tester.pumpAndSettle();
  expect(control.hitTestable(), findsOneWidget);
}

Future<void> _tapImport(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('settings_import_data'));
  await _show(tester, button);
  await tester.tap(button);
  await tester.pump();
}

Future<void> _acceptRestore(WidgetTester tester) async {
  await tester.pumpAndSettle();
  expect(find.text('settings_restore_title'.tr), findsOneWidget);
  await tester.tap(
    find.widgetWithText(ElevatedButton, 'settings_restore_button'.tr),
  );
  await tester.pump();
}

Uint8List _backupBytes() =>
    Uint8List.fromList(utf8.encode(jsonEncode(BackupService().createBackup())));

void _solve(InteractiveQuizSession session) {
  final q = session.question;
  if (q.type == QuizQuestionType.matching) {
    q.correctPairs.forEach(session.match);
  } else if (q.type == QuizQuestionType.ordering) {
    for (var i = 0; i < q.correctIds.length; i++) {
      session.reorder(session.answer.ids.indexOf(q.correctIds[i]), i);
    }
  } else {
    for (final id in q.correctIds) {
      session.choose(id);
    }
  }
}

Future<QuizController> _tapLegacyFinalAnswer(WidgetTester tester) async {
  final controller = Get.find<QuizController>();
  final questions = quizForStory('bahubali');
  controller.currentIndex.value = questions.length - 1;
  controller.score.value = (questions.length - 1) * pointsPerQuestion;
  await tester.pump();
  final key = ValueKey(
    'q${questions.length - 1}_option${questions.last.correctOptionIndex}',
  );
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pump();
  return controller;
}

Future<dynamic> _prepareInteractiveFinal(WidgetTester tester) async {
  final dynamic state = tester.state(find.byType(InteractiveQuizScreen));
  final session = state.session as InteractiveQuizSession;
  for (var i = 0; i < session.questions.length; i++) {
    _solve(session);
    session.submit();
    if (i < session.questions.length - 1) session.next();
  }
  state.setState(() {});
  await tester.pump();
  await _show(tester, find.byKey(const ValueKey('quiz_next')));
  return state;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FilePickerPlatform originalPicker;
  late _Picker picker;

  setUp(() {
    originalPicker = FilePickerPlatform.instance;
    picker = _Picker();
    FilePickerPlatform.instance = picker;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter_tts'),
          (_) async => 1,
        );
  });
  tearDown(() async {
    FilePickerPlatform.instance = originalPicker;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
    Get.reset();
  });
  tearDownAll(() {
    final file = File(
      '.codex-review/final_ui_h3/haptic_test_traces/h3_event_owner_trace.json',
    );
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert({
        'evidence':
            'real Flutter event owners with injected service and driver',
        'physicalVibrationVerified': false,
        'scenarios': _traces,
      }),
    );
  });

  testWidgets(
    'legacy final result confirms only after original delayed commit',
    (tester) async {
      final f = await _mount(
        tester,
        screen: () => QuizScreen(storyId: 'bahubali'),
      );
      final controller = await _tapLegacyFinalAnswer(tester);
      expect(f.service.events, isEmpty);
      expect(f.progress.recordCalls, 0);
      await tester.pump(const Duration(milliseconds: 1100));
      // The existing perfect-score confetti deliberately keeps animating.
      await tester.pump(const Duration(seconds: 1));
      expect(controller.finished.value, isTrue);
      expect(f.progress.recordCalls, 1);
      expect(f.progress.all.single.score, 100);
      expect(f.service.events, [BalnaduHapticEvent.confirmation]);
      expect(f.driver.calls, [HapticSignal.selection]);
      f.advance(3000);
      controller.selectAnswer(0, 0, 10);
      expect(f.service.events, hasLength(1));
      f.record('legacy result accepted, duplicate callback silent beyond TTL');
    },
  );

  testWidgets('legacy ordinary answer remains silent', (tester) async {
    final f = await _mount(
      tester,
      screen: () => QuizScreen(storyId: 'bahubali'),
    );
    final correct = quizForStory('bahubali').first.correctOptionIndex;
    await tester.tap(find.byKey(ValueKey('q0_option$correct')));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();
    expect(Get.find<QuizController>().currentIndex.value, 1);
    expect(f.progress.recordCalls, 0);
    expect(f.service.events, isEmpty);
    expect(f.driver.calls, isEmpty);
  });

  for (final mode in ['noncurrent', 'disposed', 'background', 'disabled']) {
    testWidgets('legacy delayed completion cannot pulse after $mode', (
      tester,
    ) async {
      final f = await _mount(
        tester,
        screen: () => QuizScreen(storyId: 'bahubali'),
      );
      await _tapLegacyFinalAnswer(tester);
      if (mode == 'noncurrent') {
        unawaited(Get.to<void>(() => const Scaffold(body: Text('covered')))!);
        await tester.pump();
      } else if (mode == 'disposed') {
        await tester.pumpWidget(const SizedBox.shrink());
      } else if (mode == 'background') {
        f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
        f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      } else {
        await Get.find<SettingsService>().setAppTouchFeedbackEnabled(false);
      }
      await tester.pump(const Duration(milliseconds: 1100));
      // Do not wait for the existing repeating perfect-score confetti to stop.
      await tester.pump(const Duration(seconds: 1));
      expect(f.driver.calls, isEmpty);
      f.record('legacy delayed completion suppressed after $mode');
    });
  }

  testWidgets(
    'interactive final Next confirms accepted result once and retry gets new owner',
    (tester) async {
      final f = await _mount(
        tester,
        screen: () => const InteractiveQuizScreen(
          storyId: 'sukumaraswami',
          variant: QuizVariant.story,
        ),
      );
      final dynamic state = await _prepareInteractiveFinal(tester);
      expect(f.service.events, isEmpty);
      await tester.tap(find.byKey(const ValueKey('quiz_next')));
      await tester.pumpAndSettle();
      expect(f.progress.recordCalls, 1);
      expect(f.service.events, [BalnaduHapticEvent.confirmation]);
      expect(f.driver.calls, [HapticSignal.selection]);
      f.advance(3000);
      state.next();
      await tester.pumpAndSettle();
      expect(f.service.events, hasLength(1));
      await _show(tester, find.text('iq_retry'.tr));
      await tester.tap(find.text('iq_retry'.tr));
      await tester.pumpAndSettle();
      await _prepareInteractiveFinal(tester);
      await tester.tap(find.byKey(const ValueKey('quiz_next')));
      await tester.pumpAndSettle();
      expect(f.progress.recordCalls, 2);
      expect(f.service.events, [
        BalnaduHapticEvent.confirmation,
        BalnaduHapticEvent.confirmation,
      ]);
      expect(identical(f.service.tokens[0], f.service.tokens[1]), isFalse);
      expect(f.driver.calls, hasLength(2));
      f.record(
        'interactive accepted result, duplicate suppression, explicit retry new owner',
      );
    },
  );

  testWidgets('rejected interactive result callback produces no confirmation', (
    tester,
  ) async {
    final f = await _mount(
      tester,
      screen: () => const InteractiveQuizScreen(
        storyId: 'sukumaraswami',
        variant: QuizVariant.story,
      ),
    );
    await _prepareInteractiveFinal(tester);
    f.progress.failRecord = true;
    final callback = tester
        .widget<FilledButton>(find.byKey(const ValueKey('quiz_next')))
        .onPressed!;
    expect(callback, throwsStateError);
    expect(f.service.events, isEmpty);
    expect(f.driver.calls, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    f.record('original interactive result callback rejected; no confirmation');
  });

  testWidgets(
    'restore request is silent until existing restore Future succeeds',
    (tester) async {
      final f = await _mount(tester);
      final bytes = _backupBytes();
      final gate = Completer<void>();
      f.progress.restoreGate = gate;
      picker.result = () async => _PickedFile(bytes);
      await _tapImport(tester);
      await _acceptRestore(tester);
      for (var i = 0; i < 10 && f.progress.restoreCalls == 0; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(f.progress.restoreCalls, 1);
      expect(f.driver.calls, isEmpty);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('settings_restore_success'.tr), findsOneWidget);
      expect(f.service.events, [BalnaduHapticEvent.confirmation]);
      expect(f.driver.calls, [HapticSignal.selection]);
      f.record('validated restore Future completed and existing success shown');
    },
  );

  testWidgets('failed restore uses existing warning and never confirms', (
    tester,
  ) async {
    final f = await _mount(tester);
    picker.result = () async => _PickedFile(_backupBytes());
    f.progress.failRestore = true;
    await _tapImport(tester);
    await _acceptRestore(tester);
    await tester.pumpAndSettle();
    expect(find.text('settings_import_failed'.tr), findsOneWidget);
    expect(f.service.events, [BalnaduHapticEvent.warning]);
    expect(f.driver.calls, [HapticSignal.light]);
    f.record('restore failed; original error message and one warning');
  });

  testWidgets(
    'explicit Restore acceptance starts fresh scope after picker lifecycle',
    (tester) async {
      final f = await _mount(tester);
      final bytes = _backupBytes();
      picker.result = () async {
        f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
        f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
        return _PickedFile(bytes);
      };
      await _tapImport(tester);
      await tester.pumpAndSettle();
      expect(f.driver.calls, isEmpty);
      // A second lifecycle change invalidates the validation phase. The actual
      // Restore acceptance is a new explicit action, never an automatic replay.
      f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
      f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await _acceptRestore(tester);
      await tester.pumpAndSettle();
      expect(f.service.events, [BalnaduHapticEvent.confirmation]);
      expect(f.driver.calls, [HapticSignal.selection]);
      f.record('explicit Restore acceptance after picker/validation lifecycle');
    },
  );

  testWidgets(
    'restore completion after background resume never replays feedback',
    (tester) async {
      final f = await _mount(tester);
      final bytes = _backupBytes();
      final gate = Completer<void>();
      f.progress.restoreGate = gate;
      picker.result = () async => _PickedFile(bytes);
      await _tapImport(tester);
      await _acceptRestore(tester);
      for (var i = 0; i < 10 && f.progress.restoreCalls == 0; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(f.progress.restoreCalls, 1);
      f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
      f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('settings_restore_success'.tr), findsOneWidget);
      expect(f.driver.calls, isEmpty);
      f.record(
        'real restore succeeded after background; stale scope stayed silent',
      );
    },
  );

  testWidgets(
    'picked-file read failure uses existing warning, never confirmation',
    (tester) async {
      final f = await _mount(tester);
      picker.result = () async => _PickedFile(
        Uint8List(1),
        readError: StateError('injected file read failure'),
      );
      await _tapImport(tester);
      await tester.pumpAndSettle();
      expect(find.text('settings_import_failed'.tr), findsOneWidget);
      expect(f.service.events, [BalnaduHapticEvent.warning]);
      expect(f.driver.calls, [HapticSignal.light]);
      expect(f.progress.restoreCalls, 0);
      f.record('accepted file read failed; existing failure warning only');
    },
  );

  for (final invalid in ['oversize', 'empty', 'json', 'schema']) {
    testWidgets('existing $invalid backup validation warns exactly once', (
      tester,
    ) async {
      final f = await _mount(tester);
      picker.result = () async => switch (invalid) {
        'oversize' => _PickedFile(
          Uint8List(1),
          reportedLength: 5 * 1024 * 1024 + 1,
        ),
        'empty' => _PickedFile(Uint8List(0)),
        'json' => _PickedFile(Uint8List.fromList(utf8.encode('{bad json'))),
        _ => _PickedFile(Uint8List.fromList(utf8.encode('{"app":"other"}'))),
      };
      await _tapImport(tester);
      await tester.pumpAndSettle();
      expect(find.text('settings_backup_invalid'.tr), findsOneWidget);
      expect(f.progress.restoreCalls, 0);
      expect(f.service.events, [BalnaduHapticEvent.warning]);
      expect(f.driver.calls, [HapticSignal.light]);
      f.record('existing $invalid backup validation warning');
    });
  }

  for (final cancellation in ['picker', 'restore dialog']) {
    testWidgets('$cancellation cancellation remains silent', (tester) async {
      final f = await _mount(tester);
      picker.result = () async =>
          cancellation == 'picker' ? null : _PickedFile(_backupBytes());
      await _tapImport(tester);
      await tester.pumpAndSettle();
      if (cancellation != 'picker') {
        await tester.tap(find.widgetWithText(TextButton, 'cancel'.tr));
        await tester.pumpAndSettle();
      }
      expect(f.progress.restoreCalls, 0);
      expect(f.service.events, isEmpty);
      expect(f.driver.calls, isEmpty);
    });
  }

  testWidgets('picker lifecycle followed by explicit file acceptance can warn', (
    tester,
  ) async {
    final f = await _mount(tester);
    picker.result = () async {
      f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
      f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      return _PickedFile(Uint8List(0));
    };
    await _tapImport(tester);
    await tester.pumpAndSettle();
    expect(f.service.events, [BalnaduHapticEvent.warning]);
    expect(f.driver.calls, [HapticSignal.light]);
    f.record(
      'native picker lifecycle, then explicit accepted file, existing warning',
    );
  });

  for (final mode in ['disposed', 'noncurrent', 'background']) {
    testWidgets('deferred file warning is suppressed after $mode', (
      tester,
    ) async {
      final f = await _mount(tester);
      final gate = Completer<Uint8List>();
      picker.result = () async => _PickedFile(Uint8List(1), readGate: gate);
      await _tapImport(tester);
      await tester.pump();
      if (mode == 'disposed') {
        await tester.pumpWidget(const SizedBox.shrink());
      } else if (mode == 'noncurrent') {
        unawaited(Get.to<void>(() => const Scaffold(body: Text('covered')))!);
        await tester.pump();
      } else {
        f.service.didChangeAppLifecycleState(AppLifecycleState.paused);
        f.service.didChangeAppLifecycleState(AppLifecycleState.resumed);
      }
      gate.complete(Uint8List(0));
      await tester.pumpAndSettle();
      expect(f.driver.calls, isEmpty);
      f.record('deferred accepted-file validation suppressed after $mode');
    });
  }

  for (final platform in ['off', 'web', 'desktop']) {
    testWidgets(
      'actual invalid-backup owner stays physically silent for $platform',
      (tester) async {
        final f = await _mount(
          tester,
          enabled: platform != 'off',
          isWeb: platform == 'web',
          platform: platform == 'desktop'
              ? TargetPlatform.windows
              : TargetPlatform.android,
        );
        picker.result = () async => _PickedFile(Uint8List(0));
        await _tapImport(tester);
        await tester.pumpAndSettle();
        expect(find.text('settings_backup_invalid'.tr), findsOneWidget);
        expect(f.driver.calls, isEmpty);
        f.record('actual validation owner physical no-op for $platform');
      },
    );
  }
}
