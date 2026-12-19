import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/access.dart';
import 'package:jain_stories_app/features/adventure/butterfly_trail/screen.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/catalog.dart';
import 'package:jain_stories_app/features/adventure/lanchhana/screen.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';

import '../color_theme_test.dart' show initialize;

const adventureFlag = bool.fromEnvironment('BALNADU_ADVENTURE_REVIEW');
const trailFlag = bool.fromEnvironment('BALNADU_BUTTERFLY_TRAIL_REVIEW');
const forestFlag = bool.fromEnvironment('BALNADU_LANCHHANA_REVIEW');
const prototypeExpected = adventureFlag && trailFlag;
Finder target(String key) => find.byKey(ValueKey<String>(key));

Future<void> advance(WidgetTester tester) async {
  await tester.pump();
  // Idle scenery can stay animated, so advance finite transitions only.
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> press(WidgetTester tester, String key) async {
  final control = target(key);
  expect(control, findsOneWidget);
  if (control.hitTestable().evaluate().isEmpty) {
    await Scrollable.ensureVisible(tester.element(control), alignment: .5);
    await tester.pump();
  }
  expect(control.hitTestable(), findsOneWidget);
  await tester.tap(control);
  await advance(tester);
}

Future<void> revealMapControl(WidgetTester tester, String key) async {
  final control = target(key);
  for (var i = 0; i < 60 && control.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(control, findsOneWidget);
  await Scrollable.ensureVisible(tester.element(control), alignment: .45);
  await advance(tester);
}

Future<void> mountTrail(
  WidgetTester tester, {
  Widget home = const ButterflyTrailScreen(),
  Size size = const Size(390, 800),
  Locale locale = const Locale('en'),
  bool reduced = true,
  bool accessible = false,
  double scale = 1,
}) async {
  Get.locale = locale;
  Get.find<LanguageService>().currentLocale.value = locale;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      home: home,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: reduced,
          accessibleNavigation: accessible,
          textScaler: TextScaler.linear(scale),
        ),
        child: child!,
      ),
    ),
  );
  await advance(tester);
}

Future<void> revealShared(WidgetTester tester) async {
  expect(find.text('0 of 2'), findsOneWidget);
  await press(tester, 'trail-latch');
  expect(find.text('Rabbit'), findsWidgets);
  expect(find.text('1 of 2'), findsOneWidget);
  await press(tester, 'trail-next');
}

Future<void> assertQuietNeutralAlbum(WidgetTester tester) async {
  expect(find.text('Discovery Album'), findsWidgets);
  expect(find.text('0 of 2'), findsNothing);
  expect(find.text('1 of 2'), findsNothing);
  expect(find.text('2 of 2'), findsNothing);
  expect(find.byType(LanchhanaForestScreen), findsNothing);
  for (final record in forestCatalog) {
    for (final label in [record.name.$1, record.name.$2, record.name.$3]) {
      expect(find.textContaining(label), findsNothing, reason: record.id);
    }
  }
}

