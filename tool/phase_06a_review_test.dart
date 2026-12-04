import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/in_app_notice.dart';
import 'package:jain_stories_app/screens/notification_centre_screen.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';

import '../test/phase_06a_notifications_ui_test.dart'
    show frames, key, mount, openCentre;
import 'comic_floating_review_test.dart' show loadFonts;
import 'home_all_stories_spring_review_test.dart' show waitAssets;
import 'phase_03a_reader_review_test.dart' show capture, root;

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final fixture in [
    'history',
    'badge',
    'switch',
    'kannada-dark',
    'hindi-reduced',
  ]) {
    testWidgets('Phase 6A production $fixture capture', (tester) async {
      final boundary = GlobalKey();
      final dark = fixture == 'kannada-dark';
      final reduced = fixture == 'hindi-reduced';
      final inbox = await mount(
        tester,
        boundary: boundary,
        dark: dark,
        accessibleNavigation: reduced,
        code: dark
            ? 'kn'
            : reduced
            ? 'hi'
            : 'en',
        width: reduced ? 320 : 390,
        scale: reduced ? 1.65 : 1,
      );
      Future<void> image(String name) =>
          capture(tester, boundary, 'screenshots/$name.png');
      Future<void> replay(
        String name,
        int count,
        int ms, {
        int start = 0,
      }) async {
        for (var index = 0; index < count; index++) {
          await tester.pump(Duration(milliseconds: ms));
          await capture(
            tester,
            boundary,
            'frames/$name/${(start + index).toString().padLeft(2, '0')}.png',
          );
        }
      }

      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 90)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }

      if (fixture == 'badge') {
        Get.find<ProgressService>().recordComicCompleted(storyId: 'bahubali');
        await frames(tester, 900);
        expect(find.byType(Dialog), findsOneWidget);
        expect(key('inbox_banner'), findsNothing);
        await tester.tap(find.text('Close').hitTestable().last);
        await replay('banner-entrance', 8, 55);
        expect(key('inbox_banner'), findsOneWidget);
        await replay('banner-entrance', 1, 330, start: 8);
        await image('badge-banner');
        await replay('banner-dismissal', 1, 0);
        await tester.tap(key('inbox_banner_close'));
        await replay('banner-dismissal', 6, 44, start: 1);
        expect(key('inbox_banner'), findsNothing);
        await openCentre(tester);
        await image('comic-completion-notice');
      } else if (fixture == 'history') {
        await waitAssets(tester);
        await tester.pumpAndSettle();
        await image('home');
        await openCentre(tester);
        expect(find.text('You’re all caught up'), findsOneWidget);
        await image('centre-empty');
        await tester.tap(key('inbox_back'));
        await tester.pumpAndSettle();
        final comic = inbox.prepare(NoticeKind.comic, 'shravanabelagola')!;
        final story = inbox.prepare(NoticeKind.story, 'bahubali')!;
        await inbox.publish(comic);
        await inbox.publish(story);
        await tester.tap(key('home_utility_menu_button'));
        await frames(tester, 550);
        await image('home-entry');
        await replay('centre-opening', 1, 0);
        await tester.tap(key('home_menu_notifications'));
        await replay('centre-opening', 14, 58, start: 1);
        expect(find.byType(NotificationCentreScreen), findsOneWidget);
        await tester.pumpAndSettle();
        await image('centre-unread');
        await replay('mark-read', 1, 0);
        await tester.tap(key('inbox_read_${story.notice.id}'));
        await replay('mark-read', 3, 56, start: 1);
        await image('centre-read');
        await tester.tap(key('inbox_mark_all'));
        await replay('mark-read', 4, 56, start: 4);
        await image('centre-all-read');
        await replay('destination', 1, 0);
        await tester.tap(key('inbox_open_${story.notice.id}'));
        await replay('destination', 8, 55, start: 1);
        await frames(tester, 350);
        await image('story-destination');
      } else if (fixture == 'switch') {
        final profiles = Get.find<ProfileService>();
        final first = profiles.activeProfileId.value;
        await profiles.createProfile(
          name: 'Review Child B',
          avatarId: 'rabbit',
        );
        await inbox.publish(
          inbox.prepare(NoticeKind.comic, 'shravanabelagola')!,
        );
        await profiles.switchProfile(first);
        await inbox.publish(inbox.prepare(NoticeKind.story, 'bahubali')!);
        await frames(tester);
        await openCentre(tester);
        await image('profile-a');
        await tester.tap(key('inbox_back'));
        await frames(tester, 500);
        await tester.tap(key('home_utility_menu_button'));
        await frames(tester, 500);
        await tester.tap(key('home_menu_switchChild'));
        await frames(tester, 700);
        await replay('profile-switch', 1, 0);
        await tester.tap(find.text('Review Child B').hitTestable().first);
        await replay('profile-switch', 5, 65, start: 1);
        await openCentre(tester);
        await replay('profile-switch', 1, 0, start: 6);
        await image('profile-b');
        expect(inbox.entries.single.kind, NoticeKind.comic);
      } else {
        final notice = inbox.prepare(NoticeKind.story, 'parshvanath')!;
        if (reduced) await replay('reduced-motion', 1, 0);
        await inbox.publish(notice, showBanner: reduced);
        if (reduced) {
          await replay('reduced-motion', 2, 0, start: 1);
          expect(key('inbox_banner'), findsOneWidget);
          await image('reduced-motion-banner');
          await tester.tap(key('inbox_banner_close'));
          await replay('reduced-motion', 2, 0, start: 3);
        }
        await openCentre(tester);
        await image(fixture);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
