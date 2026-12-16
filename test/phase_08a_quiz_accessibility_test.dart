import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/screens/quiz_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

import '../tool/comic_floating_review_test.dart' show loadFonts;
import 'color_theme_test.dart' show initialize;

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  testWidgets('Hindi at 230% scrolls the question and every answer together', (
    tester,
  ) async {
    final theme = await initialize();
    final locale = LanguageService.hindi;
    Get.locale = locale;
    Get.find<LanguageService>().currentLocale.value = locale;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: locale,
        theme: AppTheme.forLocale(locale, theme.activePalette),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2.3),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: QuizScreen(),
      ),
    );
    await tester.pumpAndSettle();
    final question = find.byKey(const ValueKey('question_0'));
    final list = find.byKey(const ValueKey('quiz_question_scroll_0'));
    final first = find.byKey(const ValueKey('q0_option0'));
    final progress = find.text('${'quiz_question_label'.tr} 1/5');
    expect(find.descendant(of: list, matching: question), findsOneWidget);
    expect(find.descendant(of: list, matching: progress), findsOneWidget);
    expect(
      tester.widget<Text>(progress).overflow,
      isNot(TextOverflow.ellipsis),
    );
    expect(tester.getTopLeft(first).dy - tester.getBottomLeft(question).dy, 12);

    final controller = Get.find<QuizController>();
    final correct = controller.session.itemOrder.indexOf(
      controller.session.question.correctIds.single,
    );
    final answer = find.byKey(ValueKey('q0_option$correct'));
    await tester.scrollUntilVisible(
      answer,
      170,
      scrollable: find.descendant(of: list, matching: find.byType(Scrollable)),
    );
    await tester.tap(answer.hitTestable());
    await tester.pumpAndSettle();
    expect(controller.score.value, 0);
    final next = find.byKey(const ValueKey('quiz_next'));
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pump(const Duration(milliseconds: 1150));
    expect(controller.session.score, 10);
    expect(Get.find<QuizController>().currentIndex.value, 1);
    final nextList = find.byKey(const ValueKey('quiz_question_scroll_1'));
    final nextScroll = tester.state<ScrollableState>(
      find.descendant(of: nextList, matching: find.byType(Scrollable)),
    );
    expect(nextScroll.position.pixels, 0);
    expect(tester.takeException(), isNull);
  });
}
