import 'package:firebase_core/firebase_core.dart';
import '../models/cloud_account_snapshot.dart';
import 'auth_service.dart';
import 'cloud_progress_repository.dart';

/// Observes authorization failures at the SDK boundary. Workspace switching,
/// retries, revisions, and local progress remain owned by CloudSyncService.
class AuthSessionCloudRepository implements CloudProgressRepository {
  AuthSessionCloudRepository({required this.auth, required this.repository});
  final AuthService auth;
  final CloudProgressRepository repository;

  Future<T> _request<T>(
    String uid,
    SessionGuard guard,
    Future<T> Function() request,
  ) async {
    try {
      return await request();
    } on FirebaseException catch (exception) {
      // Firestore permission errors alone are not proof of a revoked login.
      if (guard() &&
          auth.account.value?.uid == uid &&
          (exception.code == 'unauthenticated' ||
              exception.code == 'permission-denied' ||
              AuthService.isInvalidLogin(exception))) {
        final ended = AuthService.isInvalidLogin(exception)
            ? await auth.handleInvalidLogin(exception, uid)
            : await auth.confirmCurrentLogin(uid);
        if (ended) throw CloudSessionEnded();
      }
      rethrow;
    }
  }

  @override
  Future<CloudAccountRecord?> fetch(String uid, SessionGuard guard) =>
      _request(uid, guard, () => repository.fetch(uid, guard));

  @override
  Future<int> save(
    String uid,
    CloudAccountSnapshot snapshot,
    int expectedRevision,
    SessionGuard guard,
  ) => _request(
    uid,
    guard,
    () => repository.save(uid, snapshot, expectedRevision, guard),
  );
}
