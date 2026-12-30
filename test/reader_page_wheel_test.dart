import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/balnadu_haptic_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/reader_page_wheel.dart';

final wheelScroll = find.byKey(const ValueKey('reader_page_wheel_scroll'));
Finder number(int n) => find.byKey(ValueKey('reader_wheel_page_$n'));

Future<void> wheelDrag(WidgetTester tester, double pages) async {
  final view = tester.widget<PageView>(wheelScroll);
  final extent =
      tester.getSize(wheelScroll).width * view.controller!.viewportFraction;
  final gesture = await tester.startGesture(tester.getCenter(wheelScroll));
  await gesture.moveBy(Offset(-20 * pages.sign, 0));
  await tester.pump(const Duration(milliseconds: 30));
  await gesture.moveBy(Offset(-extent * pages, 0));
  await tester.pump(const Duration(milliseconds: 200));
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    Get.reset();
    AppColors.palette = AppPalette.light;
    debugDefaultTargetPlatformOverride = null;
  });

  Future<void> mount(
    WidgetTester tester,
    ValueNotifier<int> current,
    List<int> commits, {
    int count = 41,
    double width = 264,
    double scale = 1,
    String language = 'en',
    bool reduced = false,
    bool enabled = true,
  }) => tester.pumpWidget(
    GetMaterialApp(
      locale: Locale(language),
      translations: AppTranslations(),
      theme: AppTheme.forLocale(Locale(language), AppColors.palette),
      home: Scaffold(
        body: Center(
          child: MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduced,
            ),
            child: SizedBox(
              width: width,
              child: ValueListenableBuilder<int>(
                valueListenable: current,
                builder: (_, page, _) => ReaderPageWheel(
                  currentPage: page,
                  pageCount: count,
                  enabled: enabled,
                  onSelected: (index) {
                    commits.add(index);
                    current.value = index;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets(
    'initial selection, neighbors, tap and external synchronization',
    (tester) async {
      final current = ValueNotifier(19);
      final commits = <int>[];
      await mount(tester, current, commits);
      expect(find.text('Page 20 of 41'), findsOneWidget);
      expect(number(19), findsOneWidget);
      expect(number(21), findsOneWidget);
      expect(
        tester.getCenter(number(20)).dx,
        closeTo(tester.getCenter(wheelScroll).dx, .001),
      );
      await tester.tap(number(21));
      await tester.pumpAndSettle();
      expect(commits, [20]);
      expect(find.text('Page 21 of 41'), findsOneWidget);
      current.value = 1;
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(number(2)).dx,
        closeTo(tester.getCenter(wheelScroll).dx, .1),
      );
      expect(commits, [20]);
    },
  );

  testWidgets(
    'scrubbing is labeled preview; settlement commits once and can jump 2 to 20',
    (tester) async {
      final current = ValueNotifier(1);
      final commits = <int>[];
      await mount(tester, current, commits);
      final extent =
          tester.getSize(wheelScroll).width *
          tester.widget<PageView>(wheelScroll).controller!.viewportFraction;
      final drag = await tester.startGesture(tester.getCenter(wheelScroll));
      await drag.moveBy(const Offset(-20, 0));
      await tester.pump();
      await drag.moveBy(Offset(-extent * 18, 0));
      await tester.pump(const Duration(milliseconds: 200));
      expect(current.value, 1);
      expect(commits, isEmpty);
      expect(find.text('Preview: Page 20 of 41'), findsOneWidget);
      await drag.up();
      await tester.pumpAndSettle();
      expect(current.value, 19);
      expect(commits, [19]);
      expect(find.text('Page 20 of 41'), findsOneWidget);
      expect(find.textContaining('Preview:'), findsNothing);
    },
  );

  testWidgets('rapid interrupted taps and flings do not duplicate commits', (
    tester,
  ) async {
    final current = ValueNotifier(8);
    final commits = <int>[];
    await mount(tester, current, commits);
    await tester.tap(number(10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    // Interrupt toward the other visible neighbor in the compact viewport.
    await tester.tap(number(8));
    await tester.pumpAndSettle();
    expect(commits, [7]);
    await tester.fling(wheelScroll, const Offset(-80, 0), 1600);
    await tester.pumpAndSettle();
    expect(commits, hasLength(2));
    expect(current.value, inInclusiveRange(10, 16));
    expect(
      tester.getCenter(number(current.value + 1)).dx,
      closeTo(tester.getCenter(wheelScroll).dx, .1),
    );
  });

  testWidgets('one/two pages, first/last boundaries and changing page count', (
    tester,
  ) async {
    final current = ValueNotifier(0);
    final commits = <int>[];
    await mount(tester, current, commits, count: 1);
    await tester.fling(wheelScroll, const Offset(-200, 0), 2000);
    await tester.pumpAndSettle();
    expect(commits, isEmpty);
    expect(number(0), findsNothing);
    expect(number(2), findsNothing);
    await mount(tester, current, commits, count: 2);
    await tester.pumpAndSettle();
    await tester.tap(number(2));
    await tester.pumpAndSettle();
    expect(current.value, 1);
    await tester.fling(wheelScroll, const Offset(-200, 0), 2000);
    await tester.pumpAndSettle();
    expect(commits, [1]);
    expect(number(3), findsNothing);
    await wheelDrag(tester, -1);
    expect(commits, [1, 0]);
  });

  testWidgets(
    'resizing during automatic synchronization returns to the committed page',
    (tester) async {
      final current = ValueNotifier(1);
      final commits = <int>[];
      await mount(tester, current, commits);
      current.value = 19;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      await mount(tester, current, commits, width: 156);
      await tester.pumpAndSettle();
      expect(
        tester.widget<PageView>(wheelScroll).controller!.page,
        closeTo(19, .001),
      );
      expect(find.text('Page 20 of 41'), findsOneWidget);
      expect(commits, isEmpty);
    },
  );

  testWidgets(
    'disabling an active scrub retains an explicit preview until cancellation settles',
    (tester) async {
      final current = ValueNotifier(1);
      final commits = <int>[];
      await mount(tester, current, commits);
      final drag = await tester.startGesture(tester.getCenter(wheelScroll));
      await drag.moveBy(const Offset(-20, 0));
      await tester.pump();
      await drag.moveBy(const Offset(-160, 0));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Preview:'), findsOneWidget);
      await mount(tester, current, commits, enabled: false);
      final position = tester.widget<PageView>(wheelScroll).controller!.page!;
      if (position.round() != current.value) {
        expect(find.textContaining('Preview:'), findsOneWidget);
      }
      await drag.cancel();
      await tester.pumpAndSettle();
      expect(find.text('Page 2 of 41'), findsOneWidget);
      expect(
        tester.widget<PageView>(wheelScroll).controller!.page,
        closeTo(1, .001),
      );
      expect(commits, isEmpty);
    },
  );

  testWidgets('a fast fling settles without reversing past its snap target', (
    tester,
  ) async {
    final current = ValueNotifier(8);
    await mount(tester, current, []);
    final controller = tester.widget<PageView>(wheelScroll).controller!;
    await tester.fling(wheelScroll, const Offset(-80, 0), 8000);
    var previous = controller.page!;
    for (var frame = 0; frame < 60; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final position = controller.page!;
      expect(position, greaterThanOrEqualTo(previous - .001));
      previous = position;
    }
    await tester.pumpAndSettle();
    expect(controller.page, closeTo(current.value.toDouble(), .001));
  });

  testWidgets(
    'Android intentional selection ticks, automatic synchronization is silent',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final enabled = true.obs;
      Get.put(BalnaduHapticService(enabled: enabled))
          .didChangeAppLifecycleState(AppLifecycleState.resumed);
      var ticks = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') ticks++;
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final current = ValueNotifier(3);
      await mount(tester, current, []);
      current.value = 9;
      await tester.pumpAndSettle();
      expect(ticks, 0);
      await tester.tap(number(11));
      await tester.pumpAndSettle();
      expect(ticks, 1);
      enabled.value = false;
      await wheelDrag(tester, 3);
      expect(ticks, 1);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets(
    'external page update and backgrounding cancel pending scrubs safely',
    (tester) async {
      final current = ValueNotifier(3);
      final commits = <int>[];
      await mount(tester, current, commits);
      await tester.fling(wheelScroll, const Offset(-100, 0), 1800);
      current.value = 1;
      await tester.pumpAndSettle();
      expect(commits, isEmpty);
      expect(find.text('Page 2 of 41'), findsOneWidget);
      await tester.fling(wheelScroll, const Offset(-100, 0), 1800);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(commits, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  for (final locale in ['kn', 'hi', 'en']) {
    for (final dark in [false, true]) {
      testWidgets(
        '$locale dark=$dark all palettes, 156dp, large text and reduced motion',
        (tester) async {
          final current = ValueNotifier(19);
          for (final theme in AppColorTheme.values) {
            AppColors.palette = theme.palette(dark);
            await mount(
              tester,
              current,
              [],
              width: 156,
              scale: 1.8,
              language: locale,
              reduced: true,
            );
            await tester.pumpAndSettle();
            final expected = 'comic_page_progress'.trParams({
              'n': '${current.value + 1}',
              'total': '41',
            });
            expect(find.text(expected), findsOneWidget);
            expect(
              tester.getSemantics(find.byType(ReaderPageWheel)).label,
              expected,
            );
            await tester.tap(number(current.value == 19 ? 21 : 20));
            await tester.pump();
            expect(tester.takeException(), isNull);
          }
        },
      );
    }
  }
}
