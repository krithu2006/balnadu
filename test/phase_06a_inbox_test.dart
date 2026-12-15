import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/interactive_quiz_repository.dart';
import 'package:jain_stories_app/models/in_app_notice.dart';
import 'package:jain_stories_app/models/interactive_quiz.dart';
import 'package:jain_stories_app/services/in_app_notifications.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/fake_auth_backend.dart';

void main() {
  tearDown(Get.reset);

  test(
    'stable badges deduplicate and read state survives recreation',
    () async {
      SharedPreferences.setMockInitialValues({});
      final profiles = await Get.putAsync(() => ProfileService().init());
      final prefs = await SharedPreferences.getInstance();
      var inbox = InAppNotifications(prefs, profiles);
      final badge = inbox.prepare(NoticeKind.badge, 'first_comic')!;
      expect(await inbox.publish(badge), isTrue);
      expect(await inbox.publish(badge), isFalse);
      expect(inbox.unreadCount, 1);
      await inbox.markRead(badge.scope, badge.notice.id);
      inbox = InAppNotifications(prefs, profiles);
      expect(inbox.entries.single.id, 'badge:first_comic');
      expect(inbox.unreadCount, 0);
    },
  );

  test(
    'real rereads have distinct IDs and an outgoing event stays scoped',
    () async {
      SharedPreferences.setMockInitialValues({});
      final profiles = await Get.putAsync(() => ProfileService().init());
      final inbox = InAppNotifications(
        await SharedPreferences.getInstance(),
        profiles,
      );
      final first = inbox.prepare(NoticeKind.comic, 'bahubali')!;
      final second = inbox.prepare(NoticeKind.comic, 'bahubali')!;
      expect(first.notice.id, isNot(second.notice.id));
      await profiles.createProfile(name: 'Review child B', avatarId: 'cat');
      await inbox.publish(first);
      await inbox.publish(second);
      expect(inbox.entries, isEmpty);
      await profiles.switchProfile(first.scope.profileId);
      expect(inbox.unreadCount, 2);
      await inbox.markAllRead(first.scope);
      expect(inbox.unreadCount, 0);
    },
  );

  test(
    'same child ID in guest and signed-in workspaces remains distinct',
    () async {
      SharedPreferences.setMockInitialValues({});
      final profiles = await Get.putAsync(() => ProfileService().init());
      final auth = Get.put(AuthService(backend: FakeAuthBackend()));
      auth.resolved.value = true;
      auth.guest.value = true;
      final inbox = Get.put(
        InAppNotifications(await SharedPreferences.getInstance(), profiles),
      );
      final guest = inbox.prepare(NoticeKind.story, 'bahubali')!;
      auth.account.value = const ParentAccount(uid: 'review-account-a');
      final account = inbox.prepare(NoticeKind.story, 'bahubali')!;
      expect(account.scope.profileId, guest.scope.profileId);
      await inbox.publish(guest);
      expect(inbox.entries, isEmpty);
      await inbox.publish(account);
      expect(inbox.entries.single.id, account.notice.id);
      expect(await inbox.markAllRead(guest.scope), isFalse);
      auth.account.value = const ParentAccount(uid: 'review-account-b');
      expect(inbox.entries, isEmpty);
      auth.account.value = null;
      expect(inbox.entries.single.id, guest.notice.id);
    },
  );

  test('history retains unread first and reports overflow durably', () async {
    SharedPreferences.setMockInitialValues({});
    final profiles = await Get.putAsync(() => ProfileService().init());
    final prefs = await SharedPreferences.getInstance();
    final inbox = InAppNotifications(prefs, profiles);
    final old = inbox.prepare(NoticeKind.badge, 'first_comic')!;
    await inbox.publish(old);
    await inbox.markRead(old.scope, old.notice.id);
    for (var i = 0; i < 102; i++) {
      await inbox.publish(inbox.prepare(NoticeKind.comic, 'bahubali')!);
    }
    expect(inbox.entries, hasLength(100));
    expect(inbox.omittedUnread, 2);
    expect(inbox.unreadCount, 102);
    expect(await inbox.publish(old), isFalse);
    final restarted = InAppNotifications(prefs, profiles);
    expect(restarted.omittedUnread, 2);
    await restarted.markAllRead(old.scope);
    expect(restarted.unreadCount, 0);
  });

  test(
    'malformed data is skipped and initial catalogue discovery is silent',
    () async {
      SharedPreferences.setMockInitialValues({});
      final profiles = await Get.putAsync(() => ProfileService().init());
      final prefs = await SharedPreferences.getInstance();
      final inbox = InAppNotifications(prefs, profiles);
      final owner = inbox.scope!;
      final key = InAppNotifications.storageKey(owner);
      await prefs.setString(key, '{"version":33,"rows":"corrupt"}');
      expect(inbox.entries, isEmpty);
      await inbox.checkBundledStories();
      expect(inbox.unreadCount, 0);
      expect(prefs.getString(key), '{"version":33,"rows":"corrupt"}');
      await prefs.setString(
        key,
        jsonEncode({
          'version': 1,
          'bundled': ['bahubali'],
          'rows': [
            {'kind': '/settings'},
          ],
        }),
      );
      final restarted = InAppNotifications(prefs, profiles);
      await restarted.checkBundledStories();
      expect(restarted.entries, isNotEmpty);
      expect(
        restarted.entries.every(
          (item) =>
              item.kind == NoticeKind.newStory && item.subject != 'bahubali',
        ),
        isTrue,
      );
      final count = restarted.unreadCount;
      await restarted.checkBundledStories();
      expect(restarted.unreadCount, count);
    },
  );

  test('a locked parent session cannot change the banner preference', () async {
    SharedPreferences.setMockInitialValues({});
    final profiles = await Get.putAsync(() => ProfileService().init());
    final parent = await Get.putAsync(() => ParentService().init());
    final inbox = Get.put(
      InAppNotifications(await SharedPreferences.getInstance(), profiles),
    );
    await parent.setPin('2468');
    await parent.setPinLockEnabled(true);
    parent.endDashboardSession();
    expect(await inbox.setBannersEnabled(false), isFalse);
    expect(inbox.bannersEnabled, isTrue);
    expect(await parent.verifyPin('2468'), isTrue);
    expect(await inbox.setBannersEnabled(false), isTrue);
    expect(inbox.bannersEnabled, isFalse);
    final item = inbox.prepare(NoticeKind.story, 'bahubali')!;
    inbox.attachBannerHost(Object());
    await inbox.publish(item, showBanner: true);
    expect(inbox.unreadCount, 1);
    expect(inbox.banner, isNull);
  });

  test(
    'committed quiz variants, evolution and rereads write without hydration replay',
    () async {
      SharedPreferences.setMockInitialValues({});
      final profiles = await Get.putAsync(() => ProfileService().init());
      final inbox = Get.put(
        InAppNotifications(await SharedPreferences.getInstance(), profiles),
      );
      final progress = await Get.putAsync(() => ProgressService().init());
      for (var i = 0; i < 2; i++) {
        progress.finishStoryReading('bahubali');
        progress.recordComicCompleted(storyId: 'bahubali');
      }
      for (final kind in [
        QuizVariant.story,
        QuizVariant.comic,
        QuizVariant.comic,
      ]) {
        progress.recordQuizResult(
          storyId: 'bhaktamara_stotra',
          storyTitle: 'Review',
          score: 100,
          total: 100,
          quizId: quizVariantId('bhaktamara_stotra', kind),
        );
      }
      progress.recordQuizResult(
        storyId: 'bahubali',
        storyTitle: 'Review',
        score: 80,
        total: 100,
      );
      await pumpEventQueue();
      expect(
        inbox.entries.where((notice) => notice.kind == NoticeKind.story),
        hasLength(2),
      );
      expect(
        inbox.entries.where((notice) => notice.kind == NoticeKind.comic),
        hasLength(2),
      );
      expect(
        inbox.entries.where((notice) => notice.kind == NoticeKind.quizComic),
        hasLength(1),
      );
      expect(
        inbox.entries.where((notice) => notice.kind == NoticeKind.quizStory),
        hasLength(2),
      );
      expect(
        inbox.entries.where((notice) => notice.kind == NoticeKind.avatar),
        hasLength(1),
      );
      expect(
        inbox.entries.where((notice) => notice.id == 'badge:first_comic'),
        hasLength(1),
      );
      final count = inbox.unreadCount;
      await progress.reloadFromStorage();
      await pumpEventQueue();
      expect(inbox.unreadCount, count);
    },
  );
}
