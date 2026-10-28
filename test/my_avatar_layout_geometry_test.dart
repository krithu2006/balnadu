import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/avatar_family.dart';
import 'package:jain_stories_app/screens/my_avatar_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/profile_liquid_glass_review_test.dart' show mount;

/// The old screenshot had 122dp-wide cards at x=16 and x=150 in a 390dp
/// viewport, leaving a 117dp empty strip. These assertions use RenderBox
/// geometry so an overflow-free but visibly narrow grid cannot pass.
void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  Finder card(AvatarFamily family) {
    final matches = find.byKey(ValueKey('collection-${family.name}'));
    // The overview currently also has a tiny invisible Cat shortcut. The
    // collection card is the last matching widget in tree order.
    return family == AvatarFamily.cat ? matches.last : matches;
  }

  Rect rect(WidgetTester tester, AvatarFamily family) =>
      tester.getRect(card(family));

  Future<void> showCollection(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      card(AvatarFamily.rabbit),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  final sizes = <Size>[
    const Size(320, 568),
    const Size(360, 740),
    const Size(390, 844),
    const Size(412, 915),
    const Size(430, 932),
    const Size(600, 960),
    const Size(800, 600),
    const Size(1024, 768),
  ];

  for (final size in sizes) {
    testWidgets(
      'collection grid uses balanced width at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await mount(
          tester,
          GlobalKey(),
          const MyAvatarScreen(),
          dark: false,
          width: size.width,
          height: size.height,
        );
        await showCollection(tester);

        final cat = rect(tester, AvatarFamily.cat);
        final rabbit = rect(tester, AvatarFamily.rabbit);
        final deer = rect(tester, AvatarFamily.deer);
        expect(cat.width, greaterThan(0));
        expect((cat.width - rabbit.width).abs(), lessThanOrEqualTo(1));
        expect((cat.top - rabbit.top).abs(), lessThanOrEqualTo(1));
        expect(rabbit.left, greaterThan(cat.right));

        final firstRow = <Rect>[];
        for (final family in AvatarFamily.values) {
          final bounds = rect(tester, family);
          if ((bounds.top - cat.top).abs() <= 1) firstRow.add(bounds);
        }
        firstRow.sort((a, b) => a.left.compareTo(b.left));
        final leftMargin = firstRow.first.left;
        final rightMargin = size.width - firstRow.last.right;
        final gap = rabbit.left - cat.right;
        debugPrint(
          'avatar-grid ${size.width.toInt()}x${size.height.toInt()}: '
          'columns=${firstRow.length}, cat=$cat, rabbit=$rabbit, '
          'left=$leftMargin, right=$rightMargin, gap=$gap',
        );

        expect((leftMargin - rightMargin).abs(), lessThanOrEqualTo(2));
        expect(leftMargin, greaterThanOrEqualTo(14));
        expect(rightMargin, greaterThanOrEqualTo(14));
        expect(gap, inInclusiveRange(8, 24));
        expect(tester.takeException(), isNull);

        if (size.width <= 430) {
          expect(firstRow, hasLength(2));
          expect((deer.left - cat.left).abs(), lessThanOrEqualTo(1));
          expect(deer.top, greaterThan(cat.top));
          expect((leftMargin - 16).abs(), lessThanOrEqualTo(1));
          expect((rightMargin - 16).abs(), lessThanOrEqualTo(1));
          expect((gap - 12).abs(), lessThanOrEqualTo(1));
          expect(
            (cat.width - (size.width - 32 - 12) / 2).abs(),
            lessThanOrEqualTo(1),
          );
        } else {
          // A wide layout may add columns or bound the whole grid, but must
          // never reproduce a left-aligned narrow phone strip.
          expect(firstRow.length, greaterThanOrEqualTo(2));
          expect(rightMargin, lessThan(size.width * .3));
          expect(
            firstRow.last.right - firstRow.first.left,
            greaterThan(size.width * .4),
          );
        }
      },
    );
  }

  for (final locale in LanguageService.supported) {
    testWidgets(
      'avatar artwork, translated labels and locks fit 320dp with large text: ${locale.languageCode}',
      (tester) async {
        await mount(
          tester,
          GlobalKey(),
          const MyAvatarScreen(),
          dark: false,
          width: 320,
          height: 568,
          textScale: 1.4,
          locale: locale,
        );
        await showCollection(tester);
        final cat = rect(tester, AvatarFamily.cat);
        final rabbit = rect(tester, AvatarFamily.rabbit);
        expect((cat.width - rabbit.width).abs(), lessThanOrEqualTo(1));
        expect((320 - rabbit.right - cat.left).abs(), lessThanOrEqualTo(2));
        for (final family in AvatarFamily.values) {
          final familyCard = card(family);
          final cardRect = tester.getRect(familyCard);
          final label = find.descendant(
            of: familyCard,
            matching: find.text(family.labelKey.tr),
          );
          expect(label, findsOneWidget);
          final labelRect = tester.getRect(label);
          expect(labelRect.left, greaterThanOrEqualTo(cardRect.left - 1));
          expect(labelRect.right, lessThanOrEqualTo(cardRect.right + 1));
          expect(labelRect.bottom, lessThanOrEqualTo(cardRect.bottom + 1));
          final textRender = tester.renderObject<RenderParagraph>(label);
          expect(
            textRender.didExceedMaxLines,
            isFalse,
            reason: '${family.name} label clipped in ${locale.languageCode}',
          );
        }
        final lockedCard = card(AvatarFamily.kite);
        final lock = find.descendant(
          of: lockedCard,
          matching: find.byIcon(Icons.lock_outline_rounded),
        );
        expect(lock, findsOneWidget);
        final lockRect = tester.getRect(lock);
        final lockedRect = tester.getRect(lockedCard);
        expect(lockRect.left, greaterThanOrEqualTo(lockedRect.left));
        expect(lockRect.right, lessThanOrEqualTo(lockedRect.right));
        expect(lockRect.bottom, lessThanOrEqualTo(lockedRect.bottom));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('header stays fixed and collection scroll remains operable', (
    tester,
  ) async {
    final boundary = GlobalKey();
    await mount(
      tester,
      boundary,
      const MyAvatarScreen(),
      dark: false,
      width: 390,
      height: 844,
    );
    final header = find.byType(FloatingPageHeader);
    final headerAtTop = tester.getRect(header);
    final viewport = find.byKey(const ValueKey('avatar_collection_viewport'));
    expect(viewport, findsOneWidget);
    expect(
      find.ancestor(of: find.byType(CustomScrollView), matching: viewport),
      findsOneWidget,
    );
    final viewportRect = tester.getRect(viewport);
    expect(
      viewportRect.top,
      greaterThan(headerAtTop.bottom),
      reason:
          'the actual clipped scroll viewport must start below the title and back control',
    );
    expect(tester.widget<ClipRect>(viewport).clipBehavior, isNot(Clip.none));
    final scrollable = find.descendant(
      of: find.byType(CustomScrollView),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(400));

    Future<Uint8List> frame() async {
      Uint8List? pixels;
      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 1);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        pixels = data!.buffer.asUint8List();
        image.dispose();
      });
      return pixels!;
    }

    int changedHeaderPixels(Uint8List first, Uint8List second) {
      var changed = 0;
      for (
        var y = headerAtTop.top.floor();
        y < headerAtTop.bottom.ceil();
        y++
      ) {
        for (var x = 18; x < 372; x++) {
          final index = (y * 390 + x) * 4;
          final colorDifference =
              (first[index] - second[index]).abs() +
              (first[index + 1] - second[index + 1]).abs() +
              (first[index + 2] - second[index + 2]).abs();
          if (colorDifference > 30) changed++;
        }
      }
      return changed;
    }

    final topPixels = await frame();
    final catTopAtRest = rect(tester, AvatarFamily.cat).top;
    for (final offset in [
      catTopAtRest + 50 - headerAtTop.center.dy,
      catTopAtRest + 154 + 50 - headerAtTop.center.dy,
    ]) {
      position.jumpTo(offset.clamp(0, position.maxScrollExtent));
      await tester.pumpAndSettle();
      final changed = changedHeaderPixels(topPixels, await frame());
      debugPrint(
        'avatar-header at scroll=${position.pixels.toStringAsFixed(1)}: changedPixels=$changed',
      );
      expect(
        changed,
        lessThan(200),
        reason: 'avatar artwork must not paint through the fixed header',
      );
    }

    for (final fraction in <double>[.25, .5, .75, 1, .5, .25, 0]) {
      position.jumpTo(position.maxScrollExtent * fraction);
      await tester.pumpAndSettle();
      expect(tester.getRect(header), headerAtTop);
      expect(tester.takeException(), isNull);
    }
    expect(position.pixels, 0);
    expect(tester.getRect(header), headerAtTop);

    final dragStart = Offset(
      195,
      math.min(844 - 120, headerAtTop.bottom + 180),
    );
    await tester.dragFrom(dragStart, const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(
      position.pixels,
      greaterThan(0),
      reason: 'the content below the header must accept scroll gestures',
    );
  });

  testWidgets('floating My Avatar back control still pops the route', (
    tester,
  ) async {
    await mount(
      tester,
      GlobalKey(),
      Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => const MyAvatarScreen()),
            ),
            child: const Text('Open avatar'),
          ),
        ),
      ),
      dark: false,
      width: 390,
      height: 844,
    );
    await tester.tap(find.text('Open avatar'));
    await tester.pumpAndSettle();
    expect(find.byType(MyAvatarScreen), findsOneWidget);
    await tester.tap(find.byType(RoundGlassBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(MyAvatarScreen), findsNothing);
    expect(find.text('Open avatar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
