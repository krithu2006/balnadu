import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/services/auth_service.dart';

class _Provider extends Fake implements UserInfo {
  _Provider(this.providerId);
  @override
  final String providerId;
}

class _Result extends Fake implements UserCredential {}

class _User extends Fake implements User {
  @override
  final String uid = 'A';
  @override
  final String email = 'Parent@Example.com';
  @override
  String? get displayName => 'Parent';
  @override
  String? get photoURL => null;
  @override
  List<UserInfo> providerData = [_Provider('password')];
  final events = <String>[];
  Object? reauthFailure;
  Object? updateFailure;
  bool recentOnce = false;
  String? currentPassword, newPassword, credentialEmail;
  VoidCallback? afterReauth;
  bool? tokenForceRefresh;
  Object? tokenFailure;
  int reloads = 0;
  @override
  Future<void> reload() async {
    reloads++;
  }

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    tokenForceRefresh = forceRefresh;
    if (tokenFailure != null) throw tokenFailure!;
    return 'test-token';
  }

  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    events.add('reauth');
    final emailCredential = credential as EmailAuthCredential;
    credentialEmail = emailCredential.email;
    currentPassword = emailCredential.password;
    if (reauthFailure != null) throw reauthFailure!;
    afterReauth?.call();
    return _Result();
  }

  @override
  Future<void> updatePassword(String password) async {
    events.add('update');
    if (recentOnce) {
      recentOnce = false;
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
    if (updateFailure != null) throw updateFailure!;
    newPassword = password;
  }
}

typedef VoidCallback = void Function();

class _Auth extends Fake implements FirebaseAuth {
  User? user = _User();
  final events = StreamController<User?>.broadcast(sync: true);
  String? resetEmail;
  Object? resetFailure;
  @override
  User? get currentUser => user;
  @override
  Stream<User?> authStateChanges() => events.stream;
  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    resetEmail = email;
    if (resetFailure != null) throw resetFailure!;
  }
}

void main() {
  late _Auth sdk;
  late _User user;
  late FirebaseAuthBackend backend;
  setUp(() {
    sdk = _Auth();
    user = sdk.user! as _User;
    backend = FirebaseAuthBackend(auth: sdk);
  });
  tearDown(() => sdk.events.close());
  Future<void> change() => backend.changePassword(
    uid: 'A',
    currentPassword: ' current with spaces ',
    newPassword: ' new with spaces ',
  );
  test('login verification refreshes only the requested current UID', () async {
    await backend.verifyCurrentLogin('B');
    expect(user.tokenForceRefresh, isNull);
    expect(user.reloads, 0);
    await backend.verifyCurrentLogin('A');
    expect(user.tokenForceRefresh, isTrue);
    expect(user.reloads, 1);
    user.tokenFailure = FirebaseAuthException(code: 'user-token-expired');
    await expectLater(
      backend.verifyCurrentLogin('A'),
      throwsA(isA<FirebaseAuthException>()),
    );
  });
  test(
    'reset forwards exact address to Firebase and propagates SDK failure',
    () async {
      await backend.sendPasswordResetEmail('Parent@Example.com');
      expect(sdk.resetEmail, 'Parent@Example.com');
      sdk.resetFailure = FirebaseAuthException(code: 'network-request-failed');
      await expectLater(
        backend.sendPasswordResetEmail('Other@Example.com'),
        throwsA(isA<FirebaseAuthException>()),
      );
    },
  );
  test('provider metadata follows the actual Firebase user', () async {
    final event = backend.accountChanges.first;
    sdk.events.add(user);
    final account = await event;
    expect(account!.uid, 'A');
    expect(account.providerIds, ['password']);
    expect(account.canChangePassword, isTrue);
  });
  test(
    'change reauthenticates with account email before updating, preserving passwords',
    () async {
      await change();
      expect(user.events, ['reauth', 'update']);
      expect(user.credentialEmail, 'Parent@Example.com');
      expect(user.currentPassword, ' current with spaces ');
      expect(user.newPassword, ' new with spaces ');
    },
  );
  test('incorrect current password never updates the account', () async {
    user.reauthFailure = FirebaseAuthException(code: 'wrong-password');
    await expectLater(change(), throwsA(isA<FirebaseAuthException>()));
    expect(user.events, ['reauth']);
    expect(user.newPassword, isNull);
  });
  test(
    'requires-recent-login renews credentials and retries exactly once',
    () async {
      user.recentOnce = true;
      await change();
      expect(user.events, ['reauth', 'update', 'reauth', 'update']);
      expect(user.newPassword, ' new with spaces ');
    },
  );
  test(
    'persistent requires-recent-login is propagated after one retry',
    () async {
      user.updateFailure = FirebaseAuthException(code: 'requires-recent-login');
      await expectLater(change(), throwsA(isA<FirebaseAuthException>()));
      expect(user.events, ['reauth', 'update', 'reauth', 'update']);
    },
  );
  test(
    'Google-only accounts cannot reauthenticate or change a password',
    () async {
      user.providerData = [_Provider('google.com')];
      await expectLater(change(), throwsA(isA<FirebaseAuthException>()));
      expect(user.events, isEmpty);
    },
  );
  test('UID change during reauthentication rejects the update', () async {
    user.afterReauth = () => sdk.user = null;
    await expectLater(change(), throwsA(isA<FirebaseAuthException>()));
    expect(user.events, ['reauth']);
  });
}
