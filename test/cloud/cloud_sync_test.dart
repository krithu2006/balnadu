import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/models/cloud_account_snapshot.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/backup_service.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import 'package:jain_stories_app/services/cloud_progress_repository.dart';
import 'package:jain_stories_app/services/cloud_sync_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/services/tracked_preferences.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'package:jain_stories_app/widgets/auth/cloud_sync_conflict.dart';
import '../auth/fake_auth_backend.dart';

/// Offline CAS fake: a failed or canceled request cannot change server state.
class FakeCloudProgressRepository implements CloudProgressRepository {
  final accounts = <String, CloudAccountRecord>{};
  final reads = <String>[];
  final writes = <String>[];
  final deleted = <String>[];
  bool fail = false;
  bool failSave = false;
  Object? fetchFailure;
  Completer<void>? pendingFetch;
  Completer<void>? pendingSave;

  @override
  Future<CloudAccountRecord?> fetch(String uid, SessionGuard guard) async {
    if (!guard()) throw CloudSessionEnded();
    reads.add(uid);
    if (pendingFetch != null) await pendingFetch!.future;
    if (!guard()) throw CloudSessionEnded();
    if (fetchFailure != null) throw fetchFailure!;
    if (fail) throw StateError('offline');
    return accounts[uid];
  }

  @override
  Future<int> save(
    String uid,
    CloudAccountSnapshot snapshot,
    int expectedRevision,
    SessionGuard guard,
  ) async {
    if (!guard()) throw CloudSessionEnded();
    if (pendingSave != null) await pendingSave!.future;
    if (!guard()) throw CloudSessionEnded();
    final old = accounts[uid];
    if (fail || failSave) throw StateError('offline');
    if ((old?.revision ?? 0) != expectedRevision) throw CloudRevisionConflict();
    final ids = snapshot.profiles.map((p) => p.id).toSet();
    for (final profile in old?.snapshot.profiles ?? []) {
      if (!ids.contains(profile.id)) deleted.add('$uid/${profile.id}');
    }
    final revision = expectedRevision + 1;
    accounts[uid] = CloudAccountRecord(
      revision,
      CloudAccountSnapshot.validate(jsonDecode(jsonEncode(snapshot.toJson()))),
    );
    writes.add(uid);
    return revision;
  }
}

class SlowAssociationStore extends PreferencesAccountStore {
  SlowAssociationStore(super.prefs);
  Completer<void>? pendingAssociation;
  Future<void> Function()? beforeRestore;
  bool failRestore = false;
  @override
  Future<void> restore(
    CloudAccountSnapshot snapshot,
    String uid,
    SessionGuard guard,
  ) async {
    if (failRestore) throw StateError('local restore unavailable');
    await beforeRestore?.call();
    await super.restore(snapshot, uid, guard);
  }

  @override
  Future<void> associate(
    String uid,
    int revision, {
    required bool dirty,
  }) async {
    if (pendingAssociation != null) await pendingAssociation!.future;
    await super.associate(uid, revision, dirty: dirty);
  }
}

class Harness {
  Harness(
    this.prefs,
    this.local,
    this.backend,
    this.auth,
    this.repo,
    this.sync,
  );
  final SharedPreferences prefs;
  final PreferencesAccountStore local;
  final FakeAuthBackend backend;
  final AuthService auth;
  final FakeCloudProgressRepository repo;
  final CloudSyncService sync;
  ProgressService get progress => Get.find<ProgressService>();
  ProfileService get profiles => Get.find<ProfileService>();

  Future<void> login([String uid = 'A']) async {
    backend.changes.add(ParentAccount(uid: uid, name: 'Parent'));
    await settled();
  }

  Future<void> settled() async {
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
      if (sync.status.value != CloudSyncStatus.syncing) return;
    }
    fail('Sync did not settle');
  }

  Future<void> flush() async {
    // Persistence hooks complete asynchronously, independently of the cloud.
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> push() async {
    await flush();
    await sync.syncNow();
    await settled();
  }
}

