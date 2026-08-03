import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/data/badges.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/share_card.dart';

/// Renders the real [ShareCard] to a PNG as a layout regression guard: the
/// card must lay out and paint without overflowing.
///
/// Not a design preview. flutter_test substitutes a test font that draws every
/// glyph as a filled box, and google_fonts can't fetch the real families here,
/// so the exported PNG shows correct geometry and colour but no readable text.
/// To eyeball the design, run the app and share a result — ShareService writes
/// the same card to the app's cache directory with real fonts.
void main() {
  setUp(() async {
    // No network in tests. flutter_test's HTTP stub does not apply inside
    // runAsync, so left on, google_fonts escapes into real requests to
    // fonts.gstatic.com and stalls the test for minutes. Off, the loads fail
    // immediately and the card falls back to the default typeface — fine here,
    // since this test is about layout, not type.
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync(() => LanguageService().init());
  });

  testWidgets('share card renders to a PNG without overflowing',
      (tester) async {
    tester.view.physicalSize = const Size(ShareCard.width, ShareCard.height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundaryKey = GlobalKey();

    // Built inside a guarded zone so google_fonts' fire-and-forget font loads
    // inherit *this* zone's error handler. They always fail here (nothing
    // bundled, no network), and the failure is an uncaught async error that
    // tester.takeException() cannot reach — left to the test's own zone it
    // surfaces after teardown and fails the run.
    await runZonedGuarded(() async {
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: boundaryKey,
            child: Material(
              color: Colors.transparent,
              child: ShareCard(
                childName: 'Akarsh',
                storyTitle: 'Bahubali — The Prince Who Conquered His Pride',
                // The full 10-question quiz: three digits either side of the
                // slash is the widest the score medallion ever has to be.
                score: 100,
                total: 100,
                stars: 3,
                badge: allBadges.firstWhere((b) => b.id == 'perfect_score'),
              ),
            ),
          ),
        ),
      );
    }, (error, stack) {
      // Expected: "font not found in the application assets".
    });
    await tester.pump();

    final boundary = boundaryKey.currentContext!.findRenderObject()
        as RenderRepaintBoundary;

    // toImage/toByteData and the file write all complete on the engine's real
    // event loop. testWidgets runs inside a fake-async zone that never advances
    // it, so awaiting them directly hangs forever — runAsync is required.
    late Uint8List bytes;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();

      expect(data, isNotNull);
      bytes = data!.buffer.asUint8List();

      // Drop it somewhere viewable when running locally.
      final out = Platform.environment['SHARE_CARD_OUT'];
      if (out != null) {
        await File(out).writeAsBytes(bytes, flush: true);
      }
    });

    expect(bytes.length, greaterThan(10000));
  });
}
