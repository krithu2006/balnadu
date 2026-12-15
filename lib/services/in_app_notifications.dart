import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/badges.dart';
import '../data/sample_stories.dart';
import '../data/retired_story_history.dart';
import '../models/avatar_family.dart';
import '../models/in_app_notice.dart';
import 'auth_service.dart';
import 'cloud_sync_service.dart';
import 'local_mutation_lock.dart';
import 'parent_service.dart';
import 'profile_service.dart';

class PreparedNotice {
  const PreparedNotice._(this.scope, this.notice);
  final NoticeScope scope;
  final InAppNotice notice;
}

typedef NoticeContext = ({NoticeScope scope, int epoch});

/// Device-local inbox. Keys are independent of the working progress workspace
/// and are outside its sync, import and export allowlists.
class InAppNotifications extends GetxService {
  InAppNotifications(this._prefs, this._profiles);

  static const retention = 100;
  static const _bannerQueueLimit = 3;
  static const _keyPrefix = 'in_app_inbox_v1';
  final SharedPreferences _prefs;
  final ProfileService _profiles;
  final _random = Random.secure();
  final _revision = 0.obs;
  final _epoch = 0.obs;
  final _banner = Rxn<PreparedNotice>();
  final _waiting = <PreparedNotice>[];
  final _offered = <String>{};
  NoticeScope? _watchedScope;
  NoticeScope? _cachedScope;
  _InboxData? _cached;
  Object? _host;
  Worker? _contextWorker;
  Worker? _quietWorker;

  static InAppNotifications? get maybe => Get.isRegistered<InAppNotifications>()
      ? Get.find<InAppNotifications>()
      : null;

  AuthService? get _auth =>
      Get.isRegistered<AuthService>() ? Get.find<AuthService>() : null;
  CloudSyncService? get _cloud => Get.isRegistered<CloudSyncService>()
      ? Get.find<CloudSyncService>()
      : null;
  ParentService? get _parent =>
      Get.isRegistered<ParentService>() ? Get.find<ParentService>() : null;

  NoticeScope? get scope {
    final auth = _auth;
    if ((auth != null && !auth.canEnter) ||
        _cloud?.contextReady.value == false) {
      return null;
    }
    final account = auth?.account.value;
    final uid = account?.uid;
    if (account != null && (uid == null || uid.isEmpty)) return null;
    final profileId = _profiles.activeProfileId.value;
    return profileId.isEmpty ? null : (accountId: uid, profileId: profileId);
  }

  NoticeContext? get contextStamp {
    final current = scope;
    final epoch = _epoch.value;
    return current == null ? null : (scope: current, epoch: epoch);
  }

  bool get navigationAllowed =>
      scope != null && _parent?.quietHoursActive.value != true;

  @override
  void onInit() {
    super.onInit();
    final auth = _auth;
    final cloud = _cloud;
    final parent = _parent;
    _watchedScope = scope;
    _contextWorker = everAll(
      [
        _profiles.activeProfileId,
        if (auth != null) ...[
          auth.account,
          auth.resolved,
          auth.guest,
          auth.signInAgainRequired,
        ],
        if (cloud != null) cloud.contextReady,
      ],
      (_) {
        final current = scope;
        if (_watchedScope == current) return;
        _watchedScope = current;
        _epoch.value++;
        _clearBanners();
        _offered.clear();
        _cachedScope = null;
        _cached = null;
      },
    );
    if (parent != null) {
      _quietWorker = ever<bool>(parent.quietHoursActive, (quiet) {
        if (quiet) _clearBanners();
      });
    }
  }

  @override
  void onClose() {
    _contextWorker?.dispose();
    _quietWorker?.dispose();
    _host = null;
    _clearBanners();
    super.onClose();
  }

  static String storageKey(NoticeScope scope) {
    final account = scope.accountId;
    final workspace = account == null ? 'guest' : 'account.${_escape(account)}';
    return '$_keyPrefix.$workspace.${_escape(scope.profileId)}';
  }

  static String _escape(String value) => base64Url.encode(utf8.encode(value));

  _InboxData get _activeData {
    _revision.value;
    final current = scope;
    if (current == null) return _InboxData();
    if (_cachedScope != current || _cached == null) {
      _cachedScope = current;
      _cached = _read(current);
    }
    return _cached!;
  }

  List<InAppNotice> get entries =>
      List.unmodifiable(_activeData.entries.where(_visible));
  int get omittedUnread => _activeData.omittedUnread;
  int get unreadCount {
    final data = _activeData;
    return data.omittedUnread +
        data.entries
            .where((notice) => notice.unread && _visible(notice))
            .length;
  }

  static bool _visible(InAppNotice notice) => !isRetiredStory(notice.subject);

  bool get bannersEnabled => _activeData.bannersEnabled;