void main() {
  tearDown(Get.reset);

  testWidgets('a direct link respects both compile-time review flags', (
    tester,
  ) async {
    await initialize();
    await mountTrail(tester);
    expect(
      target('trail-follow'),
      prototypeExpected ? findsOneWidget : findsNothing,
    );
    expect(adventureReview, adventureFlag);
    if (!prototypeExpected) {
      expect(target('trail-album'), findsNothing);
      expect(find.byType(LanchhanaForestScreen), findsNothing);
    }
  });

  testWidgets('Read routes to the review-selected world destination', (
    tester,
  ) async {
    await initialize();
    await mountTrail(tester, home: HomeScreen());
    expect(target('mode_play'), adventureFlag ? findsOneWidget : findsNothing);
    if (!adventureFlag) {
      expect(find.byType(ButterflyTrailScreen), findsNothing);
      return;
    }
    await press(tester, 'mode_play');
    await revealMapControl(tester, 'landmark_symbols');
    await press(tester, 'landmark_symbols');
    expect(
      find.byType(ButterflyTrailScreen),
      prototypeExpected ? findsOneWidget : findsNothing,
    );
    expect(
      find.byType(LanchhanaForestScreen),
      forestFlag && !trailFlag ? findsOneWidget : findsNothing,
    );
    if (!trailFlag && !forestFlag) {
      expect(target('destination_preview_dialog'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('root latch and stream drag complete two distinct journeys', (
    tester,
  ) async {
    await initialize();
    await mountTrail(tester, reduced: false);
    await press(tester, 'trail-butterfly');
    await revealShared(tester);
    await press(tester, 'trail-root');

    expect(target('trail-latch'), findsNothing);
    expect(find.text('1 of 2'), findsOneWidget);
    await press(tester, 'trail-hint');
    await press(tester, 'trail-screen');
    expect(find.text('1 of 2'), findsOneWidget);
    final latch = target('trail-latch');
    await tester.tap(latch);
    await tester.tap(latch, warnIfMissed: false);
    await advance(tester);
    expect(find.text('Squirrel'), findsWidgets);
    expect(find.text('2 of 2'), findsOneWidget);

    await press(tester, 'trail-next');
    await press(tester, 'trail-squirrel');
    expect(target('trail-rabbit').hitTestable(), findsOneWidget);
    await press(tester, 'trail-rabbit');
    await press(tester, 'trail-skip');
    expect(find.text('Trail complete'), findsWidgets);
    expect(find.textContaining('Stream bend'), findsWidgets);

    await press(tester, 'trail-replay');
    await revealShared(tester);
    await press(tester, 'trail-stream');
    expect(find.text('1 of 2'), findsOneWidget);

    final slider = target('trail-slider');
    final origin = tester.getCenter(slider);
    final interrupted = await tester.startGesture(origin);
    // A cancelled pointer must not commit even after crossing the detent.
    await interrupted.moveBy(const Offset(115, 0));
    await tester.pump();
    await interrupted.cancel();
    await advance(tester);
    expect(find.text('1 of 2'), findsOneWidget);

    tester.view.physicalSize = const Size(800, 390);
    await advance(tester);
    final dragging = await tester.startGesture(tester.getCenter(slider));
    for (var i = 0; i < 6; i++) {
      await dragging.moveBy(const Offset(24, 0));
      await tester.pump(const Duration(milliseconds: 17));
    }
    await dragging.up();
    await advance(tester);
    expect(find.text('River pebbles'), findsWidgets);
    expect(find.text('2 of 2'), findsOneWidget);
    await press(tester, 'trail-next');
    await press(tester, 'trail-skip');
    expect(find.text('Trail complete'), findsWidgets);
    expect(tester.takeException(), isNull);
  }, skip: !prototypeExpected);

  testWidgets('looking closer gives a neutral clue without advancing play', (
    tester,
  ) async {
    await initialize();
    await mountTrail(tester);
    await press(tester, 'trail-follow');
    await press(tester, 'trail-latch');
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('Look closely'), findsOneWidget);
    await press(tester, 'trail-observe');
    expect(find.text('Notice the long ears.'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(target('trail-next').hitTestable(), findsOneWidget);
    await press(tester, 'trail-next');
    expect(target('trail-root').hitTestable(), findsOneWidget);
  }, skip: !prototypeExpected);

  testWidgets('the reduced-motion slider exposes an accessible tap action', (
    tester,
  ) async {
    await initialize();
    final semantics = tester.ensureSemantics();
    try {
      await mountTrail(tester, accessible: true);
      await press(tester, 'trail-follow');
      await revealShared(tester);
      await press(tester, 'trail-stream');
      final slider = target('trail-slider');
      final node = tester.getSemantics(slider);
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(node.label, isNotEmpty);
      expect(tester.getSize(slider).shortestSide, greaterThanOrEqualTo(48));
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await advance(tester);
      expect(find.text('River pebbles'), findsWidgets);
      expect(find.text('2 of 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  }, skip: !prototypeExpected);

  testWidgets('the album pages stay neutral even with a legacy sacred record', (
    tester,
  ) async {
    await initialize({
      'profile_profile_1_lanchhana_local_v1_device':
          '{"explored":["mahavira"],"completed":[]}',
    });
    await mountTrail(tester);
    await press(tester, 'trail-album');
    await assertQuietNeutralAlbum(tester);
    await press(tester, 'trail-study-rabbit');
    expect(find.text('Rabbit'), findsWidgets);
    await press(tester, 'trail-page-next');
    await assertQuietNeutralAlbum(tester);
    expect(find.text('Squirrel'), findsWidgets);
    await press(tester, 'trail-page-next');
    await assertQuietNeutralAlbum(tester);
    expect(find.text('River pebbles'), findsWidgets);
    await press(tester, 'trail-page-prev');
    expect(find.text('Squirrel'), findsWidgets);
    await press(tester, 'trail-index');
    await assertQuietNeutralAlbum(tester);
    await press(tester, 'trail-back');
    expect(target('trail-follow').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, skip: !prototypeExpected);

  testWidgets('switching the active profile invalidates a pending discovery', (
    tester,
  ) async {
    await initialize();
    final profiles = Get.find<ProfileService>();
    final first = profiles.activeProfile.id;
    final second = (await profiles.createProfile(
      name: 'Second child',
      avatarId: 'cat',
    ))!.id;
    await profiles.switchProfile(first);
    await mountTrail(tester, reduced: false);
    await press(tester, 'trail-follow');
    await tester.tap(target('trail-latch'));
    await tester.pump(const Duration(milliseconds: 80));
    await profiles.switchProfile(second);
    await advance(tester);

    // A profile change can exit the route or reset it in place.
    if (target('trail-follow').evaluate().isEmpty) {
      expect(target('trail-latch'), findsNothing);
      await mountTrail(
        tester,
        home: ButterflyTrailScreen(key: ValueKey(second)),
      );
    }
    expect(find.text('1 of 2'), findsNothing);
    await press(tester, 'trail-follow');
    expect(find.text('0 of 2'), findsOneWidget);
    expect(find.text('Rabbit'), findsNothing);
    expect(tester.takeException(), isNull);
  }, skip: !prototypeExpected);

  testWidgets('backgrounding interrupts an unfinished shutter animation', (
    tester,
  ) async {
    await initialize();
    await mountTrail(tester, reduced: false);
    await press(tester, 'trail-follow');
    await tester.tap(target('trail-latch'));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('0 of 2'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await advance(tester);
    expect(find.text('0 of 2'), findsOneWidget);
    await revealShared(tester);
    expect(tester.takeException(), isNull);
  }, skip: !prototypeExpected);

  testWidgets('quiet hours disable trail actions during an open journey', (
    tester,
  ) async {
    await initialize();
    await mountTrail(tester);
    await press(tester, 'trail-follow');
    final parent = Get.find<ParentService>();
    final now = TimeOfDay.now();
    final minute = now.hour * 60 + now.minute;
    parent.quietHoursStart.value = (minute - 10) % (24 * 60);
    parent.quietHoursEnd.value = (minute + 10) % (24 * 60);
    parent.quietHoursEnabled.value = true;
    await advance(tester);
    expect(target('trail-latch'), findsNothing);
    expect(target('trail-back').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, skip: !prototypeExpected);

  for (final (language, size, script) in [
    ('kn', const Size(320, 640), RegExp(r'[ಀ-೿]')),
    ('hi', const Size(1024, 680), RegExp(r'[ऀ-ॿ]')),
  ]) {
    testWidgets('large-text $language controls stay reachable', (tester) async {
      await initialize();
      await mountTrail(
        tester,
        locale: Locale(language),
        size: size,
        accessible: true,
        scale: 1.8,
      );
      expect(find.textContaining(script), findsWidgets);
      expect(find.text('Follow'), findsNothing);
      await press(tester, 'trail-follow');
      await press(tester, 'trail-latch');
      await press(tester, 'trail-next');
      await press(tester, 'trail-root');
      await press(tester, 'trail-screen');
      await press(tester, 'trail-latch');
      await press(tester, 'trail-next');
      await press(tester, 'trail-skip');
      await press(tester, 'trail-replay');
      expect(target('trail-latch').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, skip: !prototypeExpected);
  }
}
