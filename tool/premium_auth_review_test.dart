// Actual production Flutter widgets, synthetic auth backend, local review fonts.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import '../test/auth/fake_auth_backend.dart';
import 'comic_floating_review_test.dart' show loadFonts;

const phase = String.fromEnvironment(
  'AUTH_REVIEW_PHASE',
  defaultValue: 'after',
);
const root = String.fromEnvironment(
  'AUTH_REVIEW_ROOT',
  defaultValue: '.codex-review/premium_auth',
);

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$root/package/screenshots/$phase/$name.png');
    file.parent.createSync(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final spec in [
    (390.0, 844.0, 'en', true),
    (390.0, 844.0, 'en', false),
    (320.0, 568.0, 'en', true),
    (390.0, 844.0, 'hi', true),
    (390.0, 844.0, 'kn', false),
    (800.0, 600.0, 'en', true),
  ]) {
    testWidgets('$phase capture $spec', (tester) async {
      // This opt-in test lives under tool/ and uses synthetic preferences only.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      final backend = FakeAuthBackend();
      final auth = await AuthService(backend: backend).init();
      backend.resolve();
      addTearDown(() async {
        auth.onClose();
        await backend.changes.close();
      });
      tester.view.physicalSize = Size(spec.$1, spec.$2);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final key = GlobalKey();
      Get.locale = Locale(spec.$3);
      final palette = AppColorTheme.signature.palette(spec.$4);
      AppColors.palette = palette;
      final prefix =
          '${spec.$1.toInt()}_${spec.$3}_${spec.$4 ? 'dark' : 'light'}';
      Widget shell({Key? entryKey}) => RepaintBoundary(
        key: key,
        child: GetMaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(spec.$3),
          theme: AppTheme.forLocale(Locale(spec.$3), palette),
          home: AuthScreen(key: entryKey, auth: auth),
        ),
      );
      await tester.pumpWidget(shell());
      // Image-stream completions cross the test clock; pump between IO turns.
      for (var frame = 0; frame < 12; frame++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pumpAndSettle();
      if (phase == 'after' && prefix == '390_en_dark') {
        await tester.pumpWidget(
          shell(entryKey: const ValueKey('fresh_opening')),
        );
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 32));
          await capture(
            tester,
            key,
            'motion_opening_${i.toString().padLeft(2, '0')}',
          );
        }
        await tester.pumpAndSettle();
      }
      await capture(tester, key, '${prefix}_welcome');
      await tester.ensureVisible(find.text(authText('auth_begin')));
      await tester.tap(find.text(authText('auth_begin')));
      if (phase == 'after' && prefix == '390_en_dark') {
        for (var i = 0; i < 9; i++) {
          await tester.pump(const Duration(milliseconds: 32));
          await capture(
            tester,
            key,
            'motion_create_${i.toString().padLeft(2, '0')}',
          );
        }
      }
      await tester.pumpAndSettle();
      await capture(tester, key, '${prefix}_create');
      if (phase == 'after') {
        await tester.ensureVisible(find.text(authText('auth_create')));
        await capture(tester, key, '${prefix}_create_actions');
        await tester.ensureVisible(
          find.byKey(const ValueKey('auth_confirmation')),
        );
        await tester.tap(find.byKey(const ValueKey('auth_confirmation')));
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        await capture(tester, key, '${prefix}_create_keyboard');
        tester.view.resetViewInsets();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text(authText('auth_login')));
      await tester.tap(find.text(authText('auth_login')));
      await tester.pumpAndSettle();
      await capture(tester, key, '${prefix}_login');
      await tester.ensureVisible(find.text(authText('auth_forgot')));
      await tester.tap(find.text(authText('auth_forgot')));
      await tester.pumpAndSettle();
      await capture(tester, key, '${prefix}_reset');
      if (phase == 'after') {
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        await capture(tester, key, '${prefix}_reset_keyboard');
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
      }
      if (phase == 'after' && prefix == '390_en_dark') {
        await tester.enterText(
          find.byKey(const ValueKey('reset_email')),
          'review@example.test',
        );
        await tester.ensureVisible(find.text(authText('auth_reset_send')));
        await tester.tap(find.text(authText('auth_reset_send')));
        await tester.pumpAndSettle();
        await capture(tester, key, '${prefix}_reset_success');
        await tester.tap(find.text(authText('auth_ok')));
      } else {
        await tester.ensureVisible(find.text(authText('auth_cancel')));
        await tester.tap(find.text(authText('auth_cancel')));
      }
      await tester.pumpAndSettle();
      if (phase == 'after') {
        await tester.tap(find.byType(TextFormField).first);
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        await capture(tester, key, '${prefix}_login_keyboard');
        tester.view.resetViewInsets();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        backend.signInPending = Completer<void>();
        await tester.ensureVisible(find.text(authText('auth_google_continue')));
        await tester.tap(find.text(authText('auth_google_continue')));
        await tester.pump(const Duration(milliseconds: 100));
        await capture(tester, key, '${prefix}_google_loading');
        backend.failure = FirebaseAuthException(code: 'network-request-failed');
        backend.signInPending!.complete();
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.text(authText('auth_signin_error_title')),
        );
        await tester.pumpAndSettle();
        await capture(tester, key, '${prefix}_error');
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
