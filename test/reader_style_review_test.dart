import 'dart:io';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/screens/story_reader_screen.dart';
import 'package:jain_stories_app/screens/comic_reader_screen.dart';
import 'package:jain_stories_app/screens/settings_screen.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/services/progress_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/widgets/page_flip_view.dart';
import 'package:jain_stories_app/widgets/vertical_flow_view.dart';
import 'color_theme_test.dart' show initialize;

// Optional review captures: READER_REVIEW_DIR=/tmp/balnadu-review flutter test
// test/reader_style_review_test.dart. No generated files enter the repository.
Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  final directory = Platform.environment['READER_REVIEW_DIR'];
  if (directory == null) return;
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pump(const Duration(seconds: 1));
  for (var i = 0; i < 6; i++) {
    final close = find.text('close'.tr);
    if (close.evaluate().isEmpty) break;
    await tester.tap(close.first);
    await tester.pump(const Duration(seconds: 1));
  }
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory(directory).create(recursive: true);
    await File(
      '$directory/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    if (Platform.environment['READER_REVIEW_DIR'] == null) return;
    GoogleFonts.config.allowRuntimeFetching = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async =>
              Directory('artifacts/home-redesign-v2/fonts').absolute.path,
        );
    Future<void> load(String family, String path) async {
      final bytes = await File(path).readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }

    final flutterBin = (Process.runSync('which', ['flutter']).stdout as String)
        .trim();
    final flutterRoot = File(flutterBin).resolveSymbolicLinksSync();
    await load(
      'MaterialIcons',
      '${File(flutterRoot).parent.parent.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    await load(
      'ReviewDevanagari',
      'artifacts/home-redesign-v2/fonts/NotoSansDevanagari_regular.ttf',
    );
    for (final file in Directory(
      'artifacts/home-redesign-v2/fonts',
    ).listSync().whereType<File>()) {
      if (!file.path.endsWith('.ttf')) continue;
      final name = file.uri.pathSegments.last.replaceAll('.ttf', '');
      await load(name, file.path);
      if (name.endsWith('_regular')) {
        await load(name.replaceAll('_regular', ''), file.path);
      }
    }
  });

  tearDown(Get.reset);
  for (final comic in [false, true]) {
    for (final style in ReaderStyle.values) {
      testWidgets(
        '${comic ? 'comic' : 'story'} $style engine and large system text',
        (tester) async {
          final theme = await initialize();
          Get.find<SettingsService>().setReaderStyle(style);
          tester.view.physicalSize = const Size(320, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final key = GlobalKey();
          await tester.pumpWidget(
            GetMaterialApp(
              translations: AppTranslations(),
              locale: const Locale('en'),
              theme: theme.themeData,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.4)),
                child: RepaintBoundary(key: key, child: child),
              ),
              home: comic
                  ? ComicReaderScreen()
                  : StoryReaderScreen(storyId: 'bahubali'),
            ),
          );
          await tester.pump(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
          expect(
            find.byType(PageFlipView),
            style == ReaderStyle.pageFlip ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(VerticalFlowView),
            style == ReaderStyle.verticalFlow ? findsOneWidget : findsNothing,
          );
          expect(tester.takeException(), isNull);
          await capture(
            tester,
            key,
            '${comic ? 'comic' : 'story'}_${style.name}',
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
        },
      );
    }
  }
  testWidgets('reading style selector review', (tester) async {
    final theme = await initialize();
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en'),
        theme: theme.themeData,
        builder: (_, child) => RepaintBoundary(key: key, child: child),
        home: SettingsScreen(),
      ),
    );
    await tester.pumpAndSettle();
    final settings = Get.find<SettingsService>();
    await capture(tester, key, 'settings_page_flip');
    settings.setReaderStyle(ReaderStyle.verticalFlow);
    await tester.pumpAndSettle();
    await capture(tester, key, 'settings_vertical_flow');
    await tester.tap(find.byKey(const ValueKey('settings_reader_style')));
    await tester.pumpAndSettle();
    await capture(tester, key, 'settings');
    expect(tester.takeException(), isNull);
  });
  for (final dark in [false, true]) {
    testWidgets('polished selector ${dark ? 'dark' : 'light'} capture', (
      tester,
    ) async {
      final theme = await initialize();
      theme.setMode(dark ? AppThemeMode.dark : AppThemeMode.light);
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en'),
          theme: theme.themeData,
          builder: (_, child) => RepaintBoundary(key: key, child: child),
          home: SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings_reader_style')));
      await tester.pumpAndSettle();
      await capture(tester, key, 'selector_${dark ? 'dark' : 'light'}');
      expect(tester.takeException(), isNull);
    });
  }

  for (final device in <(String, Size, ReaderStyle)>[
    ('phone', const Size(360, 780), ReaderStyle.verticalFlow),
    ('tablet', const Size(600, 900), ReaderStyle.verticalFlow),
    ('mi_tab', const Size(1100, 1400), ReaderStyle.verticalFlow),
    ('tablet_page_flip', const Size(1100, 1400), ReaderStyle.pageFlip),
  ]) {
    testWidgets('polished illustrated story ${device.$1} capture', (
      tester,
    ) async {
      final theme = await initialize();
      final progress = Get.find<ProgressService>();
      progress.saveReaderPosition('bahubali', 3);
      progress.earlyBirdAchieved.value = true;
      progress.nightOwlAchieved.value = true;
      Get.find<SettingsService>().setReaderStyle(device.$3);
      tester.view.physicalSize = device.$2;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en'),
          theme: theme.themeData,
          builder: (_, child) => RepaintBoundary(key: key, child: child),
          home: StoryReaderScreen(storyId: 'bahubali'),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await capture(tester, key, 'story_${device.$1}_centered');
      if (device.$1 == 'phone') {
        final flow = find.byType(VerticalFlowView);
        final gesture = await tester.startGesture(
          tester.getTopLeft(flow) + const Offset(8, 110),
        );
        await gesture.moveBy(const Offset(0, -30));
        await tester.pump();
        await gesture.moveBy(const Offset(0, -270));
        await tester.pump();
        await capture(tester, key, 'story_phone_drag_50');
        await gesture.up();
        await tester.pump(const Duration(seconds: 1));
        await capture(tester, key, 'story_phone_settled');
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
