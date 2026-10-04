import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:jain_stories_app/screens/home_screen.dart';
import 'package:jain_stories_app/screens/story_detail_screen.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/theme_picker.dart';
import 'package:jain_stories_app/widgets/glass_nav_cluster.dart';
import 'package:jain_stories_app/widgets/auth/password_reset_dialog.dart';
import 'color_theme_test.dart' show initialize;
import 'auth/fake_auth_backend.dart';

// Opt-in real-widget review renders. See tool/visual_polish_review.ps1.
const output = String.fromEnvironment('POLISH_REVIEW_DIR');
const phase = String.fromEnvironment(
  'POLISH_REVIEW_PHASE',
  defaultValue: 'after',
);
const fontDir = String.fromEnvironment('POLISH_FONT_DIR');
const iconFont = String.fromEnvironment('POLISH_ICON_FONT');
const variant = String.fromEnvironment('POLISH_VARIANT', defaultValue: 'phone');

void main() {
  setUpAll(() async {
    if (output.isEmpty) return;
    GoogleFonts.config.allowRuntimeFetching = false;
    const codec = StandardMessageCodec();
    final manifest = Map<Object?, Object?>.from(
      codec.decodeMessage(await rootBundle.load('AssetManifest.bin')) as Map,
    );
    final fontAssets = <String, ByteData>{};
    for (final family in [
      'Baloo2',
      'Nunito',
      'Lora',
      'BalooTamma2',
      'NotoSansKannada',
      'NotoSansDevanagari',
    ]) {
      final bytes = ByteData.sublistView(
        await File('$fontDir/$family.ttf').readAsBytes(),
      );
      for (final variant in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
        'Black',
        'Italic',
        'SemiBoldItalic',
        'BoldItalic',
      ]) {
        final path = 'review-fonts/$family-$variant.ttf';
        fontAssets[path] = bytes;
        manifest[path] = [
          {'asset': path},
        ];
      }
      for (final weight in [
        'regular',
        '500',
        '600',
        '700',
        '800',
        '900',
        'italic',
        '600italic',
        '700italic',
      ]) {
        await (FontLoader(
          '${family}_$weight',
        )..addFont(Future.value(bytes))).load();
      }
      await (FontLoader(family)..addFont(Future.value(bytes))).load();
    }
    // A text font registered here replaces all icon glyphs in every capture.
    if (!iconFont.endsWith('MaterialIcons-Regular.otf')) {
      throw StateError(
        'POLISH_ICON_FONT must point to MaterialIcons-Regular.otf',
      );
    }
    await (FontLoader('MaterialIcons')..addFont(
          Future.value(
            ByteData.sublistView(await File(iconFont).readAsBytes()),
          ),
        ))
        .load();
    fontAssets['AssetManifest.bin'] = codec.encodeMessage(manifest)!;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final path = String.fromCharCodes(message!.buffer.asUint8List());
          if (fontAssets.containsKey(path)) return fontAssets[path];
          final bundled = File('build/unit_test_assets/$path');
          final file = bundled.existsSync() ? bundled : File(path);
          if (file.existsSync()) {
            return ByteData.sublistView(file.readAsBytesSync());
          }
          return null;
        });
  });
  tearDown(Get.reset);

  for (final dark in [false, true]) {
    for (final area in [
      'home',
      'stories',
      'detail',
      'story_reader',
      'comic_reader',
      'profile',
      'settings',
      'about',
      'auth',
      'dialog',
      'theme_picker',
      'palettes',
      'nav_material',
    ]) {
      testWidgets('$area ${dark ? 'dark' : 'light'} review', (tester) async {
        debugDisableShadows = false;
        addTearDown(() => debugDisableShadows = true);
        final theme = await initialize();
        theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
        if (area == 'about' ||
            area == 'comic_reader' ||
            area == 'home' ||
            area == 'nav_material') {
          theme.setColorTheme(
            AppColorTheme.values.byName(
              const String.fromEnvironment(
                'ABOUT_COLOR',
                defaultValue: 'signature',
              ),
            ),
          );
        }
        final progress = Get.find<ProgressService>();
        progress.earlyBirdAchieved.value = true;
        progress.nightOwlAchieved.value = true;
        progress.saveReaderPosition('bahubali', 3);
        final backend = FakeAuthBackend();
        final auth = await AuthService(backend: backend).init();
        backend.resolve();
        addTearDown(() async {
          auth.onClose();
          await backend.changes.close();
        });
        final locale = Locale(
          variant == 'compact_hi'
              ? 'hi'
              : variant == 'compact_kn'
              ? 'kn'
              : 'en',
        );
        Get.find<LanguageService>().currentLocale.value = locale;
        Get.locale = locale;
        final scale =
            variant == 'phone' ||
                variant == 'phone360' ||
                variant == 'phone320' ||
                variant == 'gallery'
            ? 1.0
            : 1.5;
        tester.view.physicalSize = area == 'palettes' || variant == 'gallery'
            ? const Size(900, 1500)
            : variant == 'tablet'
            ? const Size(800, 1100)
            : variant == 'phone'
            ? const Size(390, 844)
            : variant == 'phone360'
            ? const Size(360, 800)
            : const Size(320, 740);
        const reviewWidth = int.fromEnvironment('POLISH_WIDTH');
        if (reviewWidth > 0) {
          tester.view.physicalSize = Size(reviewWidth.toDouble(), 1000);
        }
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey();
        final navSelection = ValueNotifier(0);
        addTearDown(navSelection.dispose);
        final Widget screen;
        switch (area) {
          case 'nav_material':
            screen = Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/stories/vidyucchora/story/story_07.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                  Center(
                    child: ValueListenableBuilder<int>(
                      valueListenable: navSelection,
                      builder: (_, selected, _) => GlassNavCluster(
                        selectedIndex: selected,
                        onDestinationSelected: (value) =>
                            navSelection.value = value,
                        homeLabel: 'Home',
                        profileLabel: 'Profile',
                        searchLabel: 'Search',
                      ),
                    ),
                  ),
                ],
              ),
            );
          case 'palettes':
            screen = _PaletteGallery(dark: dark);
          case 'detail':
            screen = const BahubaliDetailScreen();
          case 'story_reader':
            screen = StoryReaderScreen(storyId: 'bahubali');
          case 'comic_reader':
            screen = ComicReaderScreen();
          case 'settings' || 'theme_picker' || 'dialog':
            screen = SettingsScreen();
          case 'about':
            screen = const AboutPage();
          case 'auth':
            screen = AuthScreen(auth: auth);
          default:
            screen = HomeScreen();
            Get.find<HomeController>().tabIndex.value = area == 'stories'
                ? 1
                : area == 'profile'
                ? 2
                : 0;
        }
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: locale,
            theme: theme.themeData,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: RepaintBoundary(key: key, child: child),
            ),
            home: screen,
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 4));
        for (var i = 0; i < 8; i++) {
          final close = find.text('close'.tr).hitTestable();
          if (close.evaluate().isEmpty) break;
          await tester.tap(close.first);
          await tester.pump(const Duration(seconds: 1));
        }
        if (area == 'comic_reader' &&
            const bool.fromEnvironment('COMIC_MORE')) {
          await tester.tap(find.byKey(const ValueKey('comic_header_more')));
          await tester.pump(const Duration(milliseconds: 500));
        }
        if (area == 'theme_picker') {
          Get.bottomSheet<void>(const ThemePicker(), isScrollControlled: true);
        } else if (area == 'dialog') {
          showPasswordResetDialog(Get.context!, auth, '');
        }
        await tester.pump(const Duration(seconds: 1));
        if (output.isNotEmpty) {
          // Decode large comic artwork across successive real event-loop
          // turns; a single pump can capture its loading placeholder.
          for (var frame = 0; frame < 5; frame++) {
            await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 250));
            });
            await tester.pump(const Duration(seconds: 1));
          }
          await tester.runAsync(() async {
            final boundary =
                key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 1.5);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await Directory(output).create(recursive: true);
            await File(
              '$output/${area}_${dark ? 'dark' : 'light'}_$phase.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
          if (area == 'about') {
            await tester.ensureVisible(find.byKey(const ValueKey('about_faq')));
            await tester.pumpAndSettle();
            await tester.runAsync(() async {
              final boundary =
                  key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              final image = await boundary.toImage(pixelRatio: 1.5);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await File(
                '$output/about_help_${dark ? 'dark' : 'light'}.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          if (area == 'nav_material') {
            final track = find.byKey(const ValueKey('nav_home_profile_glass'));
            final travel = (tester.getSize(track).width - 10) / 2;
            final gesture = await tester.startGesture(
              tester.getCenter(find.byKey(navToggleThumbKey)),
            );
            await tester.pump();
            var previous = 0.0;
            for (final progress in [0.0, .15, .35, .5, .72]) {
              await gesture.moveBy(Offset((progress - previous) * travel, 0));
              previous = progress;
              await tester.pump(const Duration(milliseconds: 150));
              expect(navSelection.value, progress >= .55 ? 2 : 0);
              await tester.runAsync(() async {
                final boundary =
                    key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary;
                final image = await boundary.toImage(pixelRatio: 1.5);
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                await File(
                  '$output/drag_${dark ? 'dark' : 'light'}_$progress.png',
                ).writeAsBytes(bytes!.buffer.asUint8List());
                image.dispose();
              });
            }
            await gesture.cancel();
            await tester.pumpAndSettle();
            navSelection.value = 2;
            await tester.pump();
            for (final frame in [80, 170, 340]) {
              await tester.pump(
                Duration(
                  milliseconds: frame == 80
                      ? 80
                      : frame == 170
                      ? 90
                      : 170,
                ),
              );
              await tester.runAsync(() async {
                final boundary =
                    key.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary;
                final image = await boundary.toImage(pixelRatio: 1.5);
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                await File(
                  '$output/lens_${dark ? 'dark' : 'light'}_${frame}ms.png',
                ).writeAsBytes(bytes!.buffer.asUint8List());
                image.dispose();
              });
            }
          }
        }
        debugDisableShadows = true;
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      }, skip: output.isEmpty);
    }
  }
}

class _PaletteGallery extends StatelessWidget {
  const _PaletteGallery({required this.dark});
  final bool dark;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 18,
        crossAxisSpacing: 18,
        childAspectRatio: 1.2,
        children: [
          for (final option in AppColorTheme.values)
            Builder(
              builder: (context) {
                final p = option.palette(dark);
                return Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: p.background,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: p.secondaryAccent.withValues(alpha: .4),
                    ),
                  ),
                  child: DefaultTextStyle(
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                      color: p.primaryText,
                      fontSize: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          option.label,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          option.moodKey.tr,
                          style: TextStyle(
                            color: p.secondaryText,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.auto_stories_rounded,
                                color: p.secondaryAccent,
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text('read_story'.tr)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        LinearProgressIndicator(
                          value: .6,
                          color: p.secondaryAccent,
                          backgroundColor: p.softGreenTint,
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            for (final color in [
                              p.primaryAccent,
                              p.secondaryAccent,
                              p.violet,
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Icon(
                                  Icons.stars_rounded,
                                  color: color,
                                  size: 30,
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: p.buttonFill,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            'read_story'.tr,
                            style: TextStyle(color: p.onButton, fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    ),
  );
}
