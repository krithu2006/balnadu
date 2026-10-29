import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'package:jain_stories_app/widgets/auth/account_setup.dart';
import 'package:jain_stories_app/widgets/auth/auth_gateway.dart';
import 'package:jain_stories_app/widgets/glass.dart';
import '../test/auth/fake_auth_backend.dart';
import '../test/color_theme_test.dart' show initialize;

import 'comic_floating_review_test.dart' show loadFonts;
import 'premium_auth_review_test.dart' as rendering;
import 'premium_auth_review_test.dart' show phase;
import 'package:jain_stories_app/services/theme_service.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';

Future<void> capture(WidgetTester t, GlobalKey key, String name) async {
  // Asset decoding runs outside the fake test clock. Wait for actual images.
  for (var frame = 0; frame < 8; frame++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pump(const Duration(milliseconds: 40));
  }
  await rendering.capture(t, key, name);
}

void main() {
  setUp(loadFonts);
  tearDown(Get.reset);
  for (final spec in [
    (390.0, 'en', true),
    (390.0, 'en', false),
    (320.0, 'hi', true),
    (320.0, 'kn', false),
    (412.0, 'en', true),
  ]) {
    testWidgets('account and setup capture $spec', (t) async {
      await initialize();
      await Get.find<LanguageService>().init();
      // Set the starting locale before mounting; real language selection is
      // covered by account_flow_setup_test, independently of captures.
      Get.locale = Locale(spec.$2);
      Get.find<LanguageService>().currentLocale.value = Locale(spec.$2);
      final backend = FakeAuthBackend();
      final auth = Get.put(await AuthService(backend: backend).init());
      backend.resolve();
      await auth.continueAsGuest();
      addTearDown(() async {
        auth.onClose();
        await backend.changes.close();
      });
      t.view.physicalSize = Size(spec.$1, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final key = GlobalKey();
      final p = '${spec.$1.toInt()}_${spec.$2}_${spec.$3 ? 'dark' : 'light'}';
      final palette = AppColorTheme.signature.palette(spec.$3);
      AppColors.palette = palette;
      Get.find<AppThemeService>().isDark.value = spec.$3;
      Widget shell(bool before) => RepaintBoundary(
        key: key,
        child: GetMaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Get.locale,
          theme: AppTheme.forLocale(Get.locale, palette),
          home: Scaffold(
            backgroundColor: palette.background,
            body: GlassPageAtmosphere(
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Settings',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 36),
                      AccountSection(auth: auth),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      // An initial plain host supplies context for the account-area heading.
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: const MaterialApp(home: SizedBox()),
        ),
      );
      await t.pumpWidget(shell(false));
      await t.pumpAndSettle();
      await capture(t, key, '${p}_account');
      await t.tap(find.text(authText('auth_more_options')));
      await t.pumpAndSettle();
      await capture(t, key, '${p}_welcome');
      await t.ensureVisible(find.text(authText('auth_have_account')));
      await t.tap(find.text(authText('auth_have_account')));
      await t.pumpAndSettle();
      expect(
        Theme.of(t.element(find.byType(TextFormField).first)).brightness,
        spec.$3 ? Brightness.dark : Brightness.light,
      );
      await capture(t, key, '${p}_login');
      if (phase == 'after') {
        await t.tap(find.text(authText('auth_forgot')));
        await t.pumpAndSettle();
        await capture(t, key, '${p}_reset');
        await t.tap(find.text(authText('auth_cancel')));
        await t.pumpAndSettle();
        t.view.viewInsets = const FakeViewPadding(bottom: 300);
        await t.tap(find.byType(TextFormField).first);
        await t.pumpAndSettle();
        await capture(t, key, '${p}_keyboard_inset');
        FocusManager.instance.primaryFocus?.unfocus();
        t.view.resetViewInsets();
        await t.pumpAndSettle();
        backend.signInPending = Completer<void>();
        final signIn = auth.signInWithGoogle();
        await t.pump(const Duration(milliseconds: 100));
        await capture(t, key, '${p}_google_loading');
        backend.signInPending!.complete();
        await signIn;
        await t.pumpAndSettle();
        // This owned route is removed on success. Reopen for remaining captures.
        await auth.signOut();
        await auth.continueAsGuest();
        await t.pumpAndSettle();
        await t.tap(find.text(authText('auth_more_options')));
        await t.pumpAndSettle();
        await t.ensureVisible(find.text(authText('auth_have_account')));
        await t.tap(find.text(authText('auth_have_account')));
        await t.pumpAndSettle();
      }
      auth.error.value =
          'The email or password is incorrect. Please check and try again.';
      await t.pumpAndSettle();
      await capture(t, key, '${p}_login_error');
      if (find.byType(Dialog).evaluate().isNotEmpty) {
        Navigator.of(Get.overlayContext!).pop();
        await t.pumpAndSettle();
      }
      auth.error.value = null;
      await t.ensureVisible(find.text(authText('auth_create')));
      await t.tap(find.text(authText('auth_create')));
      await t.pumpAndSettle();
      await capture(t, key, '${p}_create');
      await t.ensureVisible(find.text(authText('auth_guest_continue')));
      await t.tap(find.text(authText('auth_guest_continue')));
      await t.pumpAndSettle();
      expect(find.byType(AuthScreen), findsNothing);
      await capture(t, key, '${p}_guest_return');
      final context = Get.overlayContext!;
      if (!context.mounted) return;
      unawaited(
        showDialog<void>(
          context: context,
          barrierColor: Colors.black.withValues(alpha: .22),
          builder: (_) => AuthGatewayScope(
            child: AccountSetupDialog(
              requestPermission: () async =>
                  NotificationPermissionResult.denied,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await capture(t, key, '${p}_setup');
      await t.ensureVisible(find.text(authText('setup_done')));
      await capture(t, key, '${p}_setup_actions');
      if (spec.$2 == 'en') {
        await t.ensureVisible(find.byKey(const ValueKey('setup_family_info')));
        await t.tap(find.byKey(const ValueKey('setup_family_info')));
        await t.pumpAndSettle();
        await capture(t, key, '${p}_setup_family_info');
        Navigator.of(Get.overlayContext!).pop();
        await t.pumpAndSettle();
      }
      expect(t.takeException(), isNull);
    });
  }
}
