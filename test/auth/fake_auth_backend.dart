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
      const ParentAccount(name: 'Parent', email: 'parent@example.com'),
    );
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    changes.add(null);
  }
}