Future<Harness> setup({
  Duration debounce = const Duration(hours: 1),
  bool slowAssociation = false,
  Future<void> Function()? beforeSpaceSwitch,
}) async {
  Get.reset();
  Get.testMode = true;
  SharedPreferences.setMockInitialValues({});
  await Get.putAsync(() => ProfileService().init());
  await Get.putAsync(() => LanguageService().init());
  await Get.putAsync(() => SettingsService().init());
  await Get.putAsync(() => ProgressService().init());
  await Get.putAsync(() => AppThemeService().init());
  final prefs = await SharedPreferences.getInstance();
  final local = slowAssociation
      ? SlowAssociationStore(prefs)
      : PreferencesAccountStore(prefs);
  final backend = FakeAuthBackend();
  final auth = Get.put(await AuthService(backend: backend).init());
  backend.resolve();
  final repo = FakeCloudProgressRepository();
  final sync = Get.put(
    CloudSyncService(
      auth: auth,
      repository: repo,
      local: local,
      debounce: debounce,
      retryDelay: const Duration(hours: 1),
      beforeSpaceSwitch: beforeSpaceSwitch,
    ).init(),
  );
  final harness = Harness(prefs, local, backend, auth, repo, sync);
  await harness.settled();
  return harness;
}

CloudAccountSnapshot named(String name) {
  final json = PreferencesAccountStore.emptySnapshot().toJson();
  (json['children'] as List).first['profile']['name'] = name;
  (json['children'] as List).first['backup']['data']['progress']['childName'] =
      name;
  return CloudAccountSnapshot.validate(json);
}

CloudAccountSnapshot twoChildren({String active = 'profile_2'}) {
  final first = named('First child').children.single;
  final second = named('Second child').children.single;
  (second['profile'] as Map<String, dynamic>)['id'] = 'profile_2';
  return CloudAccountSnapshot.validate({
    'schemaVersion': 1,
    'activeProfileId': active,
    'children': [first, second],
  });
}

