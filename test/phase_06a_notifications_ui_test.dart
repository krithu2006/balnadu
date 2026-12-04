import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/in_app_notice.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/notification_centre_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/services/in_app_notifications.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> frames(WidgetTester tester, [int ms = 400]) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump();
}

Future<InAppNotifications> mount(
  WidgetTester tester, {
  bool disabledAnimations = false,
  bool accessibleNavigation = false,
  String code = 'en',
  bool dark = false,
  double scale = 1,
  double width = 390,
  GlobalKey? boundary,
  Future<void> Function(InAppNotifications inbox, SharedPreferences prefs)?
  seed,
}) async {
  final theme = await initialize();
  final prefs = await SharedPreferences.getInstance();
  final inbox = Get.put(InAppNotifications(prefs, Get.find<ProfileService>()));
  await seed?.call(inbox, prefs);
  final locale = Locale(code);
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    GetMaterialApp(
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: const Locale('en'),
      theme: AppTheme.forLocale(locale, theme.activePalette),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disabledAnimations,
          accessibleNavigation: accessibleNavigation,
          textScaler: TextScaler.linear(scale),
        ),
        child: RepaintBoundary(key: boundary, child: child!),
      ),
      home: HomeScreen(),
    ),
  );
  await frames(tester);
  return inbox;
}

