import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart' show XFile;
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import 'package:jain_stories_app/services/local_mutation_lock.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/parent_gate_screen.dart';

import 'auth/fake_auth_backend.dart';

class _RecoveryBackend extends FakeAuthBackend
    implements ParentRecoveryBackend {
  final ownership = Completer<void>();
  String? verifiedUid;

  @override
  Future<void> reauthenticateParent({
    required String uid,
    String? password,
  }) async {
    verifiedUid = uid;
    await ownership.future;
  }
}

class FaultStore implements ParentSecretStore {
  final values = <String, String>{};
  bool failRead = false, failWrite = false;
  Completer<void>? writingPin;
  @override
  Future<String?> read(String key) async {
    if (failRead) throw StateError('synthetic read failure');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (failWrite) throw StateError('synthetic write failure');
    if (key == 'parent_pin_v2' && writingPin != null) {
      final pending = writingPin!;
      writingPin = null;
      await pending.future;
    }
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async => values.remove(key);
}

final class _PickedFile extends PlatformFile {
  _PickedFile(this.bytes);
  final Uint8List bytes;
  @override
  String get name => 'Balnadu_Backup_fixture.json';
  @override
  Uri get uri => Uri.parse('memory:Balnadu_Backup_fixture.json');
  @override
  XFile get xFile => XFile.fromData(bytes, name: name);
  @override
  int? lengthSync() => bytes.length;
  @override
  Future<int?> length() async => lengthSync();
  @override
  Future<Uint8List> readAsBytes() async {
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

class _FailOnceSettings extends SettingsService {
  bool fail = true;
  @override
  Future<void> restoreBackupData(Map<String, dynamic> data) async {
    await super.restoreBackupData(data);
    if (fail) {
      fail = false;
      throw StateError('synthetic partial apply');
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FaultStore store;
  late ParentService parent;
  late ProfileService profiles;
  late DateTime now;
  Future<void> boot({Map<String, Object> initial = const {}}) async {
    SharedPreferences.setMockInitialValues(initial);
    Get.testMode = true;
    profiles = await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => LanguageService().init());
    await Get.putAsync(() => SettingsService().init());
    await Get.putAsync(() => AppThemeService().init());
    await Get.putAsync(() => ProgressService().init());
    parent = await Get.putAsync(
      () => ParentService(secretStore: store, now: () => now).init(),
    );
  }

  Future<void> configure() async {
    await parent.configurePin(
      pin: '1357',
      question: 'Synthetic question',
      answer: 'synthetic answer',
    );
    await parent.setPinLockEnabled(true);
    parent.endDashboardSession();
  }

  setUp(() {
    store = FaultStore();
    now = DateTime.utc(2026, 10, 28);
  });
  tearDown(Get.reset);

  test('fresh install and successful credentials preserve progress', () async {
    await boot();
    expect(parent.credentialState.value, ParentCredentialState.fresh);
    final before = Get.find<ProgressService>().exportBackupData();
    await configure();
    expect(await parent.verifyPin('1357'), isTrue);
    expect(Get.find<ProgressService>().exportBackupData(), before);
  });

  test(
    'lifecycle expires authority, stale setters and reset cannot mutate',
    () async {
      await boot();
      await configure();
      expect(await parent.verifyPin('1357'), isTrue);
      await parent.setDailyLimitMinutes(15);
      final stale = parent.setDailyLimitMinutes;
      parent.didChangeAppLifecycleState(AppLifecycleState.inactive);
      await stale(60);
      await parent.setWeeklyScreenTimeHours(5);
      await parent.setQuietHoursEnabled(true);
      await parent.setLanguageLocked(true);
      await parent.setPinLockEnabled(false);
      expect(parent.dailyLimitMinutes.value, 15);
      expect(parent.weeklyScreenTimeHours.value, 0);
      expect(parent.quietHoursEnabled.value, isFalse);
      expect(parent.languageLocked.value, isFalse);
      expect(parent.pinLockEnabled.value, isTrue);
      await expectLater(
        Get.find<ProgressService>().resetProgress(),
        throwsStateError,
      );
      parent.beginDashboardSession();
      expect(parent.dashboardSessionAuthenticated.value, isFalse);
      expect(await parent.verifyPin('1357'), isTrue);
      await parent.setDailyLimitMinutes(30);
      expect(parent.dailyLimitMinutes.value, 30);
    },
  );

  test(
    'PIN delays persist across service restart and reset after success',
    () async {
      await boot();
      await configure();
      expect(await parent.verifyPin('0000'), isFalse);
      expect(parent.pinIsLocked, isFalse);
      expect(await parent.verifyPin('0000'), isFalse);
      expect(await parent.verifyPin('0000'), isFalse);
      expect(parent.pinLockoutRemaining, const Duration(seconds: 30));
      expect(await parent.verifyPin('1357'), isFalse);
      await Get.delete<ParentService>(force: true);
      parent = await Get.putAsync(
        () => ParentService(secretStore: store, now: () => now).init(),
      );
      expect(parent.pinIsLocked, isTrue);
      expect(await parent.verifyPin('1357'), isFalse);
      now = now.add(const Duration(seconds: 31));
      expect(await parent.verifyPin('0000'), isFalse);
      expect(parent.pinLockoutRemaining, const Duration(seconds: 60));
      now = now.add(const Duration(seconds: 61));
      expect(await parent.verifyPin('1357'), isTrue);
      expect(await parent.verifyPin('0000'), isFalse);
      expect(parent.pinIsLocked, isFalse);
    },
  );

  test(
    'backwards clock after restart creates bounded delay; forward clock expires it',
    () async {
      await boot();
      await configure();
      await parent.verifyPin('0000');
      now = now.subtract(const Duration(days: 1));
      await Get.delete<ParentService>(force: true);
      parent = await Get.putAsync(
        () => ParentService(secretStore: store, now: () => now).init(),
      );
      expect(parent.pinLockoutRemaining, const Duration(minutes: 5));
      expect(await parent.verifyPin('1357'), isFalse);
      now = now.add(const Duration(minutes: 6));
      expect(await parent.verifyPin('1357'), isTrue);
    },
  );

  test('concurrent PIN requests cannot evade attempt accounting', () async {
    await boot();
    await configure();
    final results = await Future.wait(
      List.generate(20, (_) => parent.verifyPin('0000')),
    );
    expect(results.every((v) => !v), isTrue);
    expect(jsonDecode(store.values['parent_pin_attempts_v1']!)['failures'], 1);
  });

  test(
    'secure read failure cannot offer setup or overwrite existing credentials',
    () async {
      store.values['parent_pin_v2'] = '1357';
      store.failRead = true;
      await boot(initial: {'parent_pin_lock_enabled': true});
      expect(parent.credentialsAvailable, isFalse);
      await expectLater(
        parent.configurePin(pin: '2468', question: 'test', answer: 'test'),
        throwsStateError,
      );
      expect(store.values['parent_pin_v2'], '1357');
      expect(await parent.verifyPin('1357'), isFalse);
      store.failRead = false;
      await parent.retryCredentials();
      expect(await parent.verifyPin('1357'), isTrue);
    },
  );

  test(
    'missing known credential remains unavailable; repeated initialization is safe',
    () async {
      await boot(initial: {'parent_pin_lock_enabled': true});
      expect(parent.credentialsAvailable, isFalse);
      await parent.init();
      expect(parent.credentialsAvailable, isFalse);
    },
  );

  test(
    'legacy migration retains source on failure and retries without reset',
    () async {
      store.failWrite = true;
      await boot(
        initial: {'parent_pin': '1357', 'parent_pin_lock_enabled': true},
      );
      expect(parent.credentialsAvailable, isFalse);
      expect(
        (await SharedPreferences.getInstance()).getString('parent_pin'),
        '1357',
      );
      store.failWrite = false;
      await parent.retryCredentials();
      expect(await parent.verifyPin('1357'), isTrue);
      expect(
        (await SharedPreferences.getInstance()).getString('parent_pin'),
        isNull,
      );
    },
  );

  test(
    'failed attempt persistence denies authentication and can retry',
    () async {
      await boot();
      await configure();
      store.failWrite = true;
      expect(await parent.verifyPin('1357'), isFalse);
      expect(parent.credentialsAvailable, isFalse);
      store.failWrite = false;
      await parent.retryCredentials();
      expect(await parent.verifyPin('1357'), isTrue);
    },
  );

  test('failed credential write never publishes a new usable PIN', () async {
    await boot();
    store.failWrite = true;
    await expectLater(parent.setPin('1357'), throwsStateError);
    expect(parent.isPinSet, isFalse);
    expect(parent.credentialsAvailable, isFalse);
  });

  test(
    'a credential write interrupted by scope change restores the previous PIN',
    () async {
      await boot();
      await configure();
      expect(await parent.verifyPin('1357'), isTrue);
      final completion = store.writingPin = Completer<void>();
      final replacement = parent.configurePin(
        pin: '2468',
        question: 'Replacement question',
        answer: 'replacement answer',
      );
      final rejected = expectLater(replacement, throwsStateError);
      await Future<void>.delayed(Duration.zero);
      parent.invalidateTarget();
      completion.complete();
      await rejected;
      expect(parent.canManage, isFalse);
      await parent.retryCredentials();
      expect(await parent.verifyPin('1357'), isTrue);
      expect(parent.verifyRecoveryAnswer('synthetic answer'), isTrue);
    },
  );

  test('recovery proof does not authorize normal parent actions', () async {
    await boot();
    await configure();
    final verification = await parent.verifyRecoveryAnswerWithLimit(
      'synthetic answer',
    );
    expect(verification.permit, isNotNull);
    expect(parent.canManage, isFalse);
    await parent.setDailyLimitMinutes(15);
    expect(parent.dailyLimitMinutes.value, 0);
    parent.didChangeAppLifecycleState(AppLifecycleState.inactive);
    expect(parent.isPinRecoveryCurrent(verification.permit!), isFalse);
  });

  test(
    'signed-in recovery uses the provider and rejects a stale account result',
    () async {
      await boot();
      await configure();
      final backend = _RecoveryBackend();
      final auth = Get.put(AuthService(backend: backend));
      auth.resolved.value = true;
      auth.account.value = const ParentAccount(
        uid: 'family-a',
        email: 'family-a@example.test',
        providerIds: ['password'],
      );
      parent.bindAccountSession(auth);
      expect(
        (await parent.verifyRecoveryAnswerWithLimit('synthetic answer')).permit,
        isNull,
      );
      final pending = parent.verifyAccountRecovery(
        password: 'fixture-password',
        deviceAnswer: 'synthetic answer',
      );
      await Future<void>.delayed(Duration.zero);
      expect(backend.verifiedUid, 'family-a');
      auth.account.value = const ParentAccount(
        uid: 'family-b',
        email: 'family-b@example.test',
        providerIds: ['password'],
      );
      backend.ownership.complete();
      expect(await pending, isNull);
      expect(parent.canManage, isFalse);
      final permit = await parent.verifyAccountRecovery(
        password: 'fixture-password',
        deviceAnswer: 'synthetic answer',
      );
      expect(permit, isNotNull);
      expect(backend.verifiedUid, 'family-b');
      expect(parent.canManage, isFalse);
    },
  );

  test(
    'account-bound PIN recovery cannot fall back to a guest or a different account',
    () async {
      await boot();
      final backend = _RecoveryBackend();
      final auth = Get.put(AuthService(backend: backend));
      auth.resolved.value = true;
      const original = ParentAccount(
        uid: 'owner',
        email: 'owner@example.test',
        providerIds: ['password'],
      );
      auth.account.value = original;
      parent.bindAccountSession(auth);
      await configure();
      expect(parent.canRecoverPin, isTrue);
      auth.account.value = null;
      auth.guest.value = true;
      expect(parent.canRecoverPin, isFalse);
      expect(
        (await parent.verifyRecoveryAnswerWithLimit('synthetic answer')).permit,
        isNull,
      );
      auth.account.value = const ParentAccount(
        uid: 'other',
        email: 'other@example.test',
        providerIds: ['password'],
      );
      expect(
        await parent.verifyAccountRecovery(password: 'fixture-password'),
        isNull,
      );
      expect(backend.verifiedUid, isNull);
      auth.account.value = original;
      backend.ownership.complete();
      expect(
        await parent.verifyAccountRecovery(password: 'fixture-password'),
        isNotNull,
      );
      expect(backend.verifiedUid, 'owner');
    },
  );

  test('recovery cooldown survives closing and reopening the app', () async {
    await boot();
    await configure();
    for (var attempt = 0; attempt < 3; attempt++) {
      await parent.verifyRecoveryAnswerWithLimit('incorrect');
    }
    expect(parent.recoveryIsLocked, isTrue);
    await Get.delete<ParentService>(force: true);
    parent = await Get.putAsync(
      () => ParentService(secretStore: store, now: () => now).init(),
    );
    expect(parent.recoveryIsLocked, isTrue);
  });

  test(
    'recovery remains usable during PIN cooldown and replaces PIN without progress reset',
    () async {
      await boot();
      await configure();
      final before = Get.find<ProgressService>().exportBackupData();
      for (var i = 0; i < 3; i++) {
        await parent.verifyPin('0000');
      }
      expect(parent.pinIsLocked, isTrue);
      final recovery = await parent.verifyRecoveryAnswerWithLimit(
        'synthetic answer',
      );
      expect(recovery.outcome, RecoveryVerification.verified);
      await parent.configurePin(
        pin: '2468',
        question: 'Synthetic question',
        answer: 'synthetic answer',
        recovery: recovery.permit!,
      );
      parent.endDashboardSession();
      expect(await parent.verifyPin('2468'), isTrue);
      expect(Get.find<ProgressService>().exportBackupData(), before);
    },
  );

  test(
    'restore rejects missing authority, wrong PIN and expired session without data changes',
    () async {
      await boot();
      await configure();
      final progress = Get.find<ProgressService>();
      final before = progress.exportBackupData();
      final doc = BackupService().createBackup();
      doc['data']['progress']['childName'] = 'Synthetic restored child';
      final backup = BackupService.decodeAndValidate(jsonEncode(doc));
      await expectLater(BackupService().restore(backup), throwsStateError);
      expect(await parent.verifyPin('0000'), isFalse);
      await expectLater(BackupService().restore(backup), throwsStateError);
      expect(progress.exportBackupData(), before);
      expect(await parent.verifyPin('1357'), isTrue);
      final authorization = parent.captureTarget();
      parent.endDashboardSession();
      await expectLater(
        BackupService().restore(backup, targetIsCurrent: authorization),
        throwsStateError,
      );
      expect(progress.exportBackupData(), before);
      expect(await parent.verifyPin('1357'), isTrue);
      await BackupService().restore(backup);
      expect(progress.childName.value, 'Synthetic restored child');
      expect(store.values['parent_pin_v2'], '1357');
    },
  );

  test(
    'profile switch away and back invalidates pending picker target',
    () async {
      await boot();
      final original = profiles.activeProfileId.value;
      final backup = BackupService.decodeAndValidate(
        jsonEncode(BackupService().createBackup()),
      );
      final target = parent.captureTarget(includeSession: false);
      await profiles.createProfile(name: 'Synthetic sibling', avatarId: 'cat');
      await profiles.switchProfile(original);
      expect(target(), isFalse);
      await expectLater(
        BackupService().restore(backup, targetIsCurrent: target),
        throwsStateError,
      );
    },
  );

  test(
    'workspace switch invalidates pending target and expires dashboard',
    () async {
      await boot();
      await configure();
      expect(await parent.verifyPin('1357'), isTrue);
      final target = parent.captureTarget(includeSession: false);
      final local = PreferencesAccountStore(
        await SharedPreferences.getInstance(),
      );
      await local.switchSpace('synthetic-uid');
      expect(target(), isFalse);
      expect(parent.dashboardSessionAuthenticated.value, isFalse);
    },
  );

  test(
    'profile transition waits for destructive local mutation to finish',
    () async {
      await boot();
      final original = profiles.activeProfileId.value;
      final other = await profiles.createProfile(
        name: 'Synthetic sibling',
        avatarId: 'cat',
      );
      await profiles.switchProfile(original);
      final entered = Completer<void>(), release = Completer<void>();
      final mutation = LocalMutationLock.run(() async {
        entered.complete();
        await release.future;
      });
      await entered.future;
      final switching = profiles.switchProfile(other!.id);
      await Future<void>.delayed(Duration.zero);
      expect(profiles.activeProfileId.value, original);
      release.complete();
      await mutation;
      await switching;
      expect(profiles.activeProfileId.value, other.id);
    },
  );

  testWidgets(
    'parent PIN accepts keyboard digits and backspace at large text',
    (tester) async {
      await boot();
      await configure();
      var unlocked = false;
      tester.view.physicalSize = const Size(320, 620);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: PinUnlockScreen(onUnlocked: () => unlocked = true),
        ),
      );
      await tester.pumpAndSettle();
      for (final key in [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit4,
        LogicalKeyboardKey.backspace,
        LogicalKeyboardKey.numpad3,
        LogicalKeyboardKey.digit5,
        LogicalKeyboardKey.digit7,
      ]) {
        await tester.sendKeyEvent(key);
        await tester.pump();
      }
      expect(unlocked, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mounted dashboard immediately relocks and fresh PIN restores controls',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await boot();
      await configure();
      expect(await parent.verifyPin('1357'), isTrue);
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          home: const FamilyDashboardScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PinUnlockScreen), findsNothing);
      parent.didChangeAppLifecycleState(AppLifecycleState.paused);
      await tester.pump();
      expect(find.byType(PinUnlockScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('family_pin_lock_switch')),
        findsNothing,
      );
      for (final digit in '1357'.split('')) {
        await tester.tap(find.byKey(ValueKey('pin_key_$digit')));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.byType(PinUnlockScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('unavailable gate displays retry and never first-time setup', (
    tester,
  ) async {
    store.failRead = true;
    await boot(initial: {'parent_pin_lock_enabled': true});
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        home: const ParentGateScreen(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ParentStorageErrorScreen), findsOneWidget);
    expect(find.byType(PinSetupScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  test(
    'dashboard with optional lock off cannot fabricate destructive authorization',
    () async {
      await boot();
      await configure();
      expect(await parent.verifyPin('1357'), isTrue);
      await parent.setPinLockEnabled(false);
      parent.endDashboardSession();
      parent.beginDashboardSession();
      expect(parent.canManage, isTrue);
      await expectLater(
        Get.find<ProgressService>().resetProgress(),
        throwsStateError,
      );
    },
  );

  for (final scenario in [
    'cancel PIN',
    'wrong PIN',
    'cancel confirmation',
    'restore',
    'expire confirmation',
    'profile during picker',
    'workspace during picker',
  ]) {
    testWidgets('Settings import authorization: $scenario', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await boot();
      await configure();
      final progress = Get.find<ProgressService>();
      final before = progress.exportBackupData();
      final document = BackupService().createBackup();
      document['data']['progress']['childName'] = 'Synthetic restored child';
      final bytes = Uint8List.fromList(utf8.encode(jsonEncode(document)));
      final originalPicker = FilePickerPlatform.instance;
      final picker = _Picker();
      FilePickerPlatform.instance = picker;
      addTearDown(() => FilePickerPlatform.instance = originalPicker);
      final picked = Completer<PlatformFile?>();
      picker.result = () => picked.future;
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          home: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byKey(const ValueKey('settings_import_data'));
      await tester.scrollUntilVisible(
        button,
        300,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 60,
      );
      await Scrollable.ensureVisible(tester.element(button));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      if (scenario == 'profile during picker') {
        await profiles.createProfile(
          name: 'Synthetic sibling',
          avatarId: 'cat',
        );
      }
      if (scenario == 'workspace during picker') {
        await PreferencesAccountStore(
          await SharedPreferences.getInstance(),
        ).switchSpace('synthetic-uid');
      }
      picked.complete(_PickedFile(bytes));
      await tester.pumpAndSettle();
      if (scenario.endsWith('during picker')) {
        expect(find.byType(PinUnlockScreen), findsNothing);
        expect(find.text('settings_restore_title'.tr), findsNothing);
        expect(progress.childName.value, isNot('Synthetic restored child'));
      } else {
        expect(find.byType(PinUnlockScreen), findsOneWidget);
        if (scenario == 'cancel PIN' || scenario == 'wrong PIN') {
          if (scenario == 'wrong PIN') {
            for (var i = 0; i < 4; i++) {
              await tester.tap(find.byKey(const ValueKey('pin_key_0')));
              await tester.pump();
            }
            await tester.pump(const Duration(milliseconds: 200));
            await tester.pumpAndSettle();
            expect(find.byType(PinUnlockScreen), findsOneWidget);
          }
          Get.back();
          await tester.pumpAndSettle();
        } else {
          for (final digit in '1357'.split('')) {
            await tester.tap(find.byKey(ValueKey('pin_key_$digit')));
            await tester.pump();
          }
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pumpAndSettle();
          expect(find.text('settings_restore_title'.tr), findsOneWidget);
          if (scenario == 'cancel confirmation') {
            await tester.tap(find.widgetWithText(TextButton, 'cancel'.tr));
          } else {
            if (scenario == 'expire confirmation') parent.endDashboardSession();
            await tester.tap(
              find.widgetWithText(ElevatedButton, 'settings_restore_button'.tr),
            );
          }
          await tester.pump();
          await tester.pumpAndSettle();
        }
        if (scenario == 'restore') {
          expect(progress.childName.value, 'Synthetic restored child');
          expect(find.text('settings_restore_success'.tr), findsOneWidget);
        } else {
          expect(progress.exportBackupData(), before);
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
  test(
    'rollback restores prior progress after partial apply failure',
    () async {
      await boot();
      final progress = Get.find<ProgressService>();
      final before = progress.exportBackupData();
      final document = BackupService().createBackup();
      document['data']['progress']['childName'] = 'Synthetic replacement';
      await Get.delete<SettingsService>(force: true);
      await Get.putAsync<SettingsService>(() => _FailOnceSettings().init());
      await expectLater(
        BackupService().restore(
          BackupService.decodeAndValidate(jsonEncode(document)),
        ),
        throwsStateError,
      );
      expect(progress.exportBackupData(), before);
    },
  );

  test('queued restore rechecks session when lock becomes available', () async {
    await boot();
    await configure();
    expect(await parent.verifyPin('1357'), isTrue);
    final before = Get.find<ProgressService>().exportBackupData();
    final backup = BackupService.decodeAndValidate(
      jsonEncode(BackupService().createBackup()),
    );
    final entered = Completer<void>(), release = Completer<void>();
    final hold = LocalMutationLock.run(() async {
      entered.complete();
      await release.future;
    });
    await entered.future;
    final restore = BackupService().restore(backup);
    final rejected = expectLater(restore, throwsStateError);
    parent.endDashboardSession();
    release.complete();
    await hold;
    await rejected;
    expect(Get.find<ProgressService>().exportBackupData(), before);
  });

  test(
    'account observer revokes grants on UID change, including switch back',
    () async {
      await boot();
      await configure();
      final auth = Get.put(AuthService(backend: FirebaseAuthBackend()));
      parent.bindAccountSession(auth);
      auth.account.value = const ParentAccount(uid: 'synthetic-a');
      expect(await parent.verifyPin('1357'), isTrue);
      final target = parent.captureTarget(includeSession: false);
      auth.account.value = const ParentAccount(uid: 'synthetic-b');
      auth.account.value = const ParentAccount(uid: 'synthetic-a');
      expect(target(), isFalse);
      expect(parent.dashboardSessionAuthenticated.value, isFalse);
    },
  );

  testWidgets(
    'PIN cooldown survives route reopening and exposes disabled countdown',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await boot();
      await configure();
      if (Platform.environment['BALNADU_SECURITY_CAPTURE'] == '1') {
        await tester.runAsync(loadFonts);
      }
      var unlocked = false;
      final boundaryKey = GlobalKey();
      Widget app() => GetMaterialApp(
        translations: AppTranslations(),
        locale: LanguageService.english,
        theme: Platform.environment['BALNADU_SECURITY_CAPTURE'] == '1'
            ? Get.find<AppThemeService>().themeData
            : null,
        home: RepaintBoundary(
          key: boundaryKey,
          child: PinUnlockScreen(onUnlocked: () => unlocked = true),
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      for (var attempt = 0; attempt < 3; attempt++) {
        for (var i = 0; i < 4; i++) {
          await tester.tap(find.byKey(const ValueKey('pin_key_0')));
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
      }
      expect(find.text('Try again in 30 seconds.'), findsOneWidget);
      expect(
        find
            .byType(IgnorePointer)
            .evaluate()
            .any((e) => (e.widget as IgnorePointer).ignoring),
        isTrue,
      );
      if (Platform.environment['BALNADU_SECURITY_CAPTURE'] == '1') {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final dir = Directory('.codex-review/parent_security/screenshots');
          await dir.create(recursive: true);
          await File(
            '${dir.path}/pin_cooldown.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.text('Try again in 30 seconds.'), findsOneWidget);
      expect(await parent.verifyPin('1357'), isFalse);
      now = now.add(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Try again in 30 seconds.'), findsNothing);
      for (final digit in '1357'.split('')) {
        await tester.tap(find.byKey(ValueKey('pin_key_$digit')));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(unlocked, isTrue);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'fresh secure-store retry resumes dashboard instead of a blank gate',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      store.failRead = true;
      await boot();
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: LanguageService.english,
          home: const ParentGateScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ParentStorageErrorScreen), findsOneWidget);
      store.failRead = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.byType(FamilyDashboardScreen), findsOneWidget);
      expect(find.byType(ParentStorageErrorScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
