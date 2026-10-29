import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/cloud_sync_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'package:jain_stories_app/widgets/auth/cloud_sync_conflict.dart';
import 'cloud_sync_test.dart' show setup;
import '../auth/font_fixture.dart';

void main() {
  const fontDirectory = String.fromEnvironment('AUTH_UI_FONT_DIR');
  const reviewDirectory = String.fromEnvironment('ACCOUNT_UI_REVIEW_DIR');
  final boundary = GlobalKey();
  setUpAll(() async {
    if (fontDirectory.isEmpty) {
      await installAccountFontFixture();
      return;
    }
    const codec = StandardMessageCodec();
    final manifest = Map<Object?, Object?>.from(
      codec.decodeMessage(await rootBundle.load('AssetManifest.bin')) as Map,
    );
    final assets = <String, ByteData>{};
    for (final path in [
      'assets/logo/app_logo_adaptive.png',
      'assets/logo/google_g.png',
    ]) {
      assets[path] = await rootBundle.load(path);
    }
    for (final family in ['Baloo2', 'Nunito', 'Lora']) {
      final bytes = ByteData.sublistView(
        await File('$fontDirectory/$family.ttf').readAsBytes(),
      );
      for (final variant in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        final path = 'review-fonts/$family-$variant.ttf';
        assets[path] = bytes;
        manifest[path] = [
          {'asset': path},
        ];
      }
      for (final weight in ['regular', '500', '600', '700', '800']) {
        await (FontLoader(
          '${family}_$weight',
        )..addFont(Future.value(bytes))).load();
      }
    }
    await (FontLoader('MaterialIcons')..addFont(
          Future.value(
            ByteData.sublistView(
              await File(
                '$fontDirectory/MaterialIcons-Regular.otf',
              ).readAsBytes(),
            ),
          ),
        ))
        .load();
    assets['AssetManifest.bin'] = codec.encodeMessage(manifest)!;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'flutter/assets',
          (message) async =>
              assets[String.fromCharCodes(message!.buffer.asUint8List())],
        );
  });
  tearDown(() => Get.reset());

  Future<void> capture(WidgetTester tester, String name) async {
    if (reviewDirectory.isEmpty) return;
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await render.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory(reviewDirectory).create(recursive: true);
      await File(
        '$reviewDirectory/$name.png',
      ).writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final width in [320.0, 360.0, 390.0, 840.0]) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('account and conflict fit $width dark=$dark scale=$scale', (
          tester,
        ) async {
          final original = AppColors.palette;
          AppColors.palette = AppColorTheme.signature.palette(dark);
          addTearDown(() => AppColors.palette = original);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 900);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final h = (await tester.runAsync(setup))!;
          AppColors.palette = AppColorTheme.signature.palette(dark);
          Widget app(Widget child) => RepaintBoundary(
            key: boundary,
            child: GetMaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.forLocale(null, AppColors.palette),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: child is CloudSyncConflictDialog
                    ? child
                    : SingleChildScrollView(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 600),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: child,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          );
          await tester.pumpWidget(app(AccountSection(auth: h.auth)));
          await tester.pumpAndSettle();
          expect(find.text('Guest mode'), findsOneWidget);
          expect(
            find.text('Progress is stored on this device.'),
            findsOneWidget,
          );
          expect(find.text('Sign in with Google'), findsOneWidget);
          expect(find.text('More sign-in options'), findsOneWidget);
          if (width == 390 && scale == 1) {
            await capture(tester, 'guest-${dark ? 'dark' : 'light'}');
          }
          await tester.runAsync(h.login);
          AppColors.palette = AppColorTheme.signature.palette(dark);
          Get.changeTheme(AppTheme.forLocale(null, AppColors.palette));
          h.backend.changes.add(
            const ParentAccount(
              uid: 'A',
              name: 'Kritharth Jain',
              email: 'kritharth.family@example.com',
            ),
          );
          for (final status in [
            CloudSyncStatus.synced,
            CloudSyncStatus.pending,
            CloudSyncStatus.syncing,
            CloudSyncStatus.offline,
            CloudSyncStatus.needsAttention,
          ]) {
            h.sync.status.value = status;
            h.sync.message.value = status == CloudSyncStatus.offline
                ? 'Progress is saved on this device. Try syncing again when you are online.'
                : null;
            await tester.pump(const Duration(milliseconds: 100));
            expect(find.text(h.sync.statusLabel), findsNothing);
            expect(find.text('Sync now'), findsNothing);
            expect(find.text('Sign out'), findsOneWidget);
            final action = find.widgetWithText(TextButton, 'Sign out');
            await tester.ensureVisible(action);
            expect(tester.widget<TextButton>(action).onPressed, isNotNull);
            expect(tester.takeException(), isNull);
            if (width == 390 &&
                scale == 1 &&
                status == CloudSyncStatus.synced) {
              await tester.pump(const Duration(milliseconds: 300));
              await capture(tester, 'account-${dark ? 'dark' : 'light'}');
            }
          }
          var choice = '';
          await tester.pumpWidget(
            app(
              CloudSyncConflictDialog(
                foreignOwner: false,
                useAccount: () => choice = 'account',
                keepDevice: () => choice = 'device',
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Choose which progress to use'), findsOneWidget);
          expect(find.textContaining('does not copy'), findsOneWidget);
          await tester.ensureVisible(find.text('Use account progress'));
          await tester.tap(find.text('Use account progress'));
          expect(choice, 'account');
          await tester.ensureVisible(find.text('Keep this device progress'));
          await tester.tap(find.text('Keep this device progress'));
          expect(choice, 'device');
          expect(tester.takeException(), isNull);
          if (width == 390 && scale == 1) {
            await capture(tester, 'conflict-${dark ? 'dark' : 'light'}');
          }
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }
}