Future<void> openCentre(WidgetTester tester) async {
  await tester.tap(key('home_utility_menu_button'));
  await frames(tester, 500);
  await tester.ensureVisible(key('home_menu_notifications'));
  await tester.tap(key('home_menu_notifications'));
  await frames(tester, 550);
  await frames(tester, 400);
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets(
    'menu count opens real history; read actions and rapid routing commit once',
    (tester) async {
      final inbox = await mount(tester);
      final story = inbox.prepare(NoticeKind.story, 'bahubali')!;
      final comic = inbox.prepare(NoticeKind.comic, 'shravanabelagola')!;
      await inbox.publish(story);
      await inbox.publish(comic);
      final triggerBefore = tester.getRect(key('home_utility_menu_button'));
      await openCentre(tester);
      expect(find.byType(NotificationCentreScreen), findsOneWidget);
      expect(find.text('2 unread'), findsOneWidget);
      await tester.tap(key('inbox_read_${comic.notice.id}'));
      await frames(tester);
      expect(find.text('1 unread'), findsOneWidget);
      await tester.tap(key('inbox_mark_all'));
      await frames(tester);
      expect(find.text('0 unread'), findsOneWidget);
      final row = key('inbox_open_${story.notice.id}');
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.tap(row, warnIfMissed: false);
      await frames(tester);
      expect(find.byType(BahubaliDetailScreen), findsOneWidget);
      expect(inbox.unreadCount, 0);
      Get.back<void>();
      await frames(tester);
      expect(find.byType(NotificationCentreScreen), findsOneWidget);
      await tester.tap(key('inbox_back').hitTestable());
      await tester.pumpAndSettle();
      expect(tester.getRect(key('home_utility_menu_button')), triggerBefore);
    },
  );

  testWidgets('badge reveal saves one entry; Home banner follows dismissal', (
    tester,
  ) async {
    final inbox = await mount(tester);
    final progress = Get.find<ProgressService>();
    progress.recordComicCompleted();
    await frames(tester, 900);
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      inbox.entries.where((item) => item.id == 'badge:first_comic'),
      hasLength(1),
    );
    expect(key('inbox_banner'), findsNothing);
    await tester.tap(find.text('Close').hitTestable().last);
    await frames(tester, 500);
    await frames(tester, 350);
    expect(key('inbox_banner'), findsOneWidget);
    await tester.tap(key('inbox_banner_close'));
    await frames(tester, 250);
    expect(key('inbox_banner'), findsNothing);
    expect(inbox.unreadCount, 1);
    await openCentre(tester);
    await tester.tap(key('inbox_open_badge:first_comic'));
    await frames(tester, 600);
    expect(key('badge_detail_glass'), findsOneWidget);
    expect(inbox.unreadCount, 0);
    await Get.find<ProfileService>().createProfile(
      name: 'Review badge scope',
      avatarId: 'cat',
    );
    await frames(tester, 500);
    expect(key('badge_detail_glass'), findsNothing);
    expect(find.byType(NotificationCentreScreen), findsNothing);
  });

  testWidgets(
    'queue deduplicates and a child switch cancels an entering banner',
    (tester) async {
      final inbox = await mount(tester);
      final first = inbox.prepare(NoticeKind.story, 'bahubali')!;
      final next = inbox.prepare(NoticeKind.comic, 'bahubali')!;
      await inbox.publish(first, showBanner: true);
      await inbox.publish(next, showBanner: true);
      inbox.offerBanner(first);
      await frames(tester, 80);
      expect(key('inbox_banner'), findsOneWidget);
      await tester.tap(key('inbox_banner_close'));
      await frames(tester, 240);
      expect(inbox.banner?.notice.id, next.notice.id);
      await Get.find<ProfileService>().createProfile(
        name: 'Synthetic second child',
        avatarId: 'cat',
      );
      await frames(tester, 350);
      expect(key('inbox_banner'), findsNothing);
      expect(inbox.unreadCount, 0);
      await Get.find<ProfileService>().switchProfile(first.scope.profileId);
      await frames(tester);
      expect(inbox.unreadCount, 2);
      expect(key('inbox_banner'), findsNothing);
    },
  );

  testWidgets(
    'quiet hours retain history and close notification destinations',
    (tester) async {
      final inbox = await mount(tester);
      final first = inbox.prepare(NoticeKind.story, 'bahubali')!;
      await inbox.publish(first);
      await openCentre(tester);
      await tester.tap(key('inbox_open_${first.notice.id}'));
      await frames(tester);
      expect(find.byType(BahubaliDetailScreen), findsOneWidget);
      final parent = Get.find<ParentService>();
      parent.quietHoursActive.value = true;
      final next = inbox.prepare(NoticeKind.comic, 'bahubali')!;
      await inbox.publish(next, showBanner: true);
      await frames(tester);
      expect(find.byType(BahubaliDetailScreen), findsNothing);
      expect(find.byType(NotificationCentreScreen), findsNothing);
      expect(key('inbox_banner'), findsNothing);
      expect(inbox.unreadCount, 1);
      parent.quietHoursActive.value = false;
      await frames(tester, 500);
      expect(key('inbox_banner'), findsNothing);
    },
  );

  for (final (code, title, body, dark, accessible) in [
    ('kn', 'ಸೂಚನೆಗಳು', 'ಕಥೆ ಪೂರ್ಣಗೊಂಡಿದೆ', true, false),
    ('hi', 'सूचनाएँ', 'कहानी पूरी हुई', false, true),
  ]) {
    testWidgets(
      '$code 320dp large text and reduced motion with an outdated target',
      (tester) async {
        final inbox = await mount(
          tester,
          code: code,
          dark: dark,
          accessibleNavigation: accessible,
          disabledAnimations: !accessible,
          scale: 1.65,
          width: 320,
          seed: (inbox, prefs) async {
            final item = inbox.prepare(NoticeKind.story, 'bahubali')!.notice;
            await prefs.setString(
              InAppNotifications.storageKey(inbox.scope!),
              jsonEncode({
                'version': 1,
                'rows': [
                  {...item.toJson(), 'subject': 'removed_story'},
                ],
              }),
            );
          },
        );
        final story = inbox.prepare(NoticeKind.story, 'bahubali')!;
        await inbox.publish(story, showBanner: true);
        await frames(tester, 0);
        expect(
          tester
              .widget<FadeTransition>(
                find
                    .ancestor(
                      of: key('inbox_banner'),
                      matching: find.byType(FadeTransition),
                    )
                    .first,
              )
              .opacity
              .value,
          1,
        );
        await tester.tap(key('inbox_banner_close'));
        await frames(tester, 0);
        expect(key('inbox_banner'), findsNothing);
        await openCentre(tester);
        expect(find.text(title), findsOneWidget);
        expect(find.text(body), findsWidgets);
        expect(find.text('inbox_unavailable'.tr), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
