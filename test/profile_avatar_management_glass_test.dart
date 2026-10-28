import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/models/avatar_family.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/widgets/profile_switcher_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Get.testMode = true;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppColors.palette = AppPalette.light;
  });
  tearDown(() {
    Get.reset();
    AppColors.palette = AppPalette.light;
  });

  Future<ProfileService> profiles() =>
      Get.putAsync(() => ProfileService().init());

  Widget app(Widget home) => GetMaterialApp(
    translations: AppTranslations(),
    locale: const Locale('en', 'US'),
    theme: AppTheme.forLocale(const Locale('en', 'US'), AppPalette.light),
    home: home,
  );

  testWidgets('avatar glass keeps locked choices and category selection', (
    tester,
  ) async {
    await profiles();
    final progress = await Get.putAsync(() => ProgressService().init());
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(app(const MyAvatarScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('avatar_growth_glass')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar_stage_curious')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar_stage_growing')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar_stage_wise')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar_upload_glass')), findsOneWidget);
    expect(
      tester
          .widget<GlassSurface>(
            find.byKey(const ValueKey('avatar_growth_glass')),
          )
          .blurSigma,
      0,
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('collection-deer')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('collection-deer')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('collection-deer')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('avatar_locked_glass')), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    final lockedRect = tester.getRect(
      find.byKey(const ValueKey('profile-glass-dialog')),
    );
    expect(lockedRect.top, greaterThan(20));
    expect(lockedRect.bottom, lessThan(680));
    expect((lockedRect.center.dy - 350).abs(), lessThan(2));
    expect(
      tester
          .widget<GlassSurface>(
            find.byKey(const ValueKey('profile-glass-dialog')),
          )
          .blurSigma,
      greaterThan(0),
    );
    expect(progress.avatarFamily, AvatarFamily.cat);
    await tester.tap(find.text('avatar_got_it'.tr));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 650));
    await tester.pumpAndSettle();
    await tester.tap(find.text('avatar_category_nature'.tr).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('collection-lotus')), findsOneWidget);
    expect(find.byKey(const ValueKey('collection-cat')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('collection-lotus')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('collection-lotus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('collection-lotus')));
    await tester.pumpAndSettle();
    expect(progress.avatarFamily, AvatarFamily.lotus);
    expect(tester.takeException(), isNull);
  });

  testWidgets('glass profile dialog keeps validation, choice and switching', (
    tester,
  ) async {
    final service = await profiles();
    final firstId = service.activeProfileId.value;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showProfileSwitcherSheet(context),
              child: const Text('Open switcher'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open switcher'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile_switcher_glass')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey('profile_choice_glass_$firstId')),
      findsOneWidget,
    );
    await tester.tap(find.text('profile_add_new'.tr));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile_create_glass')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar-family-cat')), findsOneWidget);

    await tester.ensureVisible(find.text('profile_create_action'.tr));
    await tester.pumpAndSettle();
    final scrollFinder = find.ancestor(
      of: find.byKey(const ValueKey('profile_create_glass')),
      matching: find.byType(Scrollable),
    );
    await tester.tap(find.text('profile_create_action'.tr));
    await tester.pumpAndSettle();
    expect(service.profiles.length, 1);
    expect(find.byKey(const ValueKey('profile_create_glass')), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('avatar-family-rabbit')),
    );
    await tester.tap(find.byKey(const ValueKey('avatar-family-rabbit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Test Child');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    tester
        .state<ScrollableState>(scrollFinder)
        .position
        .jumpTo(
          tester.state<ScrollableState>(scrollFinder).position.maxScrollExtent,
        );
    await tester.pumpAndSettle();
    await tester.tap(find.text('profile_create_action'.tr));
    await tester.pumpAndSettle();
    expect(service.profiles.length, 2);
    expect(service.activeProfile.name, 'Test Child');
    expect(service.activeProfile.avatarId, AvatarFamily.rabbit.name);
    expect(find.byKey(const ValueKey('profile_create_glass')), findsNothing);

    await tester.tap(find.text('Open switcher'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('profile_choice_glass_$firstId')));
    await tester.pumpAndSettle();
    expect(service.activeProfileId.value, firstId);
    expect(find.byKey(const ValueKey('profile_switcher_glass')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rapid Switch Profile activations show one dialog and reopen', (
    tester,
  ) async {
    await profiles();
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                showProfileSwitcherSheet(context);
                showProfileSwitcherSheet(context);
              },
              child: const Text('Open twice'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open twice'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile_switcher_glass')),
      findsOneWidget,
    );
    await tester.tap(find.text('cancel'.tr));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsNothing);

    await tester.tap(find.text('Open twice'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-glass-dialog')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
