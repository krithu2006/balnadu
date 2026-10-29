import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jain_stories_app/services/cloud_sync_service.dart';
import 'package:jain_stories_app/services/cloud_local_store.dart';
import '../cloud/cloud_sync_test.dart' show FakeCloudProgressRepository;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:jain_stories_app/screens/auth/auth_screen.dart';
import 'package:jain_stories_app/screens/about_page.dart';
import 'package:jain_stories_app/screens/family_dashboard_screen.dart';
import 'package:jain_stories_app/auth/auth_gate.dart';
import 'package:jain_stories_app/services/auth_service.dart';
import 'package:jain_stories_app/services/auth_copy.dart';
import 'package:jain_stories_app/services/language_service.dart';
import 'package:jain_stories_app/services/local_notification_service.dart';
import 'package:jain_stories_app/services/parent_service.dart';
import 'package:jain_stories_app/services/profile_service.dart';
import 'package:jain_stories_app/widgets/auth/account_section.dart';
import 'package:jain_stories_app/widgets/auth/account_setup.dart';
import 'package:jain_stories_app/widgets/auth/auth_gateway.dart';
import 'package:jain_stories_app/theme/app_theme.dart';
import '../color_theme_test.dart' show initialize;
import 'fake_auth_backend.dart';
import 'font_fixture.dart';
import 'fake_notifications.dart';
import 'package:jain_stories_app/services/settings_service.dart';

