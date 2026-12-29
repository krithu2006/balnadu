import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/comic_catalog.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/optical_glass.dart';
import 'package:jain_stories_app/widgets/spring_press_feedback.dart';
import 'color_theme_test.dart' show initialize;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(Get.reset);
  test('Every localized comic page keeps the intrinsic art ratio', () async {
    await initialize();
    final ratios = <String, double>{};
    final errors = <String>{};
    for (final locale in LanguageService.supported) {
      Get.locale = locale;
      for (final story in allStories()) {
        final pages = comicPagesForStory(story.id);
        expect(pages, isNotEmpty);
        for (final page in pages) {
          final path = page.imagePath;
          if (!ratios.containsKey(path)) {
            final bytes = await ui.ImmutableBuffer.fromUint8List(
              await File(path).readAsBytes(),
            );
            final descriptor = await ui.ImageDescriptor.encoded(bytes);
            ratios[path] = descriptor.width / descriptor.height;
            descriptor.dispose();
            bytes.dispose();
          }
          if ((ratios[path]! - page.aspectRatio).abs() > .00001) {
            errors.add('$path ${ratios[path]} vs ${page.aspectRatio}');
          }
        }
      }
    }
    debugPrint('${ratios.length} unique comic assets inspected');
    expect(errors, isEmpty);
  });
  testWidgets(
    'Shared gesture pulls the lens but leaves hit bounds fixed on cancel',
    (t) async {
      const key = ValueKey('target');
      await t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SpringPressFeedback(
              key: key,
              child: OpticalGlass(
                radius: BorderRadius.circular(20),
                lens: Lens.control,
                child: const SizedBox(width: 120, height: 48),
              ),
            ),
          ),
        ),
      );
      final target = find.byKey(key);
      final initial = t.getRect(target);
      final g = await t.startGesture(initial.center);
      await t.pump();
      await t.pump(const Duration(milliseconds: 150));
      await g.moveBy(const Offset(12, -3));
      await t.pump();
      expect(
        t.getCenter(find.byType(OpticalGlass)).dx,
        greaterThan(initial.center.dx),
      );
      expect(t.getRect(target), initial);
      await g.cancel();
      await t.pumpAndSettle();
      expect(t.getRect(find.byType(OpticalGlass)), initial);
    },
  );
}
