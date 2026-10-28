// Opt-in raster evidence from the production Settings screen.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';

import '../test/color_theme_test.dart' show initialize;
import 'comic_floating_review_test.dart' show loadFonts;

const root = '.codex-review/final_app_visual_consistency';
const phase = String.fromEnvironment(
  'FINAL_VISUAL_PHASE',
  defaultValue: 'before',
);

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);

  for (final dark in [false, true]) {
    for (final target in [0.0, 16.0, 80.0, 250.0, 700.0, -1.0]) {
      testWidgets(
        'Settings $phase ${dark ? 'dark' : 'light'} scroll ${target.toInt()}',
        (tester) async {
          final mode = dark ? 'dark' : 'light';
          final theme = await initialize();
          await Get.find<LanguageService>().init();
          theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(390, 844);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.view.resetPhysicalSize);
          final boundary = GlobalKey();
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: LanguageService.english,
              theme: theme.themeData,
              home: RepaintBoundary(
                key: boundary,
                child: const SettingsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final scroll = tester
              .state<ScrollableState>(
                find
                    .descendant(
                      of: find.byKey(const ValueKey('settings_main_scroll')),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position;
          if (target == -1) {
            scroll.jumpTo(
              250.0.clamp(scroll.minScrollExtent, scroll.maxScrollExtent),
            );
            await tester.pump();
          }
          scroll.jumpTo(
            (target == -1 ? 0.0 : target).clamp(
              scroll.minScrollExtent,
              scroll.maxScrollExtent,
            ),
          );
          await tester.pumpAndSettle();
          final suffix = target == -1 ? 'return_0' : '${target.toInt()}';
          final name = 'settings_${mode}_$suffix';
          await capture(tester, boundary, name);
          final title = tester.getRect(
            find.byKey(const ValueKey('settings_header_title')),
          );
          writeJson('geometry/settings_${mode}_${suffix}_$phase.json', {
            'image': 'screenshots/$phase/$name.png',
            'offset_dp': scroll.pixels,
            'title_rect_dp': [title.left, title.top, title.right, title.bottom],
          });
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}

Future<void> capture(
  WidgetTester tester,
  GlobalKey boundary,
  String name,
) async {
  final render =
      boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await render.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('$root/screenshots/$phase/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void writeJson(String name, Object data) {
  final file = File('$root/$name');
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
}
