import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/cloud_account_snapshot.dart';

class CloudAccountRecord {
  const CloudAccountRecord(
    this.revision,
    this.snapshot, {
    this.removedChildIds = const {},
  });
  final int revision;
  final CloudAccountSnapshot snapshot;
  final Set<String> removedChildIds;
}

class CloudRevisionConflict implements Exception {}

class CloudSessionEnded implements Exception {}

typedef SessionGuard = bool Function();

abstract class CloudProgressRepository {
  Future<CloudAccountRecord?> fetch(String uid, SessionGuard guard);
  Future<int> save(
    String uid,
    CloudAccountSnapshot snapshot,
    int expectedRevision,
    SessionGuard guard,
  );
}

/// Server transactions provide a coherent account snapshot and compare-and-swap
/// revisions. Offline failure leaves the app's own local dirty state intact.
/// No persistence setting is changed and no account listener is left running.
class FirestoreCloudProgressRepository implements CloudProgressRepository {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  void _check(String uid, SessionGuard guard) {
    if (!guard() || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw CloudSessionEnded();
    }
  }

  List<String> _ids(Map<String, dynamic> metadata) {
    if (metadata['schemaVersion'] != CloudAccountSnapshot.schemaVersion ||
        metadata['revision'] is! int ||
        (metadata['revision'] as int) < 1 ||
        metadata['profileIds'] is! List) {
      throw const FormatException('Unsupported account metadata');
    }
    if ((metadata['profileIds'] as List).any((id) => id is! String)) {
      throw const FormatException('Invalid child identifiers');
    }
    final ids = (metadata['profileIds'] as List).cast<String>();
    if (ids.isEmpty ||
        ids.length > 5 ||
        ids.toSet().length != ids.length ||
        ids.any(
          (id) => !RegExp(r'^profile_[A-Za-z0-9_-]{1,80}$').hasMatch(id),
        )) {
      throw const FormatException('Invalid child identifiers');
    }
    return ids;
  }

  @override
  Future<CloudAccountRecord?> fetch(String uid, SessionGuard guard) async {
    _check(uid, guard);
    return _db.runTransaction(
      (transaction) async {
        _check(uid, guard);
        final meta = await transaction.get(_db.doc('users/$uid/metadata/main'));
        _check(uid, guard);
        if (!meta.exists) return null;
        final data = meta.data()!;
        final children = <Map<String, dynamic>>[];
        for (final id in _ids(data)) {
          final child = await transaction.get(
            _db.doc('users/$uid/children/$id'),
          );
          _check(uid, guard);
          if (!child.exists) throw const FormatException('Missing child');
          children.add(child.data()!);
        }
        return CloudAccountRecord(
          data['revision'] as int,
          CloudAccountSnapshot.validate({
            'schemaVersion': data['schemaVersion'],
            'activeProfileId': data['activeProfileId'],
            'children': children,
          }),
          removedChildIds: (data['removedChildIds'] as List? ?? const [])
              .cast<String>()
              .toSet(),
        );
      },
      timeout: const Duration(seconds: 15),
      maxAttempts: 2,
    );
  }

  @override
  Future<int> save(
    String uid,
    CloudAccountSnapshot snapshot,
    int expectedRevision,
    SessionGuard guard,
  ) async {
    snapshot = CloudAccountSnapshot.validate(snapshot.toJson());
    _check(uid, guard);
    return _db.runTransaction(
      (transaction) async {
        final reference = _db.doc('users/$uid/metadata/main');
        _check(uid, guard);
        final previous = await transaction.get(reference);
        _check(uid, guard);
        final oldIds = previous.exists ? _ids(previous.data()!) : <String>[];
        final revision = previous.exists
            ? previous.data()!['revision'] as int
            : 0;
        if (revision != expectedRevision) throw CloudRevisionConflict();
        final ids = snapshot.children
            .map((child) => (child['profile'] as Map)['id'] as String)
            .toList();
        final removed = <String>{
          ...(previous.data()?['removedChildIds'] as List? ?? const [])
              .cast<String>(),
          ...oldIds.where((id) => !ids.contains(id)),
        };
        if (ids.any(removed.contains)) throw CloudRevisionConflict();
        for (final id in oldIds.where((id) => !ids.contains(id))) {
          transaction.delete(_db.doc('users/$uid/children/$id'));
        }
        for (final child in snapshot.children) {
          final id = (child['profile'] as Map)['id'];
          transaction.set(_db.doc('users/$uid/children/$id'), child);
        }
        transaction.set(reference, {
          'schemaVersion': CloudAccountSnapshot.schemaVersion,
          'revision': revision + 1,
          'updatedAt': FieldValue.serverTimestamp(),
          'activeProfileId': snapshot.activeProfileId,
          'profileIds': ids,
          'removedChildIds': removed.toList(),
        });
        _check(uid, guard);
        return revision + 1;
      },
      timeout: const Duration(seconds: 15),
      maxAttempts: 2,
    );
  }
}