  PreparedNotice? get banner {
    final item = _banner.value;
    return item?.scope == scope && navigationAllowed && bannersEnabled
        ? item
        : null;
  }

  PreparedNotice? prepare(NoticeKind kind, String subject) {
    final current = scope;
    if (current == null || !_validNewSubject(kind, subject)) return null;
    return PreparedNotice._(current, _newNotice(kind, subject));
  }

  InAppNotice _newNotice(NoticeKind kind, String subject) {
    final suffix = kind.unique
        ? subject
        : List.generate(
            16,
            (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join();
    return InAppNotice(
      id: '${kind.name}:$suffix',
      kind: kind,
      subject: subject,
      createdAt: DateTime.now().toUtc(),
    );
  }

  static bool _validNewSubject(NoticeKind kind, String subject) =>
      InAppNotice.validSubject(subject) &&
      switch (kind) {
        NoticeKind.badge => allBadges.any((badge) => badge.id == subject),
        NoticeKind.avatar => AvatarStage.values.any(
          (stage) => stage.name == subject,
        ),
        _ => allStories().any((story) => story.id == subject),
      };

  Future<bool> publish(PreparedNotice item, {bool showBanner = false}) async {
    final added = await LocalMutationLock.run(() async {
      final data = _read(item.scope);
      if (!data.add(item.notice)) return false;
      return _save(item.scope, data);
    });
    if (added && showBanner) offerBanner(item);
    return added;
  }

  /// Captures ownership before asynchronous progress persistence. A failed
  /// progress write never produces a success notice.
  Future<void> publishAfter(PreparedNotice? item, Future<bool> commit) async {
    if (item == null) return;
    try {
      if (await commit) await publish(item);
    } catch (_) {
      if (kDebugMode) debugPrint('In-app notification write failed');
    }
  }

  Future<bool> markRead(
    NoticeScope owner,
    String id, {
    bool acceptAlreadyRead = false,
  }) => LocalMutationLock.run(() async {
    if (scope != owner || !navigationAllowed) return false;
    final data = _read(owner);
    final index = data.entries.indexWhere((notice) => notice.id == id);
    if (index < 0) return false;
    if (!data.entries[index].unread) return acceptAlreadyRead;
    data.entries[index] = data.entries[index].markRead(DateTime.now());
    return _save(owner, data);
  });

  Future<bool> markAllRead(NoticeScope owner) => LocalMutationLock.run(
    () async {
      if (scope != owner || !navigationAllowed) return false;
      final data = _read(owner);
      if (data.omittedUnread == 0 &&
          !data.entries.any((notice) => notice.unread)) {
        return false;
      }
      final now = DateTime.now();
      data.omittedUnread = 0;
      data.entries = [for (final notice in data.entries) notice.markRead(now)];
      return _save(owner, data);
    },
  );

  Future<bool> setBannersEnabled(bool enabled) async {
    final owner = scope;
    final parent = _parent;
    if (owner == null || parent == null || !parent.canManage) return false;
    final stillAuthorized = parent.captureTarget();
    final saved = await LocalMutationLock.run(() async {
      if (scope != owner || !stillAuthorized() || !parent.canManage) {
        return false;
      }
      final data = _read(owner);
      if (data.bannersEnabled == enabled) return false;
      data.bannersEnabled = enabled;
      return _save(owner, data);
    });
    if (saved && !enabled && scope == owner) _clearBanners();
    return saved;
  }

  /// Home primes the current catalogue silently on a first visit. A future
  /// bundled addition gets a stable per-child ID, independently of OS permission.
  Future<void> checkBundledStories() async {
    final owner = scope;
    if (owner == null) return;
    final additions = await LocalMutationLock.run(() async {
      if (scope != owner) return <InAppNotice>[];
      final ids = allStories().map((story) => story.id).toSet();
      final data = _read(owner);
      final seen = data.bundledIds;
      if (seen != null && seen.containsAll(ids)) return <InAppNotice>[];
      final notices = <InAppNotice>[];
      if (seen != null && seen.isNotEmpty) {
        for (final id in ids.difference(seen)) {
          final notice = _newNotice(NoticeKind.newStory, id);
          if (data.add(notice)) notices.add(notice);
        }
      }
      data.bundledIds = {...?seen, ...ids};
      return await _save(owner, data) ? notices : <InAppNotice>[];
    });
    for (final notice in additions) {
      offerBanner(PreparedNotice._(owner, notice));
    }
  }

  void attachBannerHost(Object host) => _host = host;

  void detachBannerHost(Object host) {
    if (!identical(_host, host)) return;
    _host = null;
    _clearBanners();
  }

  void offerBanner(PreparedNotice item) {
    if (_host == null ||
        !navigationAllowed ||
        !bannersEnabled ||
        scope != item.scope ||
        !_activeData.entries.any(
          (row) => row.id == item.notice.id && row.unread,
        )) {
      return;
    }
    final id = item.notice.id;
    if (_offered.contains(id) ||
        (_banner.value != null && _waiting.length >= _bannerQueueLimit)) {
      return;
    }
    _offered.add(id);
    if (_offered.length > retention) _offered.remove(_offered.first);
    if (_banner.value == null) {
      _banner.value = item;
    } else {
      _waiting.add(item);
    }
  }

  void dismissBanner(PreparedNotice item) {
    if (!identical(_banner.value, item)) return;
    while (_waiting.isNotEmpty &&
        _host != null &&
        navigationAllowed &&
        bannersEnabled) {
      final next = _waiting.removeAt(0);
      if (next.scope == scope &&
          _activeData.entries.any(
            (row) => row.id == next.notice.id && row.unread,
          )) {
        _banner.value = next;
        return;
      }
    }
    _clearBanners();
  }

  void _clearBanners() {
    _waiting.clear();
    _banner.value = null;
  }

  _InboxData _read(NoticeScope owner) {
    final raw = _prefs.get(storageKey(owner));
    if (raw is! String || raw.length > 512000) return _InboxData();
    try {
      return _InboxData.decode(jsonDecode(raw));
    } on FormatException {
      return _InboxData();
    }
  }

  Future<bool> _save(NoticeScope owner, _InboxData data) async {
    final key = storageKey(owner);
    final before = _prefs.get(key);
    // Keep records from a newer installation intact if the app was downgraded.
    if (before is String && before.length <= 512000) {
      try {
        if (jsonDecode(before) case {
          'version': final int version,
        } when version > 1) {
          return false;
        }
      } on FormatException {
        // Malformed v1 payloads can be replaced by a valid next write.
      }
    }
    try {
      if (await _prefs.setString(key, jsonEncode(data.toJson()))) {
        if (_cachedScope == owner) _cached = data;
        if (scope == owner) _revision.value++;
        return true;
      }
    } catch (_) {
      // SharedPreferences is optimistic. Revert its cache on a failed write.
    }
    try {
      if (before is String) {
        await _prefs.setString(key, before);
      } else {
        await _prefs.remove(key);
      }
    } catch (_) {
      if (kDebugMode) debugPrint('Could not restore inbox cache');
    }
    return false;
  }
}

class _InboxData {
  List<InAppNotice> entries = [];
  final Set<String> uniqueIds = {};
  Set<String>? bundledIds;
  bool bannersEnabled = true;
  int omittedUnread = 0;

  static _InboxData decode(Object? raw) {
    final data = _InboxData();
    if (raw is! Map || raw['version'] != 1) return data;
    if (raw['rows'] case final List rows) {
      final seen = <String>{};
      data.entries = [
        for (final row in rows.take(InAppNotifications.retention))
          if (InAppNotice.decode(row) case final notice?)
            if (seen.add(notice.id)) notice,
      ];
    }
    if (raw['unique'] case final List keys) {
      data.uniqueIds.addAll(
        keys
            .whereType<String>()
            .where(
              (id) =>
                  id.length <= 90 &&
                  NoticeKind.values.any(
                    (kind) => kind.unique && id.startsWith('${kind.name}:'),
                  ),
            )
            .take(2048),
      );
    }
    if (raw['bundled'] case final List values) {
      data.bundledIds = values
          .whereType<String>()
          .where(InAppNotice.validSubject)
          .take(2048)
          .toSet();
    }
    if (raw['banners'] == false) data.bannersEnabled = false;
    if (raw['omitted'] case final int count when count >= 0) {
      data.omittedUnread = min(count, 1000000);
    }
    return data;
  }

  bool add(InAppNotice notice) {
    if (uniqueIds.contains(notice.id) ||
        entries.any((item) => item.id == notice.id)) {
      return false;
    }
    if (notice.kind.unique) {
      uniqueIds.add(notice.id);
    }
    final index = entries.indexWhere(
      (item) => item.createdAt.isBefore(notice.createdAt),
    );
    entries.insert(index == -1 ? entries.length : index, notice);
    if (entries.length > InAppNotifications.retention) {
      final oldestRead = entries.lastIndexWhere((item) => !item.unread);
      if (oldestRead >= 0) {
        entries.removeAt(oldestRead);
      } else {
        entries.removeLast();
        omittedUnread = min(1000000, omittedUnread + 1);
      }
    }
    return true;
  }

  Map<String, Object?> toJson() => {
    'version': 1,
    'rows': entries.map((notice) => notice.toJson()).toList(),
    'unique': uniqueIds.toList(),
    'bundled': bundledIds?.toList(),
    'banners': bannersEnabled,
    'omitted': omittedUnread,
  };
}