Map progressOf(CloudAccountSnapshot snapshot) =>
    snapshot.children.first['backup']['data']['progress'] as Map;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() async => Get.reset());

  test(
    'reconnect removes a tombstoned child without uploading its stale progress',
    () async {
      final h = await setup();
      h.repo.accounts['A'] = CloudAccountRecord(
        1,
        twoChildren(active: 'profile_1'),
      );
      await h.login();
      final removedKey = ProfileService.scopedKeyFor(
        'profile_2',
        'notifications_notified_story_ids',
      );
      await h.prefs.setStringList(removedKey, ['bahubali']);
      h.progress.saveReaderPosition('bahubali', 4);
      await h.flush();
      expect(h.local.dirty, isTrue);
      h.repo.accounts['A'] = CloudAccountRecord(
        2,
        named('First child'),
        removedChildIds: {'profile_2'},
      );
      // The first attempt sees a revision conflict; the next reads server state.
      await h.push();
      await h.push();
      expect(h.profiles.profiles.map((child) => child.id), ['profile_1']);
      expect(h.prefs.containsKey(removedKey), isFalse);
      expect(h.progress.readerPositions['bahubali'], 4);
      expect(h.sync.conflict.value, isNotNull);
      expect(h.repo.accounts['A']!.revision, 2);
    },
  );

  test(
    'same-account active child restore hides the app during hydration',
    () async {
      final h = await setup(slowAssociation: true);
      h.repo.accounts['A'] = CloudAccountRecord(
        1,
        twoChildren(active: 'profile_1'),
      );
      await h.login();
      expect(h.progress.childName.value, 'First child');

      final reachedRestore = Completer<void>();
      final restore = Completer<void>();
      final store = h.local as SlowAssociationStore;
      store.beforeRestore = () {
        reachedRestore.complete();
        return restore.future;
      };
      h.repo.accounts['A'] = CloudAccountRecord(2, twoChildren());
      h.sync.reviewConflict();
      await reachedRestore.future;
      final wasHidden = !h.sync.contextReady.value;
      expect(h.progress.childName.value, 'First child');
      restore.complete();
      await h.settled();
      expect(wasHidden, isTrue);
      expect(h.sync.contextReady.value, isTrue);
      expect(h.profiles.activeProfileId.value, 'profile_2');
      expect(h.progress.childName.value, 'Second child');
    },
  );

  test(
    'an outgoing child save during cloud-driven switch opens a conflict',
    () async {
      late Harness h;
      var saveOnUnmount = false;
      h = await setup(
        beforeSpaceSwitch: () async {
          if (saveOnUnmount) {
            h.progress.saveReaderPosition('bahubali', 4);
            await h.flush();
          }
        },
      );
      h.repo.accounts['A'] = CloudAccountRecord(
        1,
        twoChildren(active: 'profile_1'),
      );
      await h.login();
      h.repo.accounts['A'] = CloudAccountRecord(2, twoChildren());
      saveOnUnmount = true;

      h.sync.reviewConflict();
      await h.settled();
      expect(h.sync.contextReady.value, isTrue);
      expect(h.sync.conflict.value?.account?.revision, 2);
      expect(h.profiles.activeProfileId.value, 'profile_1');
      expect(h.progress.readerPositions['bahubali'], 4);
    },
  );

  test(
    'new account write failure remains pending without uploading guest data',
    () async {
      final h = await setup();
      await h.prefs.setString(
        h.profiles.scopedKey('progress_child_name'),
        'Existing Guest',
      );
      h.progress.reloadFromStorage();
      await h.flush();
      expect(h.local.dirty, isFalse);
      h.repo.failSave = true;
      await h.login();
      expect(h.sync.status.value, CloudSyncStatus.offline);
      expect(h.local.dirty, isTrue);
      h.repo.failSave = false;
      await h.push();
      expect(h.repo.accounts['A']!.snapshot.profiles.first.name, '');
      expect(h.local.dirty, isFalse);
      await h.auth.signOut();
      await h.settled();
      expect(h.progress.childName.value, 'Existing Guest');
    },
  );

  test(
    'failed initial restore keeps local state and retries the restore later',
    () async {
      final h = await setup(slowAssociation: true);
      final store = h.local as SlowAssociationStore;
      store.failRestore = true;
      h.repo.accounts['A'] = CloudAccountRecord(1, named('Cloud'));
      await h.login();
      expect(h.sync.status.value, CloudSyncStatus.offline);
      expect(h.progress.childName.value, isEmpty);
      store.failRestore = false;
      await h.push();
      expect(h.progress.childName.value, 'Cloud');
      expect(h.repo.writes, isEmpty);
    },
  );

  test(
    'local save while upload metadata persists cannot lose the dirty flag',
    () async {
      final h = await setup(slowAssociation: true);
      await h.login();
      h.progress.saveReaderPosition('bahubali', 1);
      await h.flush();
      final store = h.local as SlowAssociationStore;
      store.pendingAssociation = Completer<void>();
      final uploading = h.sync.syncNow();
      await h.flush();
      h.progress.saveReaderPosition('bahubali', 3);
      await h.flush();
      store.pendingAssociation!.complete();
      await uploading;
      expect(h.local.dirty, isTrue);
      await h.push();
      expect(
        progressOf(
          h.repo.accounts['A']!.snapshot,
        )['readerPositions']['bahubali'],
        3,
      );
    },
  );

  testWidgets(
    'conflict choices remain reachable on small screens with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var kept = false;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: CloudSyncConflictDialog(
            foreignOwner: true,
            useAccount: () {},
            keepDevice: () => kept = true,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Keep this device progress'));
      await tester.tap(find.text('Keep this device progress'));
      expect(kept, isTrue);
    },
  );

  test(
    'capture uses every existing backup field and no independent progression model',
    () async {
      final h = await setup();
      h.progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 5,
        total: 5,
      );
      h.progress.saveReaderPosition('bahubali', 2);
      h.progress.saveComicPosition('bahubali', 1);
      await h.flush();
      final snapshot = await h.local.capture();
      final backup = BackupService.decodeAndValidate(
        jsonEncode(BackupService().createBackup()),
      );
      final data = snapshot.children.first['backup']['data'];
      expect(data['progress'], backup.progress);
      expect(data['preferences'], backup.preferences);
      expect(data['theme'], backup.theme);
      expect(data['language'], backup.language);
    },
  );

  test(
    'restore cancellation after writes rolls back before service refresh',
    () async {
      final h = await setup();
      h.progress.setChildName('Device');
      await h.flush();
      var checks = 0;
      await expectLater(
        h.local.restore(named('Cloud'), 'A', () => ++checks < 3),
        throwsStateError,
      );
      expect(h.progress.childName.value, 'Device');
      expect(h.profiles.activeProfile.name, 'Device');
      expect(h.local.owner, isNull);
    },
  );

  test(
    'unsupported cloud read keeps local data and reports attention',
    () async {
      final h = await setup();
      h.progress.setChildName('Device');
      await h.flush();
      h.repo.fetchFailure = const FormatException('Unsupported cloud schema');
      await h.login();
      expect(h.sync.status.value, CloudSyncStatus.needsAttention);
      expect(h.progress.childName.value, isEmpty);
      expect(h.repo.writes, isEmpty);
      expect(h.sync.message.value, isNot(contains('FormatException')));
    },
  );

  test(
    'local save during upload remains dirty and is sent by the next sync',
    () async {
      final h = await setup();
      await h.login();
      h.progress.saveReaderPosition('bahubali', 1);
      await h.flush();
      h.repo.pendingSave = Completer<void>();
      final uploading = h.sync.syncNow();
      await h.flush();
      h.progress.saveReaderPosition('bahubali', 3);
      await h.flush();
      h.repo.pendingSave!.complete();
      await uploading;
      expect(h.local.dirty, isTrue);
      await h.push();
      expect(
        progressOf(
          h.repo.accounts['A']!.snapshot,
        )['readerPositions']['bahubali'],
        3,
      );
      expect(h.local.dirty, isFalse);
    },
  );

  test('persisted dirty state retries after coordinator restart', () async {
    final h = await setup();
    await h.login();
    h.repo.fail = true;
    h.progress.saveReaderPosition('bahubali', 2);
    await h.push();
    h.sync.onClose();
    h.repo.fail = false;
    final restarted = CloudSyncService(
      auth: h.auth,
      repository: h.repo,
      local: PreferencesAccountStore(h.prefs),
      debounce: const Duration(hours: 1),
    ).init();
    for (
      var i = 0;
      i < 100 && restarted.status.value == CloudSyncStatus.syncing;
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(restarted.status.value, CloudSyncStatus.synced);
    expect(
      progressOf(h.repo.accounts['A']!.snapshot)['readerPositions']['bahubali'],
      2,
    );
    expect(h.local.dirty, isFalse);
    restarted.onClose();
  });

  test(
    'stale lower quiz result cannot overwrite newer cloud best score',
    () async {
      final h = await setup();
      await h.login();
      h.progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 5,
        total: 5,
      );
      await h.flush();
      h.repo.accounts['A'] = CloudAccountRecord(2, await h.local.capture());
      h.progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 3,
        total: 5,
      );
      await h.push();
      expect(h.sync.conflict.value, isNotNull);
      expect(
        progressOf(h.repo.accounts['A']!.snapshot)['quizResults'][0]['score'],
        5,
      );
      expect(h.repo.writes.length, 1);
    },
  );

  testWidgets('presenter opens conflict and dismisses safely on signout', (
    tester,
  ) async {
    final h = (await tester.runAsync(setup))!;
    await tester.runAsync(() async {
      await h.login();
      h.progress.setChildName('Device');
      await h.flush();
      h.repo.accounts['A'] = CloudAccountRecord(2, named('Cloud'));
      await h.push();
    });
    await tester.pumpWidget(
      GetMaterialApp(home: const Scaffold(body: CloudSyncConflictPresenter())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Choose which progress to use'), findsOneWidget);
    await tester.runAsync(h.auth.signOut);
    await tester.pumpAndSettle();
    expect(find.text('Choose which progress to use'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('guest changes save locally and never read or write cloud', () async {
    final h = await setup();
    await h.auth.continueAsGuest();
    h.progress.saveReaderPosition('bahubali', 2);
    await h.push();
    expect(h.progress.readerPositions['bahubali'], 2);
    expect(h.repo.reads, isEmpty);
    expect(h.repo.writes, isEmpty);
    expect(h.sync.status.value, CloudSyncStatus.localOnly);
  });

  test(
    'guest children stay local with stable IDs when an account is created',
    () async {
      final h = await setup();
      h.progress.setChildName('Child One');
      await h.profiles.createProfile(name: 'Child Two', avatarId: 'cat');
      final ids = h.profiles.profiles.map((p) => p.id).toList();
      await h.login();
      expect(h.repo.accounts['A']!.snapshot.hasMeaningfulData, isFalse);
      expect(h.local.owner, 'A');
      expect(h.local.dirty, isFalse);
      expect(h.repo.writes, ['A']);
      await h.auth.signOut();
      await h.settled();
      expect(h.profiles.profiles.map((p) => p.id), ids);
    },
  );

  test(
    'existing cloud and fresh device restore and refresh real services',
    () async {
      final h = await setup();
      h.repo.accounts['A'] = CloudAccountRecord(3, named('Cloud Child'));
      await h.login();
      expect(h.progress.childName.value, 'Cloud Child');
      expect(h.profiles.activeProfile.name, 'Cloud Child');
      expect(h.local.baseRevision, 3);
      expect(h.repo.writes, isEmpty);
      expect(h.sync.status.value, CloudSyncStatus.synced);
    },
  );

  test(
    'meaningful local and cloud require a choice without overwrites',
    () async {
      final h = await setup();
      await h.login();
      h.progress.setChildName('Device Child');
      await h.flush();
      h.repo.accounts['A'] = CloudAccountRecord(2, named('Cloud Child'));
      await h.push();
      expect(h.sync.conflict.value, isNotNull);
      expect(h.progress.childName.value, 'Device Child');
      expect(h.repo.writes, ['A']);
    },
  );

  test(
    'use account progress re-fetches latest validated state with checkpoint',
    () async {
      final h = await setup();
      await h.login();
      h.progress.setChildName('Device Child');
      await h.flush();
      h.repo.accounts['A'] = CloudAccountRecord(2, named('Cloud Child'));
      await h.push();
      h.repo.accounts['A'] = CloudAccountRecord(3, named('Newest Cloud'));
      await h.sync.useAccountProgress();
      expect(h.progress.childName.value, 'Newest Cloud');
      expect(h.local.baseRevision, 3);
      expect(
        h.prefs.getString(PreferencesAccountStore.recoveryKey),
        contains('Device Child'),
      );
      expect(h.repo.writes, ['A']);
    },
  );

  test(
    'keep device progress pauses sync and never replaces account snapshot',
    () async {
      final h = await setup();
      await h.login();
      h.progress.setChildName('Device Child');
      await h.flush();
      h.repo.accounts['A'] = CloudAccountRecord(2, named('Cloud Child'));
      await h.push();
      await h.sync.keepDeviceProgress();
      expect(h.repo.accounts['A']!.snapshot.profiles.first.name, 'Cloud Child');
      expect(h.local.baseRevision, 1);
      expect(h.progress.childName.value, 'Device Child');
      h.progress.saveReaderPosition('bahubali', 2);
      await h.push();
      expect(h.repo.writes, ['A']);
    },
  );

  test(
    'A data cannot automatically migrate to B even when B cloud is empty',
    () async {
      final h = await setup();
      await h.login();
      h.progress.setChildName('A Child');
      await h.push();
      await h.auth.signOut();
      await h.login('B');
      expect(h.sync.conflict.value, isNull);
      expect(h.progress.childName.value, isEmpty);
      h.progress.saveReaderPosition('bahubali', 2);
      await h.push();
      expect(h.local.owner, 'B');
      expect(h.repo.accounts['A']!.snapshot.profiles.first.name, 'A Child');
      expect(
        progressOf(
          h.repo.accounts['B']!.snapshot,
        )['readerPositions']['bahubali'],
        2,
      );
    },
  );

  test('choosing B account restores B without altering A cloud', () async {
    final h = await setup();
    await h.login();
    h.progress.setChildName('A Child');
    await h.push();
    h.repo.accounts['B'] = CloudAccountRecord(4, named('B Child'));
    await h.auth.signOut();
    await h.login('B');
    await h.sync.useAccountProgress();
    expect(h.progress.childName.value, 'B Child');
    expect(h.repo.accounts['A']!.snapshot.profiles.first.name, 'A Child');
    expect(h.local.owner, 'B');
  });

  test(
    'choosing an empty B account creates fresh state and retains A checkpoint',
    () async {
      final h = await setup();
      await h.login();
      h.progress.setChildName('A Child');
      await h.push();
      await h.auth.signOut();
      await h.login('B');
      await h.sync.useAccountProgress();
      expect(h.progress.childName.value, isEmpty);
      expect(h.local.owner, 'B');
      expect(h.repo.accounts['B']!.snapshot.hasMeaningfulData, isFalse);
      expect(
        h.prefs.getString(PreferencesAccountStore.cacheKey('A')),
        contains('A Child'),
      );
    },
  );

  test(
    'signout preserves local progress and stops further cloud traffic',
    () async {
      final h = await setup();
      await h.login();
      await h.auth.signOut();
      await h.settled();
      final reads = h.repo.reads.length;
      h.progress.saveReaderPosition('bahubali', 2);
      await h.push();
      expect(h.repo.writes.length, 1);
      expect(h.repo.reads.length, reads);
      expect(h.progress.readerPositions['bahubali'], 2);
    },
  );

  test('signout during upload aborts a stale UID write', () async {
    final h = await setup();
    await h.login();
    h.repo.pendingSave = Completer<void>();
    h.progress.saveReaderPosition('bahubali', 2);
    await h.flush();
    final operation = h.sync.syncNow();
    await h.flush();
    await h.auth.signOut();
    h.repo.pendingSave!.complete();
    await operation;
    await h.settled();
    expect(h.repo.writes.length, 1);
    expect(h.sync.status.value, CloudSyncStatus.localOnly);
    expect(h.local.dirty, isFalse);
    expect(
      h.prefs.getString(PreferencesAccountStore.cacheKey('A')),
      contains('bahubali'),
    );
  });

  test('signout during fetch never restores stale account data', () async {
    final h = await setup();
    h.repo.accounts['A'] = CloudAccountRecord(1, named('Cloud Child'));
    h.repo.pendingFetch = Completer<void>();
    h.backend.changes.add(const ParentAccount(uid: 'A'));
    await h.flush();
    await h.auth.signOut();
    h.repo.pendingFetch!.complete();
    await h.settled();
    expect(h.progress.childName.value, isEmpty);
    expect(h.local.owner, isNull);
  });

  test(
    'failed cloud write retains local story save and dirty flag; retry succeeds',
    () async {
      final h = await setup();
      await h.login();
      h.repo.fail = true;
      h.progress.saveReaderPosition('bahubali', 2);
      await h.push();
      expect(h.sync.status.value, CloudSyncStatus.offline);
      expect(h.local.dirty, isTrue);
      expect(h.progress.readerPositions['bahubali'], 2);
      expect(h.sync.message.value, isNot(contains('StateError')));
      h.repo.fail = false;
      await h.push();
      expect(
        progressOf(
          h.repo.accounts['A']!.snapshot,
        )['readerPositions']['bahubali'],
        2,
      );
      expect(h.local.dirty, isFalse);
    },
  );

  test(
    'stale offline retry cannot reduce best quiz score or remove completion',
    () async {
      final h = await setup();
      await h.login();
      h.progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 3,
        total: 5,
      );
      await h.flush();
      final best = await h.local.capture();
      h.repo.accounts['A'] = CloudAccountRecord(2, best);
      await h.progress.resetProgress();
      await h.push();
      await h.settled();
      expect(h.sync.conflict.value, isNotNull);
      expect(
        progressOf(h.repo.accounts['A']!.snapshot)['quizResults'],
        hasLength(1),
      );
      expect(
        progressOf(h.repo.accounts['A']!.snapshot)['quizResults'][0]['score'],
        3,
      );
      expect(h.repo.writes.length, 1);
    },
  );

  test('accepted deletion clears only the deleted local workspace', () async {
    final h = await setup();
    await h.login('B');
    await h.profiles.updateActiveProfile(name: 'Other family');
    await h.login('A');
    await h.profiles.updateActiveProfile(name: 'Deleted family');
    await h.local.recordAcceptedDeletion('A');
    await expectLater(h.local.switchSpace('A'), throwsStateError);
    await h.login('B');
    expect(h.profiles.activeProfile.name, 'Other family');
    expect(h.prefs.containsKey(PreferencesAccountStore.cacheKey('A')), isFalse);
    expect(h.prefs.containsKey(PreferencesAccountStore.cacheKey(null)), isTrue);
  });

  test('profile deletion removes only current UID child', () async {
    final h = await setup();
    await h.login();
    final child = await h.profiles.createProfile(
      name: 'Second',
      avatarId: 'cat',
    );
    await h.push();
    h.repo.accounts['B'] = CloudAccountRecord(1, await h.local.capture());
    final deletedKey = ProfileService.scopedKeyFor(
      child!.id,
      'progress_reader_positions',
    );
    final retainedKey = ProfileService.scopedKeyFor(
      'profile_1',
      'progress_reader_positions',
    );
    await h.prefs.setString(deletedKey, '{"bahubali":5}');
    await h.prefs.setString(retainedKey, '{"bahubali":2}');
    await h.profiles.deleteProfile(child.id);
    expect(h.prefs.containsKey(deletedKey), isFalse);
    expect(h.prefs.getString(retainedKey), '{"bahubali":2}');
    await h.push();
    expect(h.repo.deleted, ['A/${child.id}']);
    expect(h.repo.accounts['B']!.snapshot.profiles.length, 2);
    expect(h.repo.accounts['A']!.snapshot.profiles.length, 1);
  });

  test(
    'signed-in validated backup import marks dirty and syncs whitelist',
    () async {
      final h = await setup();
      await Get.putAsync(() => ParentService().init());
      await h.login();
      final backup = named('Imported Child').children.first['backup'];
      await BackupService().restore(
        BackupService.decodeAndValidate(jsonEncode(backup)),
      );
      expect(h.local.dirty, isTrue);
      await h.push();
      expect(
        h.repo.accounts['A']!.snapshot.profiles.first.name,
        'Imported Child',
      );
    },
  );

  test(
    'signed-in reset syncs empty progression while keeping identity/preferences',
    () async {
      final h = await setup();
      await h.login();
      h.progress.setChildName('Child');
      h.progress.saveReaderPosition('bahubali', 2);
      await h.push();
      await h.progress.resetProgress();
      await h.push();
      final snapshot = h.repo.accounts['A']!.snapshot;
      expect(progressOf(snapshot)['readerPositions'], isEmpty);
      expect(snapshot.profiles.first.name, 'Child');
      expect(h.progress.readerPositions, isEmpty);
      expect(h.local.dirty, isFalse);
    },
  );

  test(
    'photo paths, PIN, recovery, tokens and arbitrary prefs never serialize',
    () async {
      final h = await setup();
      await h.profiles.updateActiveProfile(
        avatarPhotoPath: '/private/child.jpg',
      );
      await h.prefs.setString('parent_pin', 'secretPIN');
      await h.prefs.setString('recovery_answer', 'secretAnswer');
      await h.prefs.setString('firebase_token', 'secretToken');
      await h.prefs.setString('apk_cache', '/private/download.apk');
      final encoded = jsonEncode((await h.local.capture()).toJson());
      for (final secret in [
        '/private/',
        'secretPIN',
        'secretAnswer',
        'secretToken',
        'avatarPhotoPath',
        'apk_cache',
      ]) {
        expect(encoded, isNot(contains(secret)));
      }
    },
  );

  test(
    'own device photo survives restore; different account falls back to family',
    () async {
      final h = await setup();
      await h.profiles.updateActiveProfile(
        avatarPhotoPath: '/private/child.jpg',
      );
      await h.prefs.setString(
        h.profiles.scopedKey('progress_avatar_photo_path'),
        '/private/child.jpg',
      );
      await h.local.associate('A', 1, dirty: false);
      await h.local.restore(named('Cloud'), 'A', () => true);
      expect(h.profiles.activeProfile.avatarPhotoPath, '/private/child.jpg');
      await h.local.restore(named('Other'), 'B', () => true);
      expect(h.profiles.activeProfile.avatarPhotoPath, isEmpty);
    },
  );

  for (final version in [0, 2, '1']) {
    test(
      'unsupported cloud version $version is rejected before apply',
      () async {
        final h = await setup();
        final json = named('Invalid').toJson()..['schemaVersion'] = version;
        expect(
          () => CloudAccountSnapshot.validate(json),
          throwsFormatException,
        );
        expect(h.progress.childName.value, isEmpty);
      },
    );
  }

  test(
    'malformed child, unknown fields and bad reader position are rejected',
    () async {
      final h = await setup();
      final json = named('Invalid').toJson();
      json['children'][0]['profile']['avatarPhotoPath'] = '/secret';
      expect(() => CloudAccountSnapshot.validate(json), throwsFormatException);
      final bad = named('Invalid').toJson();
      bad['children'][0]['backup']['data']['progress']['readerPositions'] = {
        'bahubali': 99999,
      };
      expect(() => CloudAccountSnapshot.validate(bad), throwsFormatException);
      expect(h.progress.childName.value, isEmpty);
    },
  );

  test('duplicate IDs and inactive children are validated', () async {
    final h = await setup();
    final json = named('Invalid').toJson();
    json['children'].add(json['children'][0]);
    expect(() => CloudAccountSnapshot.validate(json), throwsFormatException);
    expect(h.profiles.profiles.length, 1);
  });

  test('no duplicate upload without a portable persisted change', () async {
    final h = await setup();
    await h.login();
    await h.push();
    await h.prefs.setString('debug_data', 'ignored');
    await h.push();
    expect(h.repo.writes.length, 1);
  });

  test(
    'debounce coalesces frequent settled reader saves into one write',
    () async {
      final h = await setup(debounce: const Duration(milliseconds: 15));
      await h.login();
      for (var page = 0; page <= 3; page++) {
        h.progress.saveReaderPosition('bahubali', page);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await h.settled();
      expect(h.repo.writes.length, 2);
      expect(
        progressOf(
          h.repo.accounts['A']!.snapshot,
        )['readerPositions']['bahubali'],
        3,
      );
    },
  );

  test('import/reset batch cannot upload a partial mutation', () async {
    final h = await setup();
    await h.login();
    await TrackedPreferences.batch(() async {
      h.progress.setChildName('Complete');
      await h.flush();
      await h.sync.syncNow();
      expect(h.repo.writes.length, 1);
      h.progress.saveReaderPosition('bahubali', 2);
      await h.flush();
    });
    await h.push();
    expect(h.repo.writes.length, 2);
    expect(h.repo.accounts['A']!.snapshot.profiles.first.name, 'Complete');
    expect(
      progressOf(h.repo.accounts['A']!.snapshot)['readerPositions']['bahubali'],
      2,
    );
  });

  testWidgets(
    'conflict dialog exposes both choices and foreign-owner explanation',
    (tester) async {
      var selected = '';
      await tester.pumpWidget(
        MaterialApp(
          home: CloudSyncConflictDialog(
            foreignOwner: true,
            useAccount: () => selected = 'account',
            keepDevice: () => selected = 'device',
          ),
        ),
      );
      expect(find.text('Choose which progress to use'), findsOneWidget);
      expect(find.textContaining('does not copy'), findsOneWidget);
      await tester.tap(find.text('Use account progress'));
      expect(selected, 'account');
      await tester.tap(find.text('Keep this device progress'));
      expect(selected, 'device');
    },
  );

  testWidgets('Account keeps authentication without sync status claims', (
    tester,
  ) async {
    final h = await tester.runAsync(setup);
    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(body: AccountSection(auth: h!.auth)),
      ),
    );
    expect(find.text('Progress is stored on this device.'), findsOneWidget);
    await tester.runAsync(h.login);
    await tester.pump();
    expect(find.text('Synced'), findsNothing);
    expect(find.text('Sync now'), findsNothing);
    expect(find.text('Sign out'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
