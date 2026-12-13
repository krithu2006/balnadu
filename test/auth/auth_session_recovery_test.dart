import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/models/cloud_account_snapshot.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/auth_session_cloud_repository.dart';
import 'package:jain_stories_app/services/cloud_progress_repository.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import 'fake_auth_backend.dart';
import '../cloud/cloud_sync_test.dart' show setup;

class _Repository implements CloudProgressRepository {
  Object? failure;
  Completer<void>? pending;
  @override
  Future<CloudAccountRecord?> fetch(String uid, SessionGuard guard) async {
    if (pending != null) await pending!.future;
    if (failure != null) throw failure!;
    return null;
  }

  @override
  Future<int> save(
    String uid,
    CloudAccountSnapshot snapshot,
    int expectedRevision,
    SessionGuard guard,
  ) async {
    if (failure != null) throw failure!;
    return expectedRevision + 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAuthBackend backend;
  late AuthService auth;
  late _Repository repository;
  late AuthSessionCloudRepository observed;
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    backend = FakeAuthBackend();
    auth = await AuthService(backend: backend).init();
    backend.changes.add(
      const ParentAccount(
        uid: 'A',
        email: 'p@example.com',
        providerIds: ['password'],
      ),
    );
    repository = _Repository();
    observed = AuthSessionCloudRepository(auth: auth, repository: repository);
  });
  tearDown(() async {
    auth.onClose();
    await backend.changes.close();
    Get.reset();
    Get.locale = null;
  });

  test('successful sync never refreshes login or signs out', () async {
    await observed.fetch('A', () => true);
    await observed.save(
      'A',
      PreferencesAccountStore.emptySnapshot(),
      0,
      () => true,
    );
    expect(backend.verifyCalls, 0);
    expect(backend.signOutCalls, 0);
  });

  test('successful read does not proactively refresh or sign out', () async {
    await observed.fetch('A', () => true);
    expect(backend.verifyCalls, 0);
    expect(backend.signOutCalls, 0);
  });
  test(
    'confirmed invalid login during a write never reports success',
    () async {
      repository.failure = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      backend.verifyFailure = FirebaseAuthException(code: 'invalid-user-token');
      await expectLater(
        observed.save(
          'A',
          PreferencesAccountStore.emptySnapshot(),
          1,
          () => true,
        ),
        throwsA(isA<CloudSessionEnded>()),
      );
      expect(auth.signInAgainRequired.value, isTrue);
      expect(backend.signOutCalls, 1);
    },
  );
  for (final code in [
    'unavailable',
    'deadline-exceeded',
    'permission-denied',
    'unauthenticated',
  ]) {
    test('$code alone cannot revoke login', () async {
      repository.failure = FirebaseException(
        plugin: 'cloud_firestore',
        code: code,
      );
      await expectLater(
        observed.fetch('A', () => true),
        throwsA(same(repository.failure)),
      );
      expect(backend.signOutCalls, 0);
      expect(auth.account.value?.uid, 'A');
      expect(auth.signInAgainRequired.value, isFalse);
    });
  }
  for (final code in [
    'user-token-expired',
    'invalid-user-token',
    'user-disabled',
    'user-not-found',
  ]) {
    test('Firebase confirms $code then routes to sign-in', () async {
      repository.failure = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unauthenticated',
      );
      backend.verifyFailure = FirebaseAuthException(code: code);
      await expectLater(
        observed.fetch('A', () => true),
        throwsA(isA<CloudSessionEnded>()),
      );
      expect(backend.signOutCalls, 1);
      expect(auth.signInAgainRequired.value, isTrue);
      expect(auth.canEnter, isFalse);
      expect(auth.account.value, isNull);
    });
  }
  test('network failure during verification preserves login', () async {
    repository.failure = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unauthenticated',
    );
    backend.verifyFailure = FirebaseAuthException(
      code: 'network-request-failed',
    );
    await expectLater(
      observed.fetch('A', () => true),
      throwsA(same(repository.failure)),
    );
    expect(backend.signOutCalls, 0);
    expect(auth.canEnter, isTrue);
  });
  test(
    'SDK null event before confirmed token error still explains sign-in recovery',
    () async {
      backend.beforeVerifyFailure = () => backend.changes.add(null);
      backend.verifyFailure = FirebaseAuthException(code: 'user-token-expired');
      expect(await auth.confirmCurrentLogin('A'), isTrue);
      expect(auth.signInAgainRequired.value, isTrue);
      expect(auth.canEnter, isFalse);
    },
  );
  test('late old-account server error cannot sign out next account', () async {
    repository.pending = Completer<void>();
    repository.failure = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'unauthenticated',
    );
    backend.verifyFailure = FirebaseAuthException(code: 'user-token-expired');
    final request = observed.fetch('A', () => auth.account.value?.uid == 'A');
    final assertion = expectLater(request, throwsA(isA<FirebaseException>()));
    backend.changes.add(const ParentAccount(uid: 'B'));
    repository.pending!.complete();
    await assertion;
    expect(auth.account.value?.uid, 'B');
    expect(backend.signOutCalls, 0);
    expect(backend.verifyCalls, 0);
  });
  test('confirmed auth stream error prompts sign-in', () async {
    backend.changes.addError(FirebaseAuthException(code: 'user-token-expired'));
    await Future<void>.delayed(Duration.zero);
    expect(auth.signInAgainRequired.value, isTrue);
    expect(auth.account.value, isNull);
  });
  test(
    'verified missing identity discards only its disconnected workspace',
    () async {
      final h = await setup();
      h.progress.setChildName('Guest child');
      await h.flush();
      await h.login('B');
      h.progress.setChildName('Account B child');
      await h.flush();
      await h.login('A');
      h.progress.setChildName('Account A child');
      await h.flush();

      h.backend.verifyFailure = FirebaseAuthException(
        code: 'network-request-failed',
      );
      expect(await h.auth.confirmCurrentLogin('A'), isFalse);
      expect(h.progress.childName.value, 'Account A child');
      h.backend.verifyFailure = FirebaseAuthException(code: 'user-not-found');
      expect(await h.auth.confirmCurrentLogin('A'), isTrue);
      await h.settled();
      expect(h.progress.childName.value, 'Guest child');
      expect(
        h.prefs.containsKey(PreferencesAccountStore.cacheKey('A')),
        isFalse,
      );
      expect(
        h.prefs.containsKey(PreferencesAccountStore.cacheKey('B')),
        isTrue,
      );
    },
  );
  test(
    'revoked login preserves guest and A caches and never mixes B',
    () async {
      final h = await setup();
      h.progress.setChildName('Guest child');
      await h.flush();
      await h.login('A');
      h.progress.setChildName('Account A child');
      await h.flush();
      await h.auth.handleInvalidLogin(
        FirebaseAuthException(code: 'user-token-expired'),
        'A',
      );
      await h.settled();
      expect(h.progress.childName.value, 'Guest child');
      expect(h.auth.canEnter, isFalse);
      await h.auth.continueAsGuest();
      expect(h.auth.canEnter, isTrue);
      await h.login('B');
      expect(h.progress.childName.value, '');
      await h.login('A');
      expect(h.progress.childName.value, 'Account A child');
      await h.auth.signOut();
      await h.settled();
      expect(h.progress.childName.value, 'Guest child');
    },
  );
}
