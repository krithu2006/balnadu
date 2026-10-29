import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';

import 'fake_auth_backend.dart';

void main() {
  late FakeAuthBackend backend;
  late AuthService auth;
  final boundaryKey = GlobalKey();
  const reviewDirectory = String.fromEnvironment('AUTH_UI_REVIEW_DIR');
  const fontDirectory = String.fromEnvironment('AUTH_UI_FONT_DIR');
  setUpAll(() async {
    if (fontDirectory.isEmpty) return;
    const codec = StandardMessageCodec();
    final manifestBytes = await rootBundle.load('AssetManifest.bin');
    final manifest = Map<Object?, Object?>.from(
      codec.decodeMessage(manifestBytes) as Map,
    );
    final assets = <String, ByteData>{};
    for (final path in [
      'assets/logo/app_logo_adaptive.png',
      'assets/logo/google_g.png',
    ]) {
      assets[path] = await rootBundle.load(path);
    }
    for (final family in ['Baloo2', 'Nunito', 'Lora']) {
      final file = File('$fontDirectory/$family.ttf');
      final bytes = await file.readAsBytes();
      for (final variant in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        final path = 'review-fonts/$family-$variant.ttf';
        assets[path] = ByteData.sublistView(bytes);
        manifest[path] = [
          {'asset': path},
        ];
      }
      for (final weight in ['regular', '500', '600', '700', '800']) {
        await (FontLoader(
          '${family}_$weight',
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    final icons = await File(
      '$fontDirectory/MaterialIcons-Regular.otf',
    ).readAsBytes();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(Future.value(ByteData.sublistView(icons)))).load();
    assets['AssetManifest.bin'] = codec.encodeMessage(manifest)!;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'flutter/assets',
          (message) async =>
              assets[String.fromCharCodes(message!.buffer.asUint8List())],
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    backend = FakeAuthBackend();
    auth = await AuthService(backend: backend).init();
    backend.resolve();
  });
  tearDown(() async {
    auth.onClose();
    await backend.changes.close();
  });

  Future<void> capture(WidgetTester tester, String name) async {
    if (reviewDirectory.isEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    final boundary =
        boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(reviewDirectory).create(recursive: true);
      await File(
        '$reviewDirectory/$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0]) {
    for (final dark in [false, true]) {
      testWidgets('welcome composition $width dark=$dark', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final original = AppColors.palette;
        addTearDown(() => AppColors.palette = original);
        AppColors.palette = AppColorTheme.signature.palette(dark);
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.forLocale(null, AppColors.palette),
              home: AuthScreen(auth: auth),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final logo = tester.widget<Image>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Image && widget.semanticLabel == 'Balnadu logo',
          ),
        );
        expect(
          (logo.image as AssetImage).assetName,
          'assets/logo/app_logo_adaptive.png',
        );
        expect(
          tester.getSize(find.bySemanticsLabel('Balnadu logo')),
          const Size(48, 48),
        );
        expect(find.text('Continue with Google'), findsNothing);
        final begin = find.text('Begin the journey');
        await tester.ensureVisible(begin);
        expect(
          tester
              .getSize(
                find.ancestor(of: begin, matching: find.byType(OutlinedButton)),
              )
              .height,
          greaterThanOrEqualTo(48),
        );
        await capture(
          tester,
          'welcome-${width.toInt()}-${dark ? 'dark' : 'light'}',
        );
        for (final action in [
          'I already have an account',
          'Begin the journey',
        ]) {
          await tester.ensureVisible(find.text(action));
          await tester.tap(find.text(action));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Continue with Google'), findsOneWidget);
          expect(
            find.byType(TextField),
            findsNWidgets(action.startsWith('I ') ? 2 : 4),
          );
          await capture(
            tester,
            '${action.startsWith('I ') ? 'returning' : 'first-time'}-${width.toInt()}-${dark ? 'dark' : 'light'}',
          );
          await tester.ensureVisible(find.byKey(const ValueKey('auth_back')));
          await tester.tap(find.byKey(const ValueKey('auth_back')));
          await tester.pumpAndSettle();
        }
      });
    }
  }

  testWidgets('short screen scrolls to guest and privacy note', (tester) async {
    tester.view.physicalSize = const Size(320, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: AuthScreen(auth: auth),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Guest progress stays on this device.'),
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Continue as guest'));
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();
    expect(auth.guest.value, isTrue);
  });

  testWidgets('account uses Google photo URL and falls back when it fails', (
    tester,
  ) async {
    backend.initialAccount = const ParentAccount(
      name: 'Guardian',
      email: 'parent@example.com',
      photoUrl: 'https://example.com/unavailable-photo.png',
    );
    backend.resolve();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: AccountSection(auth: auth)),
      ),
    );
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url, backend.initialAccount!.photoUrl);
    expect(find.byIcon(Icons.account_circle_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact guest account and signed-in account render natively', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final original = AppColors.palette;
    addTearDown(() => AppColors.palette = original);
    AppColors.palette = AppColorTheme.signature.palette(true);
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.forLocale(null, AppColors.palette),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: AccountSection(auth: auth),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .getSize(
            find.ancestor(
              of: find.text('Sign in with Google'),
              matching: find.byType(OutlinedButton),
            ),
          )
          .width,
      lessThan(400),
    );
    await capture(tester, 'account-guest-dark');
    backend.initialAccount = const ParentAccount(
      name: 'Kritharth Jain',
      email: 'parent@example.com',
    );
    backend.resolve();
    await tester.pumpAndSettle();
    await capture(tester, 'account-parent-dark');
    expect(find.text('Sign out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
