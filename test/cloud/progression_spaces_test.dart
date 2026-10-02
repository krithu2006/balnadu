import 'dart:convert';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import 'package:jain_stories_app/services/cloud_progress_repository.dart';
import 'package:jain_stories_app/services/cloud_sync_service.dart';
import 'cloud_sync_test.dart' show setup, named, progressOf;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => Get.reset());

  test(
    'first guest after account logout starts at zero and preserves account points',
    () async {
      final h = await setup();
      await h.login();
      h.progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 80,
        total: 100,
      );
      h.progress.saveReaderPosition('bahubali', 3);
      await h.push();
      expect(h.progress.totalPoints, 80);
      final cloud = jsonEncode(h.repo.accounts['A']!.snapshot.toJson());
      await h.auth.signOut();
      await h.settled();
      await h.auth.continueAsGuest();
      expect(h.progress.totalPoints, 0);
      expect(h.progress.readerPositions, isEmpty);
      expect(h.local.owner, isNull);
      expect(jsonEncode(h.repo.accounts['A']!.snapshot.toJson()), cloud);
      await h.login();
      expect(h.progress.totalPoints, 80);
      expect(h.progress.readerPositions['bahubali'], 3);
    },
  );

  test(
    'guest and two UIDs resume their own child profiles, points and positions',
    () async {
      final h = await setup();
      await h.auth.continueAsGuest();
      h.progress.setChildName('Guest child');
      h.progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Bahubali',
        score: 3,
        total: 5,
      );
      final guestChild = await h.profiles.createProfile(
        name: 'Guest sibling',
        avatarId: 'cat',
      );
      await h.flush();
      await h.login();
      expect(h.profiles.profiles.length, 1);
      expect(h.progress.totalPoints, 0);
      h.progress.setChildName('A child');
      h.progress.saveReaderPosition('bahubali', 4);
      await h.push();
      await h.login('B');
      expect(h.progress.childName.value, isEmpty);
      expect(h.progress.readerPositions, isEmpty);
      h.progress.setChildName('B child');
      h.progress.saveReaderPosition('bahubali', 1);
      await h.push();
      await h.auth.signOut();
      await h.settled();
      expect(h.progress.childName.value, 'Guest sibling');
      expect(h.profiles.activeProfileId.value, guestChild!.id);
      await h.profiles.switchProfile('profile_1');
      expect(h.progress.childName.value, 'Guest child');
      expect(h.progress.totalPoints, 3);
      expect(h.profiles.profiles.map((p) => p.id), contains(guestChild.id));
      await h.login('A');
      expect(h.progress.childName.value, 'A child');
      expect(h.progress.readerPositions['bahubali'], 4);
      await h.login('B');
      expect(h.progress.childName.value, 'B child');
      expect(h.progress.readerPositions['bahubali'], 1);
      expect(
        progressOf(h.repo.accounts['A']!.snapshot)['quizResults'],
        isEmpty,
      );
    },
  );

  test(
    'guest work never uploads, including first login into an empty account',
    () async {
      final h = await setup();
      h.progress.setChildName('Guest only');
      h.progress.saveReaderPosition('bahubali', 2);
      await h.push();
      expect(h.repo.reads, isEmpty);
      expect(h.repo.writes, isEmpty);
      await h.login();
      expect(h.repo.accounts['A']!.snapshot.hasMeaningfulData, isFalse);
      await h.auth.signOut();
      await h.settled();
      final writes = h.repo.writes.length;
      final reads = h.repo.reads.length;
      h.progress.saveReaderPosition('bahubali', 4);
      await h.push();
      expect(h.repo.writes.length, writes);
      expect(h.repo.reads.length, reads);
      expect(h.progress.childName.value, 'Guest only');
    },
  );

  test(
    'offline account cache resumes without exposing or uploading guest data',
    () async {
      final h = await setup();
      h.progress.setChildName('Guest');
      await h.login();
      h.repo.fail = true;
      h.progress.setChildName('Offline A');
      await h.push();
      await h.auth.signOut();
      await h.settled();
      expect(h.progress.childName.value, 'Guest');
      await h.login();
      expect(h.progress.childName.value, 'Offline A');
      expect(h.local.dirty, isTrue);
      h.repo.fail = false;
      await h.push();
      expect(h.repo.accounts['A']!.snapshot.profiles.first.name, 'Offline A');
    },
  );

  test('legacy owned workspace is archived under its UID, not guest', () async {
    final h = await setup();
    h.sync.onClose();
    await h.prefs.remove(PreferencesAccountStore.spaceKey);
    await h.prefs.remove(PreferencesAccountStore.cacheKey(null));
    h.progress.setChildName('Legacy A');
    await h.flush();
    await h.local.associate('A', 2, dirty: false);
    await h.local.switchSpace(null);
    expect(h.progress.childName.value, isEmpty);
    expect(
      h.prefs.getString(PreferencesAccountStore.cacheKey('A')),
      contains('Legacy A'),
    );
    await h.local.switchSpace('A');
    expect(h.progress.childName.value, 'Legacy A');
    expect(h.local.baseRevision, 2);
  });

  test(
    'unowned legacy data becomes guest and never enters an account cache',
    () async {
      final h = await setup();
      h.sync.onClose();
      await h.prefs.remove(PreferencesAccountStore.spaceKey);
      h.progress.setChildName('Legacy Guest');
      await h.flush();
      await h.local.switchSpace('A');
      expect(h.progress.childName.value, isEmpty);
      await h.local.switchSpace(null);
      expect(h.progress.childName.value, 'Legacy Guest');
    },
  );

  test(
    'interrupted workspace switch restores its checkpoint before selecting guest',
    () async {
      final h = await setup();
      h.sync.onClose();
      h.progress.setChildName('Safe guest');
      await h.flush();
      await h.local.switchSpace('A');
      // Simulate interruption midway through A -> guest, before marker commit.
      await h.prefs.setString(
        PreferencesAccountStore.cacheKey('A'),
        jsonEncode({
          PreferencesAccountStore.profilesKey: h.prefs.getString(
            PreferencesAccountStore.profilesKey,
          ),
          PreferencesAccountStore.activeKey: 'profile_1',
          PreferencesAccountStore.ownerKey: 'A',
        }),
      );
      await h.prefs.setString(
        PreferencesAccountStore.transitionKey,
        jsonEncode({
          'previous': PreferencesAccountStore.cacheKey('A'),
          'target': PreferencesAccountStore.cacheKey(null),
        }),
      );
      await h.prefs.setString(
        h.profiles.scopedKey('progress_child_name'),
        'Partial state',
      );
      await h.local.switchSpace(null);
      expect(h.progress.childName.value, 'Safe guest');
      expect(
        h.prefs.containsKey(PreferencesAccountStore.transitionKey),
        isFalse,
      );
      expect(
        h.prefs.getString(PreferencesAccountStore.cacheKey('A')),
        isNot(contains('Partial state')),
      );
    },
  );

  test('rapid UID changes settle only the final workspace', () async {
    final h = await setup();
    h.repo.accounts['A'] = CloudAccountRecord(1, named('A'));
    h.repo.accounts['B'] = CloudAccountRecord(1, named('B'));
    h.backend.changes.add(const ParentAccount(uid: 'A'));
    h.backend.changes.add(const ParentAccount(uid: 'B'));
    await h.settled();
    expect(h.progress.childName.value, 'B');
    expect(h.local.owner, 'B');
    expect(h.sync.contextReady.value, isTrue);
  });

  test(
    'guest entry does not wait for a canceled account network request',
    () async {
      final h = await setup();
      h.progress.setChildName('Guest');
      await h.flush();
      h.repo.pendingFetch = Completer<void>();
      h.backend.changes.add(const ParentAccount(uid: 'A'));
      await h.flush();
      await h.auth.signOut();
      await h.settled();
      await h.auth.continueAsGuest();
      expect(h.repo.pendingFetch!.isCompleted, isFalse);
      expect(h.sync.contextReady.value, isTrue);
      expect(h.progress.childName.value, 'Guest');
      h.repo.pendingFetch!.complete();
      await h.flush();
      expect(h.repo.writes, isEmpty);
      expect(h.progress.childName.value, 'Guest');
    },
  );

  test(
    'cold coordinator restart retains active UID and can resume guest cache',
    () async {
      final h = await setup();
      h.progress.setChildName('Guest');
      await h.flush();
      await h.login();
      h.progress.setChildName('A');
      await h.push();
      h.sync.onClose();
      final restarted = CloudSyncService(
        auth: h.auth,
        repository: h.repo,
        local: PreferencesAccountStore(h.prefs),
        debounce: const Duration(hours: 1),
      ).init();
      for (var i = 0; i < 100 && !restarted.contextReady.value; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(h.progress.childName.value, 'A');
      await h.auth.signOut();
      for (var i = 0; i < 100 && !restarted.contextReady.value; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(h.progress.childName.value, 'Guest');
      expect(h.local.owner, isNull);
      restarted.onClose();
    },
  );
}
