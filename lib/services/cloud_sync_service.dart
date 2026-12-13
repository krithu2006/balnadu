import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../models/cloud_account_snapshot.dart';
import 'account_deletion_client.dart';
import 'account_deletion_journal.dart';
import 'auth_service.dart';
import 'cloud_local_store.dart';
import 'cloud_progress_repository.dart';
import 'local_mutation_lock.dart';
import 'parent_service.dart';
import 'tracked_preferences.dart';

enum CloudSyncStatus {
  localOnly,
  pending,
  syncing,
  synced,
  offline,
  needsAttention,
}

class SyncConflict {
  const SyncConflict({
    required this.uid,
    required this.account,
    required this.foreignOwner,
  });
  final String uid;
  final CloudAccountRecord? account;
  final bool foreignOwner;
}

/// One local-first coordinator. Revision checks reject stale full replacements;
/// no best score, completion or cumulative total is automatically merged/lowered.
/// Only an explicit conflict choice or an existing local reset/import can replace
/// account state. Guest work never initiates a cloud request.
class CloudSyncService extends GetxService with WidgetsBindingObserver {
  CloudSyncService({
    required this.auth,
    required this.repository,
    required this.local,
    this.debounce = const Duration(seconds: 2),
    this.retryDelay = const Duration(seconds: 30),
    this.beforeSpaceSwitch,
    this.deletionJournal,
    this.deletionClient,
  });
  final AuthService auth;
  final CloudProgressRepository repository;
  final LocalAccountStore local;
  final Duration debounce;
  final Duration retryDelay;
  final Future<void> Function()? beforeSpaceSwitch;
  final AccountDeletionJournal? deletionJournal;
  final AccountDeletionClient? deletionClient;
  final status = CloudSyncStatus.localOnly.obs;
  final conflict = Rxn<SyncConflict>();
  final message = RxnString();
  final contextReady = false.obs;
  Future<void> _spaceTransition = Future.value();
  bool _sessionStarted = false;
  Worker? _authWorker;
  StreamSubscription<LocalDataChange>? _changes;
  Timer? _timer;
  String? _uid;
  int _epoch = 0;
  int _localSerial = 0;
  final _running = <int>{};
  CloudAccountRecord? _known;
  bool _initialized = false;
  bool _applying = false;
  bool _associating = false;
  bool _paused = false;

  String get statusLabel => switch (status.value) {
    CloudSyncStatus.localOnly => 'Progress is stored on this device.',
    CloudSyncStatus.pending => 'Sync needed',
    CloudSyncStatus.syncing => 'Syncing…',
    CloudSyncStatus.synced => 'Synced',
    CloudSyncStatus.offline => 'Sync failed',
    CloudSyncStatus.needsAttention => 'Choose progress',
  };

  CloudSyncService init() {
    _changes = TrackedPreferences.changes.stream.listen((change) {
      if (_applying || !local.tracks(change.key)) return;
      _localSerial++;
      unawaited(local.markDirty());
      if (contextReady.value &&
          _uid != null &&
          !_paused &&
          conflict.value == null) {
        if (status.value == CloudSyncStatus.synced) {
          status.value = CloudSyncStatus.pending;
        }
        _schedule(debounce);
      }
    });
    _authWorker = ever<ParentAccount?>(auth.account, (_) => _accountChanged());
    WidgetsBinding.instance.addObserver(this);
    _accountChanged();
    return this;
  }

