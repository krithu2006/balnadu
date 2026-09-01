import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:jain_stories_app/services/glossary_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/glossary_text.dart';

void main() {
  tearDown(() {
    AppColors.palette = AppPalette.light;
    Get.reset();
  });

  testWidgets('animated word highlight preserves glossary interaction', (
    tester,
  ) async {
    Get.reset();
    Get.put(GlossaryService());
    const activeWordKey = ValueKey('karaoke-word-0-6');

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GlossaryText(
            text: 'Ahimsa brings peace.',
            style: TextStyle(fontSize: 20),
            highlightSentenceStart: 0,
            highlightSentenceEnd: 20,
            highlightWordStart: 0,
            highlightWordEnd: 6,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 95));

    expect(find.byKey(activeWordKey), findsOneWidget);
    final tapTarget = tester.widget<GestureDetector>(
      find.descendant(
        of: find.byKey(activeWordKey),
        matching: find.byType(GestureDetector),
      ),
    );
    expect(tapTarget.onTap, isNotNull);

    // The fallback keeps the sentence wash without constructing a word pop.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GlossaryText(
            text: 'Ahimsa brings peace.',
            style: TextStyle(fontSize: 20),
            highlightSentenceStart: 0,
            highlightSentenceEnd: 20,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(activeWordKey), findsNothing);

    // The same gold treatment also builds against the warm dark palette.
    AppColors.palette = AppPalette.dark;
    await tester.pumpWidget(
      const MaterialApp(
        themeMode: ThemeMode.dark,
        home: Scaffold(
          body: GlossaryText(
            text: 'Ahimsa brings peace.',
            style: TextStyle(fontSize: 20),
            highlightSentenceStart: 0,
            highlightSentenceEnd: 20,
            highlightWordStart: 0,
            highlightWordEnd: 6,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 190));
    expect(find.byKey(activeWordKey), findsOneWidget);
  });
}
