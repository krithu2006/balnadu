// Focused host-side timing of the actual FloatingPageHeader title modes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/data/sample_stories.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/floating_page_header.dart';

import 'comic_floating_review_test.dart' show loadFonts;

void main() {
  setUp(loadFonts);
  testWidgets('measure balanced and original title frame cost', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final results = <Map<String, Object>>[];

    for (final locale in LanguageService.supported) {
      for (final width in [320.0, 390.0]) {
        final scale = locale.languageCode == 'en' ? 1.0 : 1.4;
        tester.view.physicalSize = Size(width, 740);
        Get.locale = locale;
        final title = storyForId('shravanabelagola').title;
        for (final balanced in [false, true]) {
          final samples = <int>[];
          for (var i = 0; i < 16; i++) {
            final watch = Stopwatch()..start();
            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 740),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Scaffold(
                    body: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: FloatingPageHeader(
                          title: title,
                          balanceStoryTitle: balanced,
                          titleKey: ValueKey('perf_title_$i'),
                          trailing: const SizedBox(width: 50, height: 50),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            watch.stop();
            if (i >= 4) samples.add(watch.elapsedMicroseconds);
            expect(tester.takeException(), isNull);
          }
          samples.sort();
          results.add({
            'locale': locale.languageCode,
            'width': width,
            'textScale': scale,
            'balanced': balanced,
            'samples_us': samples,
            'median_us': samples[samples.length ~/ 2],
            'p95_us': samples[(samples.length * .95).floor()],
          });
        }
      }
    }
    final file = File(
      '.codex-review/final_app_visual_consistency/fix2_title/performance.json',
    );
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    // ignore: avoid_print
    print(const JsonEncoder.withIndent('  ').convert(results));
  });
}
