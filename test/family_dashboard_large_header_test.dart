import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';
import 'package:jain_stories_app/widgets/glass.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/profile_liquid_glass_review_test.dart' show mount;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final dark in [false, true]) {
    testWidgets(
      'dashboard Kannada at 2.5x retains weekly labels and fixed header '
      '${dark ? 'dark' : 'light'}',
      (tester) async {
        await mount(
          tester,
          GlobalKey(),
          const FamilyDashboardScreen(),
          dark: dark,
          width: 320,
          height: 900,
          locale: LanguageService.kannada,
          textScale: 2.5,
        );
        expect(tester.takeException(), isNull);
        final label = find.text('dash_this_week'.tr.toUpperCase());
        expect(label, findsOneWidget);
        final range = find.textContaining('–');
        final panelWidth = tester.getRect(label).width;
        expect(panelWidth, lessThan(252));
        expect(range, findsWidgets);
        final header = tester.getRect(find.byType(FloatingPageHeader));
        final title = find.text(
          tester
              .widget<FloatingPageHeader>(find.byType(FloatingPageHeader))
              .title,
        );
        final back = tester.getRect(
          find.byKey(const ValueKey('family_dashboard_back_button')),
        );
        // Rows begin below the lenses, then scroll through the transparent
        // pinned sliver. Focus/reveal uses its native obstruction extent.
        final clearance = tester
            .widget<SliverPersistentHeader>(find.byType(SliverPersistentHeader))
            .delegate
            .minExtent;
        final titleLens = tester.getRect(
          find.ancestor(
            of: title,
            matching: find.byType(LiquidNavigationGlass),
          ),
        );
        expect(clearance, greaterThanOrEqualTo(titleLens.bottom));
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        for (final offset in [0.0, 50.0, 150.0]) {
          position.jumpTo(offset.clamp(0, position.maxScrollExtent));
          await tester.pump();
          final currentHeader = tester.getRect(find.byType(FloatingPageHeader));
          expect(currentHeader.top, header.top);
          expect(currentHeader.left, header.left);
          expect(currentHeader.width, header.width);
          expect(
            tester.getRect(
              find.byKey(const ValueKey('family_dashboard_back_button')),
            ),
            back,
          );
          final currentTitle = tester.getRect(title);
          if (offset == 0) {
            expect((currentTitle.center.dx - 160).abs(), lessThan(1));
          } else if (offset >= 104) {
            expect(currentTitle.left, greaterThan(back.right));
          } else {
            expect(tester.widget<Text>(title).style!.fontSize!, lessThan(32));
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
}
