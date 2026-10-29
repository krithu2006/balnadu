import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/services/settings_service.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import 'package:jain_stories_app/widgets/auth/account_setup.dart';
import 'package:jain_stories_app/widgets/auth/auth_gateway.dart';
import 'package:jain_stories_app/widgets/settings_liquid_glass_controls.dart';
import '../color_theme_test.dart' show initialize, contrast;
import 'fake_auth_backend.dart';
import 'fake_notifications.dart';
import 'package:jain_stories_app/services/theme_service.dart';
import 'font_fixture.dart';

void main() {
  late AuthService auth;
  late FakeAuthBackend backend;
  late FakeSetupNotifications notifications;
  setUpAll(installAccountFontFixture);
  setUp(() async {
    await initialize();
    await Get.find<LanguageService>().init();
    Get.locale = const Locale('en');
    backend = FakeAuthBackend();
    auth = Get.put(await AuthService(backend: backend).init());
    backend.resolve();
    notifications = FakeSetupNotifications();
    Get.put<LocalNotificationService>(notifications);
  });
  tearDown(() async {
    Get.reset();
    await backend.changes.close();
  });

  Widget app({bool setup = false, bool dark = false}) => GetMaterialApp(
    theme: AppTheme.forLocale(
      Get.locale,
      AppColorTheme.signature.palette(dark),
    ),
    home: setup
        ? const Scaffold(body: AuthGatewayScope(child: AccountSetupDialog()))
        : AuthScreen(auth: auth),
  );
  Future<void> tap(WidgetTester t, String key) async {
    final f = find.text(authText(key));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> toggle(WidgetTester t) async {
    final f = find.byKey(const ValueKey('setup_reminders_toggle'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  for (final size in [
    const Size(360, 740),
    const Size(390, 844),
    const Size(412, 915),
    const Size(430, 932),
  ]) {
    for (final dark in [false, true]) {
      testWidgets('login fits $size dark=$dark with system safe areas', (
        t,
      ) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        t.view.padding = const FakeViewPadding(top: 32, bottom: 24);
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPadding);
        AppColors.palette = AppColorTheme.signature.palette(dark);
        Get.find<AppThemeService>().isDark.value = dark;
        await t.pumpWidget(app(dark: dark));
        await tap(t, 'auth_have_account');
        expect(
          Theme.of(t.element(find.byType(TextFormField).first)).brightness,
          dark ? Brightness.dark : Brightness.light,
        );
        final scroll = t.widget<SingleChildScrollView>(
          find.byKey(const ValueKey('auth_scroll_login')),
        );
        expect(scroll.controller!.position.maxScrollExtent, 0);
        for (final label in [
          'auth_login',
          'auth_google_continue',
          'auth_forgot',
          'auth_create',
          'auth_guest_continue',
        ]) {
          expect(find.text(authText(label)).hitTestable(), findsOneWidget);
        }
        expect(t.takeException(), isNull);
      });
    }
  }
  testWidgets(
    'email failure is a centered dialog and dismissal preserves input and header',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(app());
      await tap(t, 'auth_have_account');
      final header = t.getRect(find.byKey(const ValueKey('auth_fixed_header')));
      await t.enterText(find.byType(TextFormField).at(0), 'parent@example.com');
      await t.enterText(find.byType(TextFormField).at(1), 'ExamplePass123');
      backend.failure = FirebaseAuthException(code: 'invalid-credential');
      await tap(t, 'auth_login');
      expect(find.byKey(const ValueKey('auth_error_dialog')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text(authText('auth_signin_error_message')),
        ),
        findsOneWidget,
      );
      expect((t.getCenter(find.byType(Dialog)).dx - 195).abs(), lessThan(1));
      expect(backend.emailLoginCalls, 1);
      await tap(t, 'auth_try_again');
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('parent@example.com'), findsOneWidget);
      expect(auth.error.value, isNull);
      expect(
        t.getRect(find.byKey(const ValueKey('auth_fixed_header'))),
        header,
      );
      await tap(t, 'auth_forgot');
      expect(find.text(authText('auth_reset_title')), findsOneWidget);
      await tap(t, 'auth_cancel');
      await tap(t, 'auth_create');
      expect(
        t.getRect(find.byKey(const ValueKey('auth_fixed_header'))),
        header,
      );
      await t.tap(find.byKey(const ValueKey('auth_back')));
      await t.pumpAndSettle();
      expect(
        t.getRect(find.byKey(const ValueKey('auth_fixed_header'))),
        header,
      );
    },
  );
  testWidgets(
    'toggle persists ON, cancels OFF, and does not repeat granted permission',
    (t) async {
      await t.pumpWidget(app(setup: true));
      await t.pumpAndSettle();
      final settings = Get.find<SettingsService>();
      expect(notifications.prompts, 0);
      expect(settings.dailyReminderEnabled.value, isFalse);
      await toggle(t);
      expect(settings.dailyReminderEnabled.value, isTrue);
      expect(notifications.schedules, 1);
      expect(notifications.prompts, 1);
      await toggle(t);
      expect(settings.dailyReminderEnabled.value, isFalse);
      expect(notifications.cancels, 1);
      await toggle(t);
      expect(notifications.prompts, 1);
      expect(notifications.schedules, 2);
      expect(
        t
            .widget<SettingsLiquidGlassSwitch>(
              find.byKey(const ValueKey('setup_reminders_toggle')),
            )
            .value,
        isTrue,
      );
      expect(
        settings.dailyReminderHour.value,
        SettingsService.defaultDailyReminderHour,
      );
    },
  );
  testWidgets(
    'denial stays OFF and repeated attempts do not repeat the prompt',
    (t) async {
      notifications.result = NotificationPermissionResult.denied;
      await t.pumpWidget(app(setup: true));
      await t.pumpAndSettle();
      await toggle(t);
      await toggle(t);
      expect(notifications.prompts, 1);
      expect(notifications.schedules, 0);
      expect(Get.find<SettingsService>().dailyReminderEnabled.value, isFalse);
      expect(find.text(authText('setup_permission_denied')), findsOneWidget);
      notifications.granted = true; // User grants in OS Settings.
      await toggle(t);
      expect(Get.find<SettingsService>().dailyReminderEnabled.value, isTrue);
      expect(notifications.prompts, 1);
    },
  );
  for (final throws in [false, true]) {
    testWidgets('schedule failure throws=$throws keeps toggle OFF and usable', (
      t,
    ) async {
      notifications.scheduled = false;
      notifications.throwSchedule = throws;
      await t.pumpWidget(app(setup: true));
      await t.pumpAndSettle();
      await toggle(t);
      expect(Get.find<SettingsService>().dailyReminderEnabled.value, isFalse);
      expect(find.text(authText('setup_permission_error')), findsOneWidget);
      notifications.scheduled = true;
      notifications.throwSchedule = false;
      await toggle(t);
      expect(Get.find<SettingsService>().dailyReminderEnabled.value, isTrue);
    });
  }
  for (final change in ['profile', 'account', 'dismiss']) {
    testWidgets('pending permission ignores changed $change target', (t) async {
      notifications.pending = Completer<NotificationPermissionResult>();
      await t.pumpWidget(app(setup: true));
      await t.pumpAndSettle();
      final f = find.byKey(const ValueKey('setup_reminders_toggle'));
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pump();
      expect(notifications.prompts, 1);
      if (change == 'profile') {
        Get.find<ProfileService>().activeProfileId.value = 'other-test-profile';
      }
      if (change == 'account') {
        auth.account.value = const ParentAccount(uid: 'other-test-account');
      }
      if (change == 'dismiss') await t.pumpWidget(const SizedBox());
      notifications.pending!.complete(NotificationPermissionResult.granted);
      await t.pumpAndSettle();
      expect(notifications.schedules, 0);
      expect(Get.find<SettingsService>().dailyReminderEnabled.value, isFalse);
    });
  }
  for (final dark in [false, true]) {
    testWidgets(
      'setup simple wording, translucent material and readable family popup dark=$dark',
      (t) async {
        AppColors.palette = AppColorTheme.ruby.palette(dark);
        await t.pumpWidget(
          GetMaterialApp(
            theme: AppTheme.forLocale(Get.locale, AppColors.palette),
            home: const Scaffold(
              body: AuthGatewayScope(child: AccountSetupDialog()),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Let’s get Balnadu ready'), findsOneWidget);
        expect(find.text('Reading reminders'), findsOneWidget);
        expect(find.text('Make yourself at home'), findsNothing);
        final f = find.byKey(const ValueKey('setup_family_info'));
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
        final body = find.text(authText('setup_family_description'));
        final text = t.widget<Text>(body);
        final colors = Theme.of(t.element(body)).colorScheme;
        // Worst light endpoint over a black scrim: the modal retains legibility.
        final ground = Color.alphaBlend(
          colors.surface.withValues(alpha: dark ? .72 : .84),
          Colors.black,
        );
        expect(contrast(text.style!.color!, ground), greaterThan(4.5));
        expect(find.byType(AuthModalSurface), findsNWidgets(2));
        await tap(t, 'setup_understood');
        expect(find.byType(AccountSetupDialog), findsOneWidget);
      },
    );
  }
}
