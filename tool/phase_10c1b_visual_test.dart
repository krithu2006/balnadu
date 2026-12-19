import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/features/adventure/butterfly_trail/access.dart';
import 'package:jain_stories_app/features/adventure/butterfly_trail/screen.dart';

import '../test/adventure/butterfly_trail_test.dart' show press;
import '../test/adventure/phase10b_pilot_test.dart' show waitImages;
import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_09c_quiz_review_test.dart' show mount, snap;

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    Get.reset();
  });

  testWidgets('capture both neutral journeys and the reference book', (
    tester,
  ) async {
    final key = GlobalKey();
    await initialize();
    await mount(tester, key, const ButterflyTrailScreen());
    Future<void> frame(String name) async {
      await waitImages(tester);
      await snap(tester, key, name);
      expect(tester.takeException(), isNull);
    }

    await frame('01-entrance');
    await press(tester, 'trail-follow');
    await frame('02-clearing');
    await press(tester, 'trail-latch');
    await frame('03-first-discovery');
    await press(tester, 'trail-observe');
    await frame('03b-observed-feature');
    await press(tester, 'trail-next');
    await frame('04-fork');
    await press(tester, 'trail-root');
    await frame('05-root-closed');
    await press(tester, 'trail-screen');
    await frame('06-root-intermediate');
    await press(tester, 'trail-latch');
    await frame('07-root-reveal');
    await press(tester, 'trail-next');
    await frame('08-recognition');
    await press(tester, 'trail-squirrel');
    await frame('08b-recognition-hint');
    await press(tester, 'trail-rabbit');
    await frame('08c-recognition-match');
    await press(tester, 'trail-skip');
    await frame('09-completion-stream-preview');
    await press(tester, 'trail-album');
    await frame('10-album-index');
    await press(tester, 'trail-study-rabbit');
    await frame('11-album-page');
    await press(tester, 'trail-index');
    await press(tester, 'trail-back');
    await press(tester, 'trail-replay');
    await press(tester, 'trail-latch');
    await press(tester, 'trail-next');
    await press(tester, 'trail-stream');
    await frame('12-stream-closed');
    await press(tester, 'trail-slider');
    await frame('13-stream-reveal');
    await press(tester, 'trail-next');
    await press(tester, 'trail-skip');
    await frame('14-completion-root-preview');
    await mount(
      tester,
      key,
      const ButterflyTrailScreen(key: ValueKey('stream-first')),
    );
    await press(tester, 'trail-follow');
    await press(tester, 'trail-latch');
    await press(tester, 'trail-next');
    await press(tester, 'trail-stream');
    await press(tester, 'trail-slider');
    await press(tester, 'trail-next');
    await press(tester, 'trail-skip');
    await frame('14b-completion-root-preview');
  }, skip: !butterflyTrailReview);

  testWidgets('capture Kannada high text and Hindi landscape', (tester) async {
    final kannada = GlobalKey();
    await initialize();
    await mount(
      tester,
      kannada,
      const ButterflyTrailScreen(),
      language: 'kn',
      width: 320,
      scale: 1.7,
      reduced: true,
    );
    await waitImages(tester);
    await snap(tester, kannada, '15-kannada-large-entrance');
    await press(tester, 'trail-follow');
    await press(tester, 'trail-latch');
    await waitImages(tester);
    await snap(tester, kannada, '16-kannada-large-discovery');

    final hindi = GlobalKey();
    await mount(
      tester,
      hindi,
      const ButterflyTrailScreen(key: ValueKey('hindi')),
      language: 'hi',
      scale: 1.3,
      reduced: true,
    );
    tester.view.physicalSize = const Size(960, 600);
    await tester.pump();
    await press(tester, 'trail-follow');
    await waitImages(tester);
    await snap(tester, hindi, '17-hindi-landscape');
    await press(tester, 'trail-latch');
    await waitImages(tester);
    await snap(tester, hindi, '18-hindi-landscape-reveal');
    expect(tester.takeException(), isNull);
  }, skip: !butterflyTrailReview);
}
