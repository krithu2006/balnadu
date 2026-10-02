import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'package:jain_stories_app/widgets/auth/change_password_dialog.dart';
import 'package:jain_stories_app/widgets/auth/password_reset_dialog.dart';
import 'package:jain_stories_app/widgets/auth/password_dialog_components.dart';
import 'fake_auth_backend.dart';

void main() {
  const fontDirectory = String.fromEnvironment('AUTH_UI_FONT_DIR');
  const reviewDirectory = String.fromEnvironment('ACCOUNT_UI_REVIEW_DIR');
  final boundary = GlobalKey();
  setUpAll(() async {
    if (fontDirectory.isEmpty) return;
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

  for (final width in [320.0, 390.0, 840.0]) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('password dialogs fit $width dark=$dark scale=$scale', (
          tester,
        ) async {
          Get.testMode = true;
          SharedPreferences.setMockInitialValues({});
          final backend = FakeAuthBackend();
          final auth = (await tester.runAsync(
            () => AuthService(backend: backend).init(),
          ))!;
          backend.resolve();
          backend.changes.add(
            const ParentAccount(
              uid: 'A',
              name: 'Family parent',
              email: 'parent@example.com',
              providerIds: ['password'],
            ),
          );
          final original = AppColors.palette;
          AppColors.palette = AppColorTheme.signature.palette(dark);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 900);
          addTearDown(() async {
            auth.onClose();
            await backend.changes.close();
            Get.reset();
            AppColors.palette = original;
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.view.resetViewInsets();
          });
          late BuildContext page;
          await tester.pumpWidget(
            GetMaterialApp(
              theme: AppTheme.forLocale(null, AppColors.palette),
              builder: (context, child) => RepaintBoundary(
                key: boundary,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    page = context;
                    return SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: AccountSection(auth: auth),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          showPasswordResetDialog(page, auth, 'parent@example.com');
          await tester.pumpAndSettle();
          expect(find.text('Reset password'), findsOneWidget);
          if (width == 390 && scale == 1) {
            await capture(tester, 'reset-input-${dark ? 'dark' : 'light'}');
          }
          tester.view.viewInsets = const FakeViewPadding(bottom: 240);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('Send reset link'));
          await tester.tap(find.text('Send reset link'));
          await tester.pumpAndSettle();
          expect(find.text('Reset link sent'), findsOneWidget);
          if (width == 390 && scale == 1) {
            await capture(tester, 'reset-success-${dark ? 'dark' : 'light'}');
          }
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('OK'));
          await tester.tap(find.text('OK'));
          await tester.pumpAndSettle();
          showChangePasswordDialog(page, auth);
          await tester.pumpAndSettle();
          expect(find.byType(ChangePasswordDialog), findsOneWidget);
          if (width == 390 && scale == 1) {
            await capture(tester, 'change-${dark ? 'dark' : 'light'}');
          }
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('Cancel'));
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          showDialog<void>(
            context: page,
            builder: (context) => PasswordSuccessDialog(
              title: 'Password changed',
              message:
                  'Your password has been updated. Use your new password the next time you sign in.',
              onDone: () => Navigator.pop(context),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(find.text('Done'));
          await tester.tap(find.text('Done'));
          await tester.pumpAndSettle();
        });
      }
    }
  }
}
