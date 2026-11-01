import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/licenses_page.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Get.testMode = true;

  Future<void> pumpAbout(
    WidgetTester tester, {
    double textScale = 1,
    AppThemeMode mode = AppThemeMode.light,
    AppColorTheme color = AppColorTheme.signature,
    GlobalKey? captureKey,
    Locale locale = LanguageService.english,
  }) async {
    SharedPreferences.setMockInitialValues({});
    Get.reset();
    await Get.putAsync(() => ProfileService().init());
    await Get.putAsync(() => LanguageService().init());
    final theme = await Get.putAsync(() => AppThemeService().init());
    theme.setMode(mode);
    theme.setColorTheme(color);
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: LanguageService.english,
        theme: theme.themeData,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: captureKey == null
                ? const AboutPage()
                : RepaintBoundary(key: captureKey, child: const AboutPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Optional actual About-page captures, using the app widget tree and fonts.
  // ABOUT_REVIEW_DIR=/tmp/about-review flutter test test/about_page_test.dart
  setUpAll(() async {
    if (Platform.environment['ABOUT_REVIEW_DIR'] == null) return;
    GoogleFonts.config.allowRuntimeFetching = false;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => Directory('artifacts/home-redesign-v2/fonts').absolute.path,
    );
    final flutterBin = (Process.runSync('which', ['flutter']).stdout as String)
        .trim();
    final flutterRoot = File(flutterBin).resolveSymbolicLinksSync();
    final fonts = <String, String>{
      'MaterialIcons':
          '${File(flutterRoot).parent.parent.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    };
    for (final file in Directory(
      'artifacts/home-redesign-v2/fonts',
    ).listSync().whereType<File>()) {
      if (!file.path.endsWith('.ttf')) continue;
      final name = file.uri.pathSegments.last.replaceAll('.ttf', '');
      fonts[name] = file.path;
      if (name.endsWith('_regular')) {
        fonts[name.replaceAll('_regular', '')] = file.path;
      }
    }
    for (final entry in fonts.entries) {
      final data = await File(entry.value).readAsBytes();
      await (FontLoader(
        entry.key,
      )..addFont(Future.value(ByteData.sublistView(data)))).load();
    }
  });

  tearDown(Get.reset);

  const apkChannel = MethodChannel('balnadu/installed_apk');
  const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
  const urlChannel = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    for (final channel in [apkChannel, shareChannel, urlChannel]) {
      messenger.setMockMethodCallHandler(channel, null);
    }
  });

  for (final width in [360.0, 390.0]) {
    for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
      testWidgets('About identity capture at ${width.toInt()}dp ${mode.name}', (
        tester,
      ) async {
        final directory = Platform.environment['ABOUT_REVIEW_DIR'];
        if (directory == null) return;
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final captureKey = GlobalKey();
        await pumpAbout(tester, mode: mode, captureKey: captureKey);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pumpAndSettle();
        final logo = find.byKey(const ValueKey('about_brand_image'));
        final logoRect = tester.getRect(logo);
        expect(logoRect.width, inInclusiveRange(112, 120));
        expect(logoRect.height, inInclusiveRange(112, 120));
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(milliseconds: 100));
        final boundary =
            captureKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory(directory).create(recursive: true);
          await File(
            '$directory/about_${width.toInt()}_${mode.name}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      });
    }
  }

  for (final (width, scale) in [
    (320.0, 1.0),
    (320.0, 1.8),
    (400.0, 1.0),
    (800.0, 1.8),
  ]) {
    testWidgets('identity card fits width $width at text scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpAbout(tester, textScale: scale);

      final hero = find.byKey(const ValueKey('about_identity_card'));
      expect(hero, findsOneWidget);
      expect(find.text('Balnadu'), findsOneWidget);
      expect(find.text('Jain Stories for\nYoung Minds'), findsOneWidget);
      expect(find.text('about_identity_description'.tr), findsOneWidget);
      expect(
        find.image(
          Image.asset('assets/images/about/about_header_bg.png').image,
        ),
        findsOneWidget,
      );
      expect(tester.getRect(hero).width, lessThanOrEqualTo(width - 40));
      // The decorative layer must cover the whole card, not a partial tile.
      final background = find.byKey(const ValueKey('about_header_background'));
      expect(tester.getRect(background), tester.getRect(hero));
      expect(tester.widget<Image>(background).fit, BoxFit.cover);
      final members = find.text('MEMBERS AND CONTRIBUTORS');
      expect(
        tester.getTopLeft(hero).dy,
        lessThan(tester.getTopLeft(members).dy),
      );
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('HELP & SUPPORT'),
        450,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('HELP & SUPPORT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0]) {
    testWidgets('floating About title capsule and groups fit $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final color in [AppColorTheme.signature, AppColorTheme.peacock]) {
        for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
          await pumpAbout(tester, color: color, mode: mode, textScale: 1.5);
          final title = find.byKey(const ValueKey('about_page_title'));
          expect(
            find.ancestor(of: title, matching: find.byType(GlassSurface)),
            findsOneWidget,
          );
          expect(tester.widget<Text>(title).style!.fontSize, 32);
          expect(tester.getRect(title).right, lessThanOrEqualTo(width - 20));
          await tester.ensureVisible(find.byKey(const ValueKey('about_faq')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    });
  }

  for (final locale in [Locale('en'), Locale('hi'), Locale('kn')]) {
    testWidgets('About title remains readable in ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpAbout(tester, locale: locale, textScale: 1.8);
      final title = tester.widget<Text>(
        find.byKey(const ValueKey('about_page_title')),
      );
      expect(title.data, 'about_title'.tr);
      expect(title.maxLines, 1);
      expect(
        title.style!.fontFamily,
        contains(switch (locale.languageCode) {
          'hi' => 'NotoSansDevanagari',
          'kn' => 'NotoSansKannada',
          _ => 'Lora',
        }),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('identity card builds across all palettes and brightness modes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final color in AppColorTheme.values) {
      for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
        await pumpAbout(tester, color: color, mode: mode);
        expect(
          find.byKey(const ValueKey('about_identity_card')),
          findsOneWidget,
        );
        final logo = tester.widget<Image>(
          find.byKey(const ValueKey('about_brand_image')),
        );
        expect(
          (logo.image as AssetImage).assetName,
          'assets/logo/app_logo_adaptive.png',
        );
        expect(logo.fit, BoxFit.contain);
        expect(logo.color, isNull);
        expect(logo.opacity, isNull);
        expect(logo.excludeFromSemantics, isTrue);
        final logoBounds = tester.getRect(
          find.byKey(const ValueKey('about_brand_image')),
        );
        final iconSize = tester.getSize(find.byType(AboutBrandIcon));
        expect(logoBounds.width, closeTo(iconSize.width, .001));
        expect(logoBounds.height, closeTo(iconSize.height, .001));
        expect(find.byKey(const ValueKey('about_brand_frame')), findsNothing);
        expect(
          tester.takeException(),
          isNull,
          reason: '${color.name} ${mode.name}',
        );
      }
    }
    await pumpAbout(tester, mode: AppThemeMode.system);
    expect(find.byKey(const ValueKey('about_identity_card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('brand logo has no tile, plate, border, or clipping', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);
    final imageFinder = find.byKey(const ValueKey('about_brand_image'));
    final imageRect = tester.getRect(imageFinder);
    expect(imageRect.width, greaterThanOrEqualTo(112));
    expect(imageRect.height, greaterThanOrEqualTo(112));
    expect(find.byKey(const ValueKey('about_brand_frame')), findsNothing);
    expect(
      find.ancestor(
        of: imageFinder,
        matching: find.byKey(const ValueKey('about_brand_frame')),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('whole contributor rows open exact external profiles with semantics', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(urlChannel, (call) async {
      calls.add(call);
      return true;
    });
    await pumpAbout(tester);
    final semantics = tester.ensureSemantics();

    const profiles = {
      'Kritharth Jain':
          'https://www.linkedin.com/in/kritharthjain?utm_source=share_via&utm_content=profile&utm_medium=member_android',
      'Pranith D Jain':
          'https://www.linkedin.com/in/pranith-d-jain-33742132b?utm_source=share_via&utm_content=profile&utm_medium=member_android',
      'Akarsha B. Jain':
          'https://www.linkedin.com/in/dr-akarsha-b-2aa756126?utm_source=share_via&utm_content=profile&utm_medium=member_ios',
    };
    for (final entry in profiles.entries) {
      final row = find.ancestor(
        of: find.text(entry.key),
        matching: find.byType(InkWell),
      );
      expect(row, findsOneWidget);
      await tester.ensureVisible(row);
      final bounds = tester.getRect(row);
      await tester.tapAt(Offset(bounds.right - 2, bounds.center.dy));
      await tester.pump();
      expect(calls.last.arguments['url'], entry.value);
      expect(calls.last.arguments['useWebView'], false);
      expect(calls.last.arguments['useSafariVC'], false);
      final node = tester.getSemantics(row);
      expect(node.label, contains(entry.key));
      expect(node.hint, 'Opens external profile.');
    }
    expect(calls.length, 3);
    semantics.dispose();
  });

  for (final throwsError in [false, true]) {
    testWidgets('external link failure is visible (throws: $throwsError)', (
      tester,
    ) async {
      messenger.setMockMethodCallHandler(urlChannel, (_) async {
        if (throwsError) throw PlatformException(code: 'unavailable');
        return false;
      });
      await pumpAbout(tester);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -420));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Akarsha B. Jain'));
      await tester.pumpAndSettle();
      expect(find.text('Unable to open this link.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final scenario in [
    'single',
    'split',
    'native error',
    'invalid result',
    'share error',
    'ios',
    'linux',
  ]) {
    testWidgets('Share Balnadu: $scenario', (tester) async {
      debugDefaultTargetPlatformOverride = switch (scenario) {
        'ios' => TargetPlatform.iOS,
        'linux' => TargetPlatform.linux,
        _ => TargetPlatform.android,
      };
      var nativeCalls = 0;
      final shares = <MethodCall>[];
      messenger.setMockMethodCallHandler(apkChannel, (call) async {
        nativeCalls++;
        expect(call.method, 'prepareShare');
        expect(call.arguments, isNull);
        if (scenario == 'native error') {
          throw PlatformException(code: 'apk_unavailable');
        }
        if (scenario == 'invalid result') return null;
        return scenario == 'split'
            ? {'status': 'split'}
            : {'status': 'ready', 'path': '/cache/share/Balnadu.apk'};
      });
      messenger.setMockMethodCallHandler(shareChannel, (call) async {
        shares.add(call);
        if (scenario == 'share error') {
          throw PlatformException(code: 'unavailable');
        }
        return 'sent';
      });
      await pumpAbout(tester);
      await tester.ensureVisible(find.text('Share Balnadu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share Balnadu'));
      await tester.pumpAndSettle();
      final nonAndroid = scenario == 'ios' || scenario == 'linux';
      expect(nativeCalls, nonAndroid ? 0 : 1);
      if (scenario == 'split') {
        expect(shares, isEmpty);
        expect(
          find.text('This installation can’t be shared as a single APK.'),
          findsOneWidget,
        );
      } else if (scenario == 'native error' || scenario == 'invalid result') {
        expect(shares, isEmpty);
        expect(
          find.text('Couldn’t prepare Balnadu for sharing.'),
          findsOneWidget,
        );
      } else {
        expect(shares, hasLength(1));
        expect(shares.single.arguments['text'], 'about_share_message'.tr);
        if (nonAndroid) {
          expect(shares.single.arguments['paths'], isNull);
        } else {
          expect(shares.single.arguments['paths'], [
            '/cache/share/Balnadu.apk',
          ]);
          expect(shares.single.arguments['mimeTypes'], [
            'application/vnd.android.package-archive',
          ]);
        }
        if (scenario == 'share error') {
          expect(
            find.text('Couldn’t prepare Balnadu for sharing.'),
            findsOneWidget,
          );
        }
      }
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('Share Balnadu prepares the installed APK on every tap', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    var preparations = 0;
    final shares = <MethodCall>[];
    messenger.setMockMethodCallHandler(apkChannel, (call) async {
      expect(call.method, 'prepareShare');
      expect(call.arguments, isNull);
      preparations++;
      return {'status': 'ready', 'path': '/cache/share/Balnadu.apk'};
    });
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      shares.add(call);
      return 'sent';
    });
    await pumpAbout(tester);
    await tester.ensureVisible(find.text('Share Balnadu'));
    await tester.pumpAndSettle();

    for (var tap = 1; tap <= 2; tap++) {
      await tester.tap(find.text('Share Balnadu'));
      await tester.pumpAndSettle();
      expect(preparations, tap);
      expect(shares, hasLength(tap));
      expect(shares.last.arguments['paths'], ['/cache/share/Balnadu.apk']);
      expect(shares.last.arguments['mimeTypes'], [
        'application/vnd.android.package-archive',
      ]);
    }
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('shows the exact contributor names and About content', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);

    expect(find.text('Akarsha B. Jain'), findsOneWidget);
    expect(find.text('Kritharth Jain'), findsOneWidget);
    expect(find.text('Pranith D Jain'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('HELP & SUPPORT'),
      400,
      scrollable: scrollable,
    );
    expect(find.text('FAQ'), findsOneWidget);
    expect(find.text('Contact Support'), findsOneWidget);
    expect(find.text('Report an Issue'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('English • Hindi • Kannada'),
      400,
      scrollable: scrollable,
    );
    expect(find.text('English • Hindi • Kannada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('contributor portraits render in the requested order and crop', (
    tester,
  ) async {
    const expected = [
      (
        name: 'Kritharth Jain',
        initials: 'K',
        asset: 'assets/images/contributors/kritharth_jain.jpg',
        alignment: Alignment.topCenter,
      ),
      (
        name: 'Pranith D Jain',
        initials: 'P',
        asset: 'assets/images/contributors/pranith_d_jain.jpg',
        alignment: Alignment(0, -.04),
      ),
      (
        name: 'Akarsha B. Jain',
        initials: 'AJ',
        asset: 'assets/images/contributors/akarsha_b_jain.jpg',
        alignment: Alignment.center,
      ),
    ];

    for (final width in [320.0, 374.0, 390.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      await pumpAbout(tester);

      final positions = <double>[];
      final nameStyles = <TextStyle>[];
      final roleStyles = <TextStyle>[];
      final detailStyles = <TextStyle>[];
      final avatarSizes = <Size>[];
      for (final contributor in expected) {
        final name = find.text(contributor.name);
        positions.add(tester.getTopLeft(name).dy);
        final nameWidget = tester.widget<Text>(name);
        nameStyles.add(nameWidget.style!);
        final row = find.ancestor(of: name, matching: find.byType(InkWell));
        final rowTexts = tester
            .widgetList<Text>(
              find.descendant(of: row, matching: find.byType(Text)),
            )
            .toList();
        expect(rowTexts, hasLength(3));
        roleStyles.add(rowTexts[1].style!);
        detailStyles.add(rowTexts[2].style!);

        final portraitFinder = find.byKey(
          ValueKey('about_contributor_portrait_${contributor.initials}'),
        );
        final portrait = tester.widget<Image>(portraitFinder);
        expect(
          portrait.image,
          isA<AssetImage>().having(
            (image) => image.assetName,
            'assetName',
            contributor.asset,
          ),
        );
        expect(portrait.fit, BoxFit.cover);
        expect(portrait.alignment, Alignment.center);
        final transformFinder = find.byKey(
          ValueKey(
            'about_contributor_portrait_transform_${contributor.initials}',
          ),
        );
        expect(transformFinder, findsOneWidget);
        final portraitTransform = tester.widget<Transform>(transformFinder);
        expect(portraitTransform.alignment, contributor.alignment);
        expect(
          portraitTransform.transform.getMaxScaleOnAxis(),
          closeTo(1.04, .001),
        );
        expect(
          find.ancestor(of: portraitFinder, matching: find.byType(ClipOval)),
          findsOneWidget,
        );
        expect(tester.getSize(row).width, lessThanOrEqualTo(width - 40));
        final avatar = find.byKey(
          ValueKey('about_contributor_avatar_${contributor.initials}'),
        );
        avatarSizes.add(tester.getSize(avatar));
        final rowPadding = tester.widget<Padding>(
          find.ancestor(of: name, matching: find.byType(Padding)).first,
        );
        expect(rowPadding.padding, const EdgeInsets.symmetric(vertical: 12));
        final chevron = find.descendant(
          of: row,
          matching: find.byIcon(Icons.chevron_right_rounded),
        );
        expect(
          tester.getCenter(chevron).dy,
          closeTo(tester.getCenter(row).dy, .1),
        );
      }
      expect(positions[0], lessThan(positions[1]));
      expect(positions[1], lessThan(positions[2]));
      expect(avatarSizes.toSet(), {const Size(56, 56)});
      for (final style in nameStyles.skip(1)) {
        expect(style.fontSize, nameStyles.first.fontSize);
        expect(style.fontWeight, nameStyles.first.fontWeight);
        expect(style.height, nameStyles.first.height);
      }
      for (final styles in [roleStyles, detailStyles]) {
        for (final style in styles.skip(1)) {
          expect(style.fontSize, styles.first.fontSize);
          expect(style.fontWeight, styles.first.fontWeight);
          expect(style.height, styles.first.height);
        }
      }
      expect(tester.takeException(), isNull, reason: 'width $width');
    }
  });

  testWidgets('Akarsha contributor text omits funding', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);

    final row = find.ancestor(
      of: find.text('Akarsha B. Jain'),
      matching: find.byType(InkWell),
    );
    final rowTexts = tester
        .widgetList<Text>(find.descendant(of: row, matching: find.byType(Text)))
        .toList();
    expect(rowTexts.map((text) => text.data), [
      'Akarsha B. Jain',
      'Founder, Concept',
      'Original Concept • Project Initiation',
    ]);
    expect(
      rowTexts.map((text) => text.data).join(' '),
      isNot(contains('Funding')),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('FAQ reuses the existing questions', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('about_faq')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('about_faq')));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 100));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('about_faq')));
    await tester.pumpAndSettle();

    expect(find.text('How do I switch languages?'), findsOneWidget);
    expect(find.text('How does the reading streak work?'), findsOneWidget);
  });

  testWidgets('Open Source Licenses opens the floating registry page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAbout(tester);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('about_licenses')),
      500,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('about_licenses')));
    await tester.pumpAndSettle();

    expect(find.byType(BalnaduLicensesPage), findsOneWidget);
  });
}
