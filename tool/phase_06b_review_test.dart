import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/models/in_app_notice.dart';
import 'package:jain_stories_app/screens/notification_centre_screen.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../test/phase_06a_notifications_ui_test.dart'
    show key, mount, openCentre;
import 'comic_floating_review_test.dart' show loadFonts;
import 'phase_03a_reader_review_test.dart' show capture, root;

void main() {
  if (root.isEmpty) throw StateError('Set BALNADU_REVIEW_ROOT.');
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('production glass header over scrolling notification cards', (
    tester,
  ) async {
    final boundary = GlobalKey();
    final inbox = await mount(
      tester,
      boundary: boundary,
      seed: (_, _) async {
        Get.find<AppThemeService>().setColorTheme(AppColorTheme.mango);
      },
    );
    for (var index = 0; index < 12; index++) {
      final comic = index.isEven;
      final event = inbox.prepare(
        comic ? NoticeKind.comic : NoticeKind.story,
        comic ? 'shravanabelagola' : 'bahubali',
      )!;
      expect(await inbox.publish(event), isTrue);
    }
    await openCentre(tester);
    final centre = find.byType(NotificationCentreScreen);
    final scroll = find.descendant(of: centre, matching: find.byType(ListView));
    final header = tester.getTopLeft(key('inbox_back'));
    await tester.drag(scroll, const Offset(0, -335));
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: scroll, matching: find.byType(Scrollable)),
        )
        .position;
    expect(position.pixels, greaterThan(0));
    expect(
      (tester.getTopLeft(key('inbox_back')) - header).distance,
      lessThan(.5),
    );
    expect(tester.takeException(), isNull);
    await capture(tester, boundary, 'screenshots/centre-scrolled-mango.png');
  });
}
