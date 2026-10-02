import 'dart:async';
import 'package:jain_stories_app/services/auth_service.dart';

class FakeAuthBackend implements AuthBackend {
  final changes = StreamController<ParentAccount?>.broadcast(sync: true);
  ParentAccount? initialAccount;
  Object? failure;
  bool failInitialization = false;
  Completer<void>? signInPending;
  int signInCalls = 0;
  int signOutCalls = 0;
  Object? verifyFailure;
  int verifyCalls = 0;
  void Function()? beforeVerifyFailure;
  @override
  Future<void> verifyCurrentLogin(String uid) async {
    verifyCalls++;
    beforeVerifyFailure?.call();
    if (verifyFailure != null) throw verifyFailure!;
  }

  int createCalls = 0;
  int emailLoginCalls = 0;
  int resetCalls = 0;
  String? submittedName;
  String? submittedEmail;
  String? submittedPassword;
  Completer<void>? emailPending;
  int changePasswordCalls = 0;
  String? changedUid;
  String? submittedCurrentPassword;
  String? submittedNewPassword;
  @override
  Future<void> changePassword({
    required String uid,
    required String currentPassword,
    required String newPassword,
  }) async {
    changePasswordCalls++;
    changedUid = uid;
    submittedCurrentPassword = currentPassword;
    submittedNewPassword = newPassword;
    if (emailPending != null) await emailPending!.future;
    if (failure != null) throw failure!;
  }

  @override
  Future<ParentAccount> createAccountWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    createCalls++;
    submittedName = name;
    submittedEmail = email;
    submittedPassword = password;
    if (emailPending != null) await emailPending!.future;
    if (failure != null) throw failure!;
    final value = ParentAccount(
      uid: 'email-parent-uid',
      name: name,
      email: email,
      providerIds: const ['password'],
    );
    changes.add(value);
    return value;
  }

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    emailLoginCalls++;
    submittedEmail = email;
    submittedPassword = password;
    if (emailPending != null) await emailPending!.future;
    if (failure != null) throw failure!;
    changes.add(
      ParentAccount(
        uid: 'email-parent-uid',
        email: email,
        providerIds: const ['password'],
      ),
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetCalls++;
    submittedEmail = email;
    if (emailPending != null) await emailPending!.future;
    if (failure != null) throw failure!;
  }

  @override
  Future<void> initialize() async {
    if (failInitialization) throw StateError('Unavailable');
  }

  @override
  Stream<ParentAccount?> get accountChanges => changes.stream;

  void resolve() => changes.add(initialAccount);

  @override
  Future<void> signIn() async {
    signInCalls++;
    if (signInPending != null) await signInPending!.future;
    if (failure != null) throw failure!;
    changes.add(
      const ParentAccount(
        name: 'Parent',
        email: 'parent@example.com',
        providerIds: ['google.com'],
      ),
    );
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    changes.add(null);
  }
}