  void _accountChanged() {
    final uid = auth.account.value?.uid;
    if (_sessionStarted && uid == _uid) return;
    _sessionStarted = true;
    _timer?.cancel();
    _epoch++;
    _uid = uid;
    _known = null;
    _initialized = false;
    _paused = false;
    conflict.value = null;
    message.value = null;
    contextReady.value = false;
    status.value = CloudSyncStatus.syncing;
    final epoch = _epoch;
    _spaceTransition = _spaceTransition
        .then((_) async {
          // Only local mutations delay switching. A slow network request must
          // not hold guest entry hostage; epoch guards reject its late result.
          while (_applying || _associating || TrackedPreferences.isBatching) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
            if (!_currentNullable(uid, epoch)) return;
          }
          if (!_currentNullable(uid, epoch)) return;
          // AuthGate removes the old app subtree first. Its dispose callbacks
          // must save final reader state into the outgoing workspace.
          await beforeSpaceSwitch?.call();
          if (!_currentNullable(uid, epoch)) return;
          if (uid != null && await _recoverDeletion(uid)) return;
          if (!_currentNullable(uid, epoch)) return;
          _applying = true;
          try {
            await local.switchSpace(uid);
            if (!_currentNullable(uid, epoch)) return;
            contextReady.value = true;
            status.value = uid == null
                ? CloudSyncStatus.localOnly
                : CloudSyncStatus.syncing;
          } finally {
            _applying = false;
          }
        })
        .catchError((Object _) {
          if (!_currentNullable(uid, epoch)) return;
          message.value =
              'Your saved progress could not be opened. Please try again.';
          status.value = CloudSyncStatus.needsAttention;
        });
    unawaited(
      _spaceTransition.then((_) {
        if (_currentNullable(uid, epoch) && contextReady.value && uid != null) {
          unawaited(syncNow());
        }
      }),
    );
  }

  bool _currentNullable(String? uid, int epoch) =>
      _epoch == epoch && _uid == uid && auth.account.value?.uid == uid;

  bool _current(String uid, int epoch) =>
      _currentNullable(uid, epoch) && deletionJournal?.blocksSync(uid) != true;

  Future<bool> _recoverDeletion(String uid) async {
    final journal = deletionJournal;
    final client = deletionClient;
    if (journal == null || client == null || !journal.blocksSync(uid)) {
      return false;
    }
    final state = await journal.check(uid, client);
    if (auth.account.value?.uid != uid) return true;
    if (state != DeletionRequestState.unconfirmed ||
        journal.phase(uid) == DeletionPhase.accepted) {
      await auth.signOut();
      return true;
    }
    return false;
  }

  Future<void> recoverInactiveDeletionRequests() async {
    final journal = deletionJournal;
    final client = deletionClient;
    if (journal == null || client == null) return;
    for (final uid in journal.accounts) {
      if (uid == auth.account.value?.uid) continue;
      try {
        await journal.check(uid, client);
      } on Exception {
        // A later foreground session or receipt lookup can retry.
      } on StateError {
        // Leave the durable journal available after a failed local write.
      }
    }
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = Timer(delay, () => unawaited(syncNow()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(recoverInactiveDeletionRequests());
    }
    if (state == AppLifecycleState.resumed &&
        _uid != null &&
        !_paused &&
        conflict.value == null) {
      unawaited(syncNow());
    }
  }

  Future<void> syncNow() async {
    if (!contextReady.value) await _spaceTransition;
    if (!contextReady.value) return;
    final uid = _uid;
    final epoch = _epoch;
    if (uid == null ||
        _running.contains(epoch) ||
        _paused ||
        conflict.value != null) {
      return;
    }
    if (deletionJournal?.blocksSync(uid) == true) {
      status.value = CloudSyncStatus.needsAttention;
      await _recoverDeletion(uid);
      return;
    }
    // A canceled restore must finish rollback before a new account can apply.
    if (_running.isNotEmpty) {
      _schedule(debounce);
      return;
    }
    if (TrackedPreferences.isBatching) {
      _schedule(debounce);
      return;
    }
    _timer?.cancel();
    _running.add(epoch);
    status.value = CloudSyncStatus.syncing;
    message.value = null;
    try {
      if (!_initialized) {
        await _reconcile(uid, epoch);
      } else if (local.dirty) {
        await _upload(uid, epoch);
      } else {
        // A clean device still needs to see remote removals on reconnect.
        await _reconcile(uid, epoch);
      }
    } on CloudRevisionConflict {
      if (_current(uid, epoch)) {
        _initialized = false;
        // Fetch again before offering a choice; never retry a stale overwrite.
        _schedule(Duration.zero);
      }
    } on CloudSessionEnded {
      // The new auth session owns all UI/session state now.
    } catch (exception) {
      if (_current(uid, epoch)) {
        status.value = exception is FormatException
            ? CloudSyncStatus.needsAttention
            : CloudSyncStatus.offline;
        message.value = exception is FormatException
            ? "Account progress couldn't be loaded safely. Your local progress is unchanged."
            : "Progress is saved on this device. We'll sync when you're online.";
        if (exception is! FormatException) _schedule(retryDelay);
      }
    } finally {
      _running.remove(epoch);
      if (!_current(uid, epoch) && _uid != null) _schedule(Duration.zero);
      if (_current(uid, epoch) &&
          local.dirty &&
          status.value == CloudSyncStatus.synced &&
          conflict.value == null) {
        _schedule(debounce);
      }
    }
  }

  Future<void> _reconcile(String uid, int epoch) async {
    final remote = await repository.fetch(uid, () => _current(uid, epoch));
    if (!_current(uid, epoch)) return;
    final snapshot = await local.capture();
    if (!_current(uid, epoch)) return;
    final foreign = local.owner != null && local.owner != uid;
    final same = local.owner == uid;
    _known = remote;
    if (same &&
        remote != null &&
        snapshot.profiles.any(
          (child) => remote.removedChildIds.contains(child.id),
        )) {
      await _restore(uid, epoch, remote, pruneRemoved: local.dirty);
      return;
    }
    if (foreign ||
        (!same && remote != null && snapshot.hasMeaningfulData) ||
        (same &&
            local.dirty &&
            (remote?.revision ?? 0) != local.baseRevision)) {
      conflict.value = SyncConflict(
        uid: uid,
        account: remote,
        foreignOwner: foreign,
      );
      status.value = CloudSyncStatus.needsAttention;
      message.value = foreign
          ? "This device's progress belongs to another account. It won't be uploaded to this account."
          : 'Progress was found on this device and in your account. Choose which to use.';
      return;
    }
    if (remote == null) {
      // Initial migration must remain pending even if this device has no
      // tracked writes yet (for example, data persisted before sync existed).
      await local.markDirty();
      await _upload(uid, epoch);
      if (_current(uid, epoch) && status.value == CloudSyncStatus.synced) {
        _initialized = true;
      }
    } else if (!same ||
        (!local.dirty && remote.revision != local.baseRevision)) {
      await _restore(uid, epoch, remote, checkAgainst: snapshot);
    } else {
      await _associateAt(
        uid,
        remote.revision,
        _localSerial,
        preserveDirty: local.dirty,
      );
      if (!_current(uid, epoch)) return;
      _initialized = true;
      if (local.dirty) {
        await _upload(uid, epoch);
      } else {
        status.value = CloudSyncStatus.synced;
      }
    }
  }

  Future<void> _upload(String uid, int epoch) async {
    // Foreign ownership requires choosing account state, never automatic transfer.
    if (local.owner != null && local.owner != uid) throw CloudSessionEnded();
    final serial = _localSerial;
    final snapshot = await local.capture();
    if (!_current(uid, epoch)) return;
    if (_known != null &&
        jsonEncode(snapshot.toJson()) ==
            jsonEncode(_known!.snapshot.toJson())) {
      // A reset can return to the old snapshot. Confirm its revision before
      // treating it as a duplicate; another device may have added progress.
      final latest = await repository.fetch(uid, () => _current(uid, epoch));
      if (!_current(uid, epoch)) return;
      if (latest?.revision != _known!.revision) throw CloudRevisionConflict();
      await _associateAt(uid, _known!.revision, serial);
      if (_current(uid, epoch)) status.value = CloudSyncStatus.synced;
      return;
    }
    final revision = await repository.save(
      uid,
      snapshot,
      _known?.revision ?? 0,
      () => _current(uid, epoch),
    );
    if (!_current(uid, epoch)) return;
    await _associateAt(uid, revision, serial);
    if (!_current(uid, epoch)) return;
    _known = CloudAccountRecord(revision, snapshot);
    status.value = CloudSyncStatus.synced;
  }

  Future<void> _restore(
    String uid,
    int epoch,
    CloudAccountRecord? record, {
    CloudAccountSnapshot? checkAgainst,
    bool pruneRemoved = false,
  }) => LocalMutationLock.run(() async {
    if (!_current(uid, epoch)) return;
    final serial = _localSerial;
    var snapshot = record?.snapshot ?? PreferencesAccountStore.emptySnapshot();
    var preserveConflict = false;
    Future<void> pruneLocalChildren() async {
      final current = await local.capture();
      final remaining = current.children
          .where(
            (child) => !record!.removedChildIds.contains(
              (child['profile'] as Map)['id'],
            ),
          )
          .toList();
      if (remaining.isEmpty) return;
      final ids = remaining.map((child) => (child['profile'] as Map)['id']);
      snapshot = CloudAccountSnapshot.validate({
        ...current.toJson(),
        'children': remaining,
        'activeProfileId': ids.contains(current.activeProfileId)
            ? current.activeProfileId
            : ids.first,
      });
      preserveConflict = true;
    }

    if (pruneRemoved) await pruneLocalChildren();
    if (!_current(uid, epoch)) return;
    final changesChild = snapshot.activeProfileId != local.activeChildId;
    var applying = false;
    try {
      if (changesChild) {
        message.value = null;
        contextReady.value = false;
        if (Get.isRegistered<ParentService>()) {
          Get.find<ParentService>().invalidateTarget();
        }
        await beforeSpaceSwitch?.call();
        if (!_current(uid, epoch)) return;
        if (pruneRemoved) await pruneLocalChildren();
        if (checkAgainst != null) {
          final current = await local.capture();
          if (!_current(uid, epoch)) return;
          // An outgoing reader may commit its final local position when the
          // gate detaches it. Preserve that work behind the existing choice.
          if (serial != _localSerial ||
              jsonEncode(current.toJson()) !=
                  jsonEncode(checkAgainst.toJson())) {
            conflict.value = SyncConflict(
              uid: uid,
              account: record,
              foreignOwner: false,
            );
            status.value = CloudSyncStatus.needsAttention;
            message.value =
                'Progress was found on this device and in your account. Choose which to use.';
            return;
          }
        }
      }
      applying = true;
      _applying = true;
      await local.restore(snapshot, uid, () => _current(uid, epoch));
      if (!_current(uid, epoch)) return;
      if (preserveConflict) {
        conflict.value = SyncConflict(
          uid: uid,
          account: record,
          foreignOwner: false,
        );
        status.value = CloudSyncStatus.needsAttention;
        message.value =
            'Progress was found on this device and in your account. Choose which to use.';
        return;
      }
      if (record == null) {
        await local.associate(uid, 0, dirty: true);
      } else {
        await _associateAt(uid, record.revision, serial);
      }
      if (!_current(uid, epoch)) return;
      _known = record;
      _initialized = true;
      if (record != null) status.value = CloudSyncStatus.synced;
    } finally {
      if (applying) _applying = false;
      if (changesChild && _current(uid, epoch)) contextReady.value = true;
    }
    if (record != null && _current(uid, epoch) && local.dirty) {
      _schedule(debounce);
    }
  });

  Future<void> _associateAt(
    String uid,
    int revision,
    int serial, {
    bool preserveDirty = false,
  }) async {
    _associating = true;
    try {
      await local.associate(
        uid,
        revision,
        dirty: preserveDirty || serial != _localSerial,
      );
      // Storage metadata itself awaits multiple writes. A local save in that
      // interval must not have its dirty flag cleared by the older upload.
      if (serial != _localSerial) await local.markDirty();
    } finally {
      _associating = false;
    }
  }

  Future<void> useAccountProgress() async {
    final choice = conflict.value;
    if (choice == null || _uid != choice.uid) return;
    final epoch = _epoch;
    conflict.value = null;
    status.value = CloudSyncStatus.syncing;
    _running.add(epoch);
    try {
      // Re-fetch at choice time: do not restore an outdated dialog snapshot.
      final record = await repository.fetch(
        choice.uid,
        () => _current(choice.uid, epoch),
      );
      if (!_current(choice.uid, epoch)) return;
      await _restore(choice.uid, epoch, record);
      if (record == null && _current(choice.uid, epoch)) {
        await _upload(choice.uid, epoch);
      }
      if (_current(choice.uid, epoch)) message.value = null;
    } catch (_) {
      if (_current(choice.uid, epoch)) {
        conflict.value = choice;
        status.value = CloudSyncStatus.needsAttention;
        message.value =
            "Account sync couldn't finish right now. Your device data is saved locally.";
      }
    } finally {
      _running.remove(epoch);
      if (!_current(choice.uid, epoch) && _uid != null) {
        _schedule(Duration.zero);
      }
    }
  }

  Future<void> keepDeviceProgress() async {
    final choice = conflict.value;
    if (choice == null || _uid != choice.uid) return;
    conflict.value = null;
    _paused = true;
    status.value = CloudSyncStatus.needsAttention;
    message.value =
        'Device progress stays local. Use account progress to enable sync for this account.';
  }

  void reviewConflict() {
    if (!contextReady.value) {
      _sessionStarted = false;
      _accountChanged();
      return;
    }
    _paused = false;
    _initialized = false;
    conflict.value = null;
    unawaited(syncNow());
  }

  @override
  void onClose() {
    _epoch++;
    _uid = null;
    _timer?.cancel();
    _changes?.cancel();
    _authWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
