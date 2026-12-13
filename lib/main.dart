import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/account_deletion_client.dart';
import 'services/account_deletion_journal.dart';
import 'services/backup_service.dart';
import 'screens/notification_centre_screen.dart';
import 'auth/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/balnadu_haptic_service.dart';
import 'services/auth_session_cloud_repository.dart';
import 'services/cloud_sync_service.dart';
import 'services/cloud_local_store.dart';
import 'services/cloud_progress_repository.dart';
import 'widgets/auth/cloud_sync_conflict.dart';
import 'widgets/auth/account_setup.dart';
import 'screens/search_tab.dart';
import 'services/glossary_service.dart';
import 'services/language_service.dart';
import 'services/local_notification_service.dart';
import 'services/native_notification_policy.dart';
import 'services/in_app_notifications.dart';
import 'services/parent_service.dart';
import 'services/profile_service.dart';
import 'services/progress_service.dart';
import 'services/settings_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'widgets/quiet_hours_blocker.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppFonts.registerFontLicenses();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // This runs before every child-owned service so it can safely migrate the
  // old one-child preferences into local Profile 1 on first launch.
  await Get.putAsync(() => ProfileService().init());
  await Get.putAsync(() => LanguageService().init());
  await Get.putAsync(() => AppThemeService().init());
  await Get.putAsync(() => SettingsService().init());
  Get.put(
    BalnaduHapticService(
      enabled: Get.find<SettingsService>().appTouchFeedbackEnabled,
      mapping: HapticEventMapping.confirmedActions,
    ),
    permanent: true,
  );
  await Get.putAsync(() => ProgressService().init());
  final notifications = await Get.putAsync(
    () => LocalNotificationService().init(),
  );
  final parent = await Get.putAsync(() => ParentService().init());
  parent.monitorQuietHours();
  Get.put(GlossaryService());
  // Long-lived UI state that should survive tab switches and locale
  // toggles (both of which can reconstruct HomeScreen's tab widgets).
  Get.put(SearchTabController());
  final auth = Get.put(AuthService(backend: FirebaseAuthBackend()));
  Get.find<ParentService>().bindAccountSession(auth);
  final accountPrefs = await SharedPreferences.getInstance();
  final accountStore = PreferencesAccountStore(accountPrefs);
  final deletionJournal = AccountDeletionJournal(accountPrefs);
  final deletionUrl = AccountDeletionClient.configuredEndpoint;
  Get.put(
    CloudSyncService(
      auth: auth,
      repository: AuthSessionCloudRepository(
        auth: auth,
        repository: FirestoreCloudProgressRepository(),
      ),
      local: accountStore,
      deletionJournal: deletionJournal,
      deletionClient: deletionUrl == null
          ? null
          : AccountDeletionClient(deletionUrl),
      beforeSpaceSwitch: () => WidgetsBinding.instance.endOfFrame,
    ).init(),
  );
  Get.put(
    InAppNotifications(
      await SharedPreferences.getInstance(),
      Get.find<ProfileService>(),
    ),
    permanent: true,
  );
  notifications.bindContext();
  unawaited(auth.init());
  runApp(const MyApp());
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(notifications.syncOnLaunch());
    unawaited(cleanAbandonedBackupShares().catchError((Object _) {}));
    unawaited(accountStore.cleanOrphanedPhotos().catchError((Object _) {}));
    unawaited(
      deletionJournal.pruneExpiredCredentials().catchError((Object _) {}),
    );
    unawaited(Get.find<CloudSyncService>().recoverInactiveDeletionRequests());
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final languageService = Get.find<LanguageService>();
    final themeService = Get.find<AppThemeService>();

    // Rebuilt on locale change so the theme can swap in Kannada-capable fonts
    // (Baloo 2 / Nunito have no Kannada glyphs), and on theme change so the
    // whole tree repaints against the new palette.
    //
    // The brightness is resolved by AppThemeService rather than handed to
    // MaterialApp as `themeMode: system`: the same resolved palette then
    // drives both this ThemeData and the AppColors statics the screens read,
    // so the two can never disagree about which theme is on.
    return Obx(() {
      final locale = languageService.currentLocale.value;
      final palette = themeService.activePalette;

      return GetMaterialApp(
        title: 'Balnadu',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.forLocale(locale, palette),
        translations: AppTranslations(),
        locale: locale,
        fallbackLocale: LanguageService.english,
        home: Builder(
          builder: (_) {
            if (kIsWeb &&
                Uri.base.queryParameters['account-deletion'] == '1' &&
                AccountDeletionClient.configuredEndpoint != null) {
              return const SettingsScreen();
            }
            final home = HomeScreen();
            return Get.isRegistered<LocalNotificationService>()
                ? _NativeNoticeEntry(home: home)
                : home;
          },
        ),
        builder: (context, child) => AuthGate(
          auth: Get.find<AuthService>(),
          child: QuietHoursAccessGate(
            child: Stack(
              children: [
                ?child,
                if (Get.isRegistered<CloudSyncService>())
                  const CloudSyncConflictPresenter(),
                const AccountSetupPresenter(),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _NativeNoticeEntry extends StatelessWidget {
  const _NativeNoticeEntry({required this.home});

  final HomeScreen home;

  @override
  Widget build(BuildContext context) {
    final service = Get.find<LocalNotificationService>();
    final isCurrent = ModalRoute.isCurrentOf(context) == true;
    return Obx(() {
      if (service.pendingTap.value != null && isCurrent) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted || ModalRoute.isCurrentOf(context) != true) {
            return;
          }
          unawaited(
            service.deliverTap((kind) async {
              if (!context.mounted || ModalRoute.isCurrentOf(context) != true) {
                return;
              }
              if (kind == NativeNoticeKind.reading) {
                home.controller.changeTab(0);
              } else {
                await openNotificationCentre(context);
              }
            }),
          );
        });
      }
      return home;
    });
  }
}
