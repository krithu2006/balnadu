import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/profile_tab.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import '../tool/profile_liquid_glass_review_test.dart' show mount;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  Future<void> openFeature(WidgetTester tester, String label) async {
    await tester.scrollUntilVisible(
      find.text(label).first,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(label).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).first);
    await tester.pumpAndSettle();
  }

  void expectCompactCentered(WidgetTester tester) {
    final panel = find.byKey(const ValueKey('profile-glass-dialog'));
    expect(panel, findsOneWidget);
    final rect = tester.getRect(panel);
    expect(rect.height, lessThan(300));
    expect((rect.center.dx - 195).abs(), lessThan(2));
    expect((rect.center.dy - 422).abs(), lessThan(2));
    expect(rect.top, greaterThan(50));
    expect(rect.bottom, lessThan(794));
    expect(find.byType(DraggableScrollableSheet), findsNothing);
  }

  testWidgets('sparse vocabulary opens in a compact centered dialog', (
    tester,
  ) async {
    await mount(
      tester,
      GlobalKey(),
      const ProfileTab(),
      dark: false,
      width: 390,
      height: 844,
    );
    await openFeature(tester, 'words_learned_title'.tr);

    expectCompactCentered(tester);
    expect(find.text('Ahimsa'), findsOneWidget);
    expect(find.text('Moksha'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one-entry history is content-sized and centered', (
    tester,
  ) async {
    await mount(
      tester,
      GlobalKey(),
      const ProfileTab(),
      dark: false,
      width: 390,
      height: 844,
    );
    await openFeature(tester, 'profile_history_title'.tr);

    expectCompactCentered(tester);
    expect(find.text('Bahubali Swami'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