void main() {
  late AuthService auth;
  late FakeAuthBackend backend;
  setUpAll(installAccountFontFixture);
  setUp(() async {
    await initialize();
    await Get.find<LanguageService>().init();
    Get.locale = const Locale('en');
    backend = FakeAuthBackend();
    auth = Get.put(await AuthService(backend: backend).init());
    backend.resolve();
    await auth.continueAsGuest();
  });
  tearDown(() async {
    Get.reset();
    await backend.changes.close();
  });
  Widget app() => GetMaterialApp(
    theme: AppTheme.forLocale(
      Get.locale,
      AppColorTheme.signature.palette(true),
    ),
    home: Scaffold(
      body: SingleChildScrollView(child: AccountSection(auth: auth)),
    ),
    builder: (_, child) => AuthGate(
      auth: auth,
      child: Stack(children: [child!, const AccountSetupPresenter()]),
    ),
  );
  Future<void> tap(WidgetTester t, String key) async {
    final f = find.text(authText(key));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
  }

  for (final page in ['welcome', 'login', 'create']) {
    testWidgets(
      'Settings auth $page guest returns in one action and retains profiles',
      (t) async {
        final profiles = Get.find<ProfileService>();
        final before = profiles.profiles.map((p) => p.id).toList();
        await t.pumpWidget(app());
        await tap(t, 'auth_more_options');
        if (page != 'welcome') {
          await tap(t, page == 'login' ? 'auth_have_account' : 'auth_begin');
        }
        await tap(t, 'auth_guest_continue');
        expect(find.byType(AuthScreen), findsNothing);
        expect(find.byType(AccountSection), findsOneWidget);
        expect(auth.guest.value, isTrue);
        expect(profiles.profiles.map((p) => p.id), before);
        expect(backend.signOutCalls, 0);
        expect(find.byType(AccountSetupDialog), findsNothing);
      },
    );
  }
  testWidgets(
    'Google success dismisses Settings auth route before optional setup',
    (t) async {
      await t.pumpWidget(app());
      await tap(t, 'auth_more_options');
      await tap(t, 'auth_have_account');
      await tap(t, 'auth_google_continue');
      expect(find.byType(AuthScreen), findsNothing);
      expect(find.byType(AccountSetupDialog), findsOneWidget);
      expect(auth.account.value, isNotNull);
      expect(backend.signInCalls, 1);
      await tap(t, 'setup_done');
      expect(find.byType(AccountSetupDialog), findsNothing);
      await t.pumpWidget(app());
      await t.pumpAndSettle();
      expect(find.byType(AccountSetupDialog), findsNothing);
    },
  );
  for (final failure in [
    GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
    FirebaseAuthException(code: 'network-request-failed'),
    FirebaseAuthException(code: 'invalid-credential'),
  ]) {
    testWidgets('Google $failure restores controls without setup', (t) async {
      backend.failure = failure;
      backend.signInPending = Completer<void>();
      await t.pumpWidget(app());
      await tap(t, 'auth_more_options');
      await tap(t, 'auth_have_account');
      await t.tap(find.text(authText('auth_google_continue')));
      await t.pump();
      expect(auth.busy.value, isTrue);
      await auth.signInWithGoogle();
      expect(backend.signInCalls, 1);
      backend.signInPending!.complete();
      await t.pumpAndSettle();
      expect(auth.busy.value, isFalse);
      expect(find.byType(AccountSetupDialog), findsNothing);
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(
        auth.error.value,
        failure is GoogleSignInException ? isNull : isNotNull,
      );
      if (auth.error.value != null) await tap(t, 'auth_try_again');
      await tap(t, 'auth_guest_continue');
      expect(find.byType(AuthScreen), findsNothing);
    });
  }
  test(
    'restored account and reset do not request setup; explicit login does',
    () async {
      backend.changes.add(const ParentAccount(uid: 'restored'));
      expect(auth.setupPending.value, isFalse);
      expect(await auth.sendPasswordResetEmail('parent@example.com'), isTrue);
      expect(auth.setupPending.value, isFalse);
      expect(
        await auth.signInWithEmailPassword(
          email: 'parent@example.com',
          password: 'Passw0rd!',
        ),
        isTrue,
      );
      expect(auth.setupPending.value, isTrue);
      await auth.signOut();
      expect(auth.setupPending.value, isFalse);
    },
  );
  for (final result in NotificationPermissionResult.values) {
    testWidgets(
      'setup permission $result is explicit and prevents duplicate requests',
      (t) async {
        Get.put<LocalNotificationService>(FakeSetupNotifications());
        var calls = 0;
        final pending = Completer<NotificationPermissionResult>();
        await t.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => AuthGatewayScope(
                      child: AccountSetupDialog(
                        requestPermission: () {
                          calls++;
                          return pending.future;
                        },
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        expect(calls, 0);
        await t.ensureVisible(
          find.byKey(const ValueKey('setup_reminders_toggle')),
        );
        await t.tap(find.byKey(const ValueKey('setup_reminders_toggle')));
        await t.pump();
        expect(calls, 1);
        expect(
          find.byKey(const ValueKey('setup_reminders_toggle')),
          findsNothing,
        );
        pending.complete(result);
        await t.pumpAndSettle();
        expect(
          Get.find<SettingsService>().dailyReminderEnabled.value,
          result == NotificationPermissionResult.granted,
        );
        expect(
          find.text(
            authText(switch (result) {
              NotificationPermissionResult.granted =>
                'setup_permission_granted',
              NotificationPermissionResult.denied => 'setup_permission_denied',
              NotificationPermissionResult.unsupported =>
                'setup_permission_unsupported',
            }),
          ),
          findsOneWidget,
        );
      },
    );
  }
  testWidgets('setup language, parent lock, info and About return to popup', (
    t,
  ) async {
    await t.pumpWidget(app());
    await auth.signInWithGoogle();
    await t.pumpAndSettle();
    final setup = find.byType(AccountSetupDialog);
    expect(setup, findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('setup_language_hi')));
    await t.runAsync(() async {
      await t.tap(find.byKey(const ValueKey('setup_language_hi')));
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await t.pumpAndSettle();
    expect(Get.find<LanguageService>().currentLocale.value.languageCode, 'hi');
    Get.find<ParentService>().languageLocked.value = true;
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('setup_language_kn')));
    await t.pumpAndSettle();
    expect(Get.find<LanguageService>().currentLocale.value.languageCode, 'hi');
    await t.ensureVisible(find.byKey(const ValueKey('setup_family_info')));
    await t.tap(find.byKey(const ValueKey('setup_family_info')));
    await t.pumpAndSettle();
    expect(find.text(authText('setup_family_description')), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(setup, findsOneWidget);
    await t.ensureVisible(find.byKey(const ValueKey('setup_about')));
    await t.tap(find.byKey(const ValueKey('setup_about')));
    await t.pumpAndSettle();
    expect(find.byType(AboutPage), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(setup, findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(setup, findsNothing);
    expect(auth.account.value, isNotNull);
  });
  testWidgets(
    'setup Family Dashboard preserves parent gate and Back returns to setup',
    (t) async {
      await t.pumpWidget(app());
      await auth.signInWithGoogle();
      await t.pumpAndSettle();
      await tap(t, 'setup_open_family');
      expect(find.byType(FamilyDashboardScreen), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(AccountSetupDialog), findsOneWidget);
      expect(auth.account.value, isNotNull);
    },
  );
  for (final locale in ['en', 'hi', 'kn']) {
    for (final dark in [false, true]) {
      testWidgets(
        'setup 320dp large text $locale dark=$dark scrolls without clipping',
        (t) async {
          Get.locale = Locale(locale);
          t.view.physicalSize = const Size(320, 568);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          await t.pumpWidget(
            GetMaterialApp(
              theme: AppTheme.forLocale(
                Get.locale,
                AppColorTheme.signature.palette(dark),
              ),
              builder: (_, child) => MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 568),
                  textScaler: TextScaler.linear(1.6),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: const Scaffold(
                body: AuthGatewayScope(child: AccountSetupDialog()),
              ),
            ),
          );
          await t.pumpAndSettle();
          await t.ensureVisible(find.text(authText('setup_done')));
          expect(
            find.text(authText('setup_done')).hitTestable(),
            findsOneWidget,
          );
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'setup waits for workspace, profile sync and conflict resolution',
    (t) async {
      final sync = Get.put(
        CloudSyncService(
          auth: auth,
          repository: FakeCloudProgressRepository(),
          local: PreferencesAccountStore(await SharedPreferences.getInstance()),
        ),
      );
      sync.status.value = CloudSyncStatus.syncing;
      await t.pumpWidget(app());
      await auth.signInWithGoogle();
      await t.pump();
      expect(find.byType(AccountSetupDialog), findsNothing);
      expect(auth.setupPending.value, isTrue);
      sync.contextReady.value = true;
      await t.pump();
      expect(find.byType(AccountSetupDialog), findsNothing);
      sync.conflict.value = const SyncConflict(
        uid: 'parent',
        account: null,
        foreignOwner: false,
      );
      sync.status.value = CloudSyncStatus.needsAttention;
      await t.pump();
      expect(find.byType(AccountSetupDialog), findsNothing);
      sync.conflict.value = null;
      sync.status.value = CloudSyncStatus.offline;
      await t.pumpAndSettle();
      expect(find.byType(AccountSetupDialog), findsOneWidget);
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      'fixed auth header survives narrow scroll and keyboard dark=$dark',
      (t) async {
        t.view.physicalSize = const Size(320, 568);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetViewInsets);
        AppColors.palette = AppColorTheme.signature.palette(dark);
        await t.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            home: AuthScreen(auth: auth),
          ),
        );
        await tap(t, 'auth_begin');
        final header = find.byKey(const ValueKey('auth_fixed_header'));
        final top = t.getTopLeft(header);
        final center = t.getCenter(find.text('Balnadu')).dx;
        expect(center, closeTo(160, 1));
        await t.ensureVisible(find.text(authText('auth_create')));
        expect(t.getTopLeft(header), top);
        t.view.viewInsets = const FakeViewPadding(bottom: 240);
        await t.pumpAndSettle();
        await t.ensureVisible(find.text(authText('auth_guest_continue')));
        expect(t.getTopLeft(header), top);
        expect(t.takeException(), isNull);
      },
    );
  }
}
