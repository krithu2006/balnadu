// Real host Flutter renders and pointer-driven frames, not Android measurements.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jain_stories_app/dev/motion_lab/motion_lab.dart';
import 'package:jain_stories_app/dev/motion_lab/lab_widgets.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'comic_floating_review_test.dart' show loadFonts;

const output = '.codex-review/motion_lab';
void main() {
  setUp(loadFonts);
  testWidgets(
    'capture full lab and every interactive demo in both appearances',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      Future<void> capture(String name) async {
        await t.pump();
        await t.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('$output/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await t.pumpWidget(
        RepaintBoundary(key: boundary, child: const BalnaduMotionLab()),
      );
      await t.pumpAndSettle();
      await capture('lab_header');
      // Scroll the actual lab to check its integrated layout.
      for (var i = 0; i < 5; i++) {
        await t.drag(
          find.byKey(const ValueKey('lab-scroll')),
          const Offset(0, -430),
        );
        await t.pumpAndSettle();
        await capture('lab_scroll_$i');
        expect(t.takeException(), isNull);
      }
      for (final dark in [false, true]) {
        final mode = dark ? 'dark' : 'light';
        for (var demo = 0; demo < 5; demo++) {
          Widget control;
          switch (demo) {
            case 0:
              control = SpringGlassButton(
                label: 'Read',
                icon: Icons.menu_book_rounded,
                onPressed: () {},
              );
            case 1:
            case 4:
              control = ExpandingReadingPill(
                compactLabel: demo == 1 ? 'Continue Reading' : 'Read',
                storyLabel: demo == 1 ? 'Continue Reading' : 'Read Story',
                comicLabel: 'Read Comic',
                resume: demo == 1,
                onAction: (_) {},
              );
            case 2:
              control = MagneticSelector(
                labels: const ['Stories', 'Comics', 'Favorites'],
                onChanged: (_) {},
              );
            default:
              control = SpringGlassButton(
                label: 'Favorites',
                icon: Icons.favorite_border_rounded,
                interactiveLighting: true,
                onPressed: () {},
              );
          }
          await t.pumpWidget(
            RepaintBoundary(
              key: boundary,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: AppTheme.forLocale(
                  const Locale('en'),
                  AppColorTheme.signature.palette(dark),
                ),
                home: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 65),
                        Text(
                          'BALNADU / MOTION LAB',
                          style: TextStyle(
                            color: AppColorTheme.signature
                                .palette(dark)
                                .goldText,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          [
                            'Bouncy glass pill',
                            'Continue your journey',
                            'Magnetic selection',
                            'Light at your fingertips',
                            'Choose your reading journey',
                          ][demo],
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text('$mode appearance · Native Flutter spring'),
                        const SizedBox(height: 65),
                        RepaintBoundary(child: control),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final stem = '${demo + 1}_$mode';
          await capture('${stem}_rest');
          var frame = 0;
          Future<void> tick() async {
            await t.pump(const Duration(milliseconds: 33));
            await capture(
              'frames/$stem/${(frame++).toString().padLeft(4, '0')}',
            );
          }

          if (demo == 0 || demo == 3) {
            final g = await t.startGesture(t.getCenter(find.byType(InkWell)));
            for (var i = 0; i < 8; i++) {
              await tick();
            }
            await capture('${stem}_pressed');
            await g.up();
          } else if (demo == 2) {
            await t.tap(find.text('Favorites'));
          } else {
            await t.tap(
              find.text(demo == 1 ? 'Continue Reading' : 'Read').last,
            );
          }
          for (var i = 0; i < 24; i++) {
            await tick();
          }
          await t.pumpAndSettle();
          await capture('${stem}_active');
          if (demo == 1 || demo == 4) {
            await t.tap(find.byTooltip('Collapse'));
            for (var i = 0; i < 24; i++) {
              await tick();
            }
            await t.pumpAndSettle();
          }
          expect(t.takeException(), isNull);
        }
      }
    },
  );
  testWidgets('localized large-text evidence', (t) async {
    t.view.physicalSize = const Size(320, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    for (final language in ['kn', 'hi']) {
      final labels = language == 'kn'
          ? ['ಓದಿ', 'ಕಥೆ ಓದಿ', 'ಕಾಮಿಕ್ ಓದಿ', 'ಕಥೆಗಳು', 'ಕಾಮಿಕ್ಸ್', 'ಮೆಚ್ಚಿನವು']
          : [
              'पढ़ें',
              'कहानी पढ़ें',
              'कॉमिक पढ़ें',
              'कहानियाँ',
              'कॉमिक्स',
              'पसंदीदा',
            ];
      final boundary = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.forLocale(
            Locale(language),
            AppColorTheme.signature.palette(false),
          ),
          home: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: RepaintBoundary(
                key: boundary,
                child: ColoredBox(
                  color: AppColorTheme.signature.palette(false).cream,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Text(
                            'Balnadu Motion Lab',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 20),
                          MagneticSelector(
                            key: UniqueKey(),
                            labels: labels.sublist(3),
                            onChanged: (_) {},
                          ),
                          const SizedBox(height: 20),
                          ExpandingReadingPill(
                            key: UniqueKey(),
                            compactLabel: labels[0],
                            storyLabel: labels[1],
                            comicLabel: labels[2],
                            onAction: (_) {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(labels[0]).last);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '$output/${language}_large_text.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
  });
}
