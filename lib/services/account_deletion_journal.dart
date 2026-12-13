import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_deletion_client.dart';
import 'cloud_local_store.dart';

enum DeletionPhase { prepared, submitted, accepted, completed }

/// The credential is persisted before the request can leave this device.
class AccountDeletionJournal {
  AccountDeletionJournal(
    this.prefs, {
    this.storage = const FlutterSecureStorage(),
  });

  final SharedPreferences prefs;
  final FlutterSecureStorage storage;
  static const _prefix = 'account_deletion_request_v2_';
  static const _retention = Duration(days: 7);

  Iterable<String> get accounts =>
      prefs
          .getKeys()
          .where((key) => key.startsWith(_prefix))
          .map((key) => key.substring(_prefix.length))
          .where(blocksSync)
          .toList()
        ..sort((a, b) => (_started(a) ?? 0).compareTo(_started(b) ?? 0));

  DeletionPhase? phase(String uid) {
    final stored = prefs.getString('$_prefix$uid')?.split(':').first;
    return DeletionPhase.values
        .where((phase) => phase.name == stored)
        .firstOrNull;
  }

  bool blocksSync(String uid) =>
      phase(uid) != null && phase(uid) != DeletionPhase.prepared;

  bool localCleanupPending(String uid) =>
      PreferencesAccountStore(prefs).deletionCleanupPending(uid);

  Future<void> _save(String uid, DeletionPhase value, int started) async {
    if (!await prefs.setString('$_prefix$uid', '${value.name}:$started')) {
      throw StateError('Could not record account deletion');
    }
  }

  int? _started(String uid) =>
      int.tryParse(prefs.getString('$_prefix$uid')?.split(':').last ?? '');

  Future<void> pruneExpiredCredentials() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final keys = prefs.getKeys().where((key) => key.startsWith(_prefix));
    for (final key in keys) {
      final uid = key.substring(_prefix.length);
      final started = _started(uid);
      if (started == null || now - started < _retention.inMilliseconds) {
        continue;
      }
      await storage.delete(key: key);
      if (phase(uid) == DeletionPhase.prepared ||
          (phase(uid) == DeletionPhase.completed &&
              !localCleanupPending(uid))) {
        await prefs.remove(key);
      }
    }
  }

  Future<DeletionRequestState> submit(
    String uid,
    String token,
    AccountDeletionClient client,
  ) async {
    if (phase(uid) == DeletionPhase.completed ||
        phase(uid) == DeletionPhase.accepted) {
      return check(uid, client);
    }
    final key = '$_prefix$uid';
    final previous = phase(uid);
    final started = _started(uid) ?? DateTime.now().millisecondsSinceEpoch;
    if (previous == null) await _save(uid, DeletionPhase.prepared, started);
    var credential = await storage.read(key: key);
    if (credential == null) {
      if (previous == DeletionPhase.submitted) {
        return DeletionRequestState.unconfirmed;
      }
      final random = Random.secure();
      credential = base64Url
          .encode(List<int>.generate(32, (_) => random.nextInt(256)))
          .replaceAll('=', '');
      await storage.write(key: key, value: credential);
    }
    await _save(uid, DeletionPhase.submitted, started);
    return _observe(
      uid,
      await client.request(token, receipt: credential),
      started,
    );
  }

  Future<DeletionRequestState> check(
    String uid,
    AccountDeletionClient client,
  ) async {
    final key = '$_prefix$uid';
    final started = _started(uid);
    if (started == null) return DeletionRequestState.unconfirmed;
    final phaseBefore = phase(uid);
    if (phaseBefore == DeletionPhase.prepared) {
      return DeletionRequestState.unconfirmed;
    }
    if (DateTime.now().millisecondsSinceEpoch - started >=
        _retention.inMilliseconds) {
      await storage.delete(key: key);
    }
    if (phaseBefore == DeletionPhase.completed) {
      await PreferencesAccountStore(prefs).finishInactiveDeletionCleanup();
      return DeletionRequestState.completed;
    }
    final credential = await storage.read(key: key);
    if (credential == null) return DeletionRequestState.unconfirmed;
    return _observe(uid, await client.status(credential), started);
  }

  Future<DeletionRequestState> _observe(
    String uid,
    DeletionRequestState outcome,
    int started,
  ) async {
    if (phase(uid) == DeletionPhase.completed) {
      return DeletionRequestState.completed;
    }
    if (outcome != DeletionRequestState.unconfirmed) {
      final store = PreferencesAccountStore(prefs);
      if (phase(uid) == DeletionPhase.submitted) {
        await store.recordAcceptedDeletion(uid);
      }
      if (phase(uid) == DeletionPhase.completed) {
        return DeletionRequestState.completed;
      }
      await _save(
        uid,
        outcome == DeletionRequestState.completed
            ? DeletionPhase.completed
            : DeletionPhase.accepted,
        started,
      );
      await store.finishInactiveDeletionCleanup();
    }
    return outcome;
  }
}
