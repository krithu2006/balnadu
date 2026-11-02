import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/profile_switcher_sheet.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/profile_liquid_glass_review_test.dart' show mount;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  const profileSizes = [
    (320.0, 568.0),
    (360.0, 740.0),
    (390.0, 844.0),
    (412.0, 915.0),
    (600.0, 960.0),
    (800.0, 600.0),
    (1024.0, 768.0),
  ];
  for (final (width, height) in profileSizes) {
    testWidgets('Profile dialogs fit ${width.toInt()}x${height.toInt()}', (
      tester,
    ) async {
      await mount(
        tester,
        GlobalKey(),
        const ProfileTab(),
        dark: false,
        width: width,
        height: height,
      );
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.byTooltip('View All'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byTooltip('View All'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('profile-glass-dialog')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(ProfileTab))).pop();
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('words_learned_title'.tr).first,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('words_learned_title'.tr).first);
      await tester.pumpAndSettle();
      expect(find.text('words_learned_title'.tr), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (width, height) in [
    (320.0, 568.0),
    (800.0, 600.0),
    (1024.0, 768.0),
  ]) {
    testWidgets(
      'Create Profile scrolls on ${width.toInt()}x${height.toInt()}',
      (tester) async {
        await mount(
          tester,
          GlobalKey(),
          const ProfileTab(),
          dark: false,
          width: width,
          height: height,
        );
        showProfileSwitcherSheet(tester.element(find.byType(ProfileTab)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('profile_add_new'.tr));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('profile_create_glass')),
          findsOneWidget,
        );

        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final scrollFinder = find.ancestor(
          of: find.byKey(const ValueKey('profile_create_glass')),
          matching: find.byType(Scrollable),
        );
        final position = tester.state<ScrollableState>(scrollFinder).position;
        expect(position.maxScrollExtent, greaterThanOrEqualTo(0));
        await tester.dragFrom(
          tester.getRect(scrollFinder).center,
          const Offset(0, -500),
        );
        await tester.pumpAndSettle();
        final action = tester.getRect(find.text('profile_create_action'.tr));
        expect(action.center.dy, inInclusiveRange(0, height));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final (width, height) in [
    (320.0, 568.0),
    (600.0, 960.0),
    (1024.0, 768.0),
  ]) {
    testWidgets('Avatar and Family fit ${width.toInt()}x${height.toInt()}', (
      tester,
    ) async {
      await mount(
        tester,
        GlobalKey(),
        const MyAvatarScreen(),
        dark: false,
        width: width,
        height: height,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(
        find.byKey(const ValueKey('collection-cat')).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await mount(
        tester,
        GlobalKey(),
        const FamilyDashboardScreen(),
        dark: false,
        width: width,
        height: height,
      );
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(FloatingPageScrollView).first,
        const Offset(0, -550),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final palette in AppColorTheme.values) {
    testWidgets('${palette.name} Profile glass supports dark appearance', (
      tester,
    ) async {
      await mount(
        tester,
        GlobalKey(),
        const ProfileTab(),
        dark: true,
        width: 390,
        height: 844,
        colorTheme: palette,
      );
      expect(tester.takeException(), isNull);
      showProfileSwitcherSheet(tester.element(find.byType(ProfileTab)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in LanguageService.supported) {
    testWidgets('${locale.languageCode} long name and large type on phone', (
      tester,
    ) async {
      await mount(
        tester,
        GlobalKey(),
        const ProfileTab(),
        dark: false,
        width: 320,
        height: 568,
        textScale: 1.4,
        locale: locale,
      );
      Get.find<ProgressService>().setChildName(
        'Saanvi Mahavira Jain-Deshpande',
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      showProfileSwitcherSheet(tester.element(find.byType(ProfileTab)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('profile_add_new'.tr));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('reduced motion keeps Profile controls operable', (tester) async {
    await mount(
      tester,
      GlobalKey(),
      const ProfileTab(),
      dark: false,
      width: 390,
      height: 844,
      reducedMotion: true,
    );
    await tester.scrollUntilVisible(
      find.byTooltip('View All'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('View All'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
