import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../screens/about_page.dart';
import '../../screens/parent_gate_screen.dart';
import '../../services/auth_copy.dart';
import '../../services/auth_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../services/language_service.dart';
import '../../services/local_notification_service.dart';
import '../../services/parent_service.dart';
import '../../services/settings_service.dart';
import '../../services/profile_service.dart';
import '../../services/local_mutation_lock.dart';
import '../settings_liquid_glass_controls.dart';
import '../../theme/app_theme.dart';
import 'auth_components.dart';
import 'auth_gateway.dart';
import 'password_dialog_components.dart';

/// Mounted only inside the workspace-ready AuthGate. It consumes an explicit
/// sign-in request once, after Settings' extra auth route has been dismissed.
class AccountSetupPresenter extends StatefulWidget {
  const AccountSetupPresenter({super.key});
  @override
  State<AccountSetupPresenter> createState() => _AccountSetupPresenterState();
}

class _AccountSetupPresenterState extends State<AccountSetupPresenter> {
  late final AuthService auth = Get.find<AuthService>();
  Worker? worker;
  @override
  void initState() {
    super.initState();
    worker = everAll([
      auth.setupPending,
      auth.busy,
      auth.account,
      if (Get.isRegistered<CloudSyncService>()) ...[
        Get.find<CloudSyncService>().status,
        Get.find<CloudSyncService>().conflict,
      ],
    ], (_) => update());
    update();
  }

  void update() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !auth.setupPending.value ||
          auth.busy.value ||
          auth.account.value == null ||
          !auth.canEnter) {
        return;
      }
      if (Get.isRegistered<CloudSyncService>()) {
        final sync = Get.find<CloudSyncService>();
        if (sync.status.value == CloudSyncStatus.syncing ||
            sync.conflict.value != null) {
          return;
        }
      }
      final context = Get.overlayContext;
      if (context == null) return;
      auth.setupPending.value = false;
      unawaited(
        showDialog<void>(
          context: context,
          barrierColor: Colors.black.withValues(alpha: .22),
          builder: (_) => const AuthGatewayScope(child: AccountSetupDialog()),
        ),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    worker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Optional preferences; never creates profiles or bypasses the parent gate.
class AccountSetupDialog extends StatefulWidget {
  const AccountSetupDialog({super.key, this.requestPermission});
  // Also allows the permission result contract to be tested without OS prompts.
  final Future<NotificationPermissionResult> Function()? requestPermission;
  @override
  State<AccountSetupDialog> createState() => _AccountSetupDialogState();
}

class _AccountSetupDialogState extends State<AccountSetupDialog> {
  bool requesting = false;
  NotificationPermissionResult? permission;
  bool permissionFailed = false;

  Future<void> setReminders(bool value) async {
    if (requesting) return;
    final settings = Get.find<SettingsService>();
    final profiles = Get.find<ProfileService>();
    final profile = profiles.activeProfileId.value;
    final account = Get.isRegistered<AuthService>()
        ? Get.find<AuthService>()
        : null;
    final uid = account?.account.value?.uid;
    bool ownsTarget() =>
        profiles.activeProfileId.value == profile &&
        account?.account.value?.uid == uid;
    setState(() {
      requesting = true;
      permissionFailed = false;
    });
    try {
      final notifications = Get.isRegistered<LocalNotificationService>()
          ? Get.find<LocalNotificationService>()
          : null;
      if (value) {
        // A saved grant never opens another system prompt. A denial is not
        // repeatedly requested by this sheet; device Settings can change it.
        final granted = await notifications?.permissionsGranted() ?? false;
        final result = granted
            ? NotificationPermissionResult.granted
            : permission == NotificationPermissionResult.denied
            ? permission!
            : await (widget.requestPermission ??
                  (() async =>
                      notifications?.requestPermission() ??
                      NotificationPermissionResult.unsupported))();
        if (!mounted || !ownsTarget()) return;
        setState(() => permission = result);
        if (result != NotificationPermissionResult.granted) return;
      }
      await LocalMutationLock.run(() async {
        if (!mounted || !ownsTarget()) return;
        if (value) {
          // The existing scheduler uses inexact delivery when exact-alarm
          // access is absent. Setup never asks for an extra alarm permission.
          final scheduled =
              await notifications?.scheduleDailyReminder() ?? false;
          if (!ownsTarget()) return;
          settings.setDailyReminderEnabled(scheduled);
          if (!scheduled && mounted) setState(() => permissionFailed = true);
        } else {
          await notifications?.cancelDailyReminder();
          if (ownsTarget()) settings.setDailyReminderEnabled(false);
          if (mounted) setState(() => permission = null);
        }
      });
    } catch (_) {
      if (mounted) setState(() => permissionFailed = true);
    } finally {
      if (mounted) setState(() => requesting = false);
    }
  }

  void open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final language = Get.find<LanguageService>();
    final selected = language.currentLocale.value.languageCode;
    final locked =
        Get.isRegistered<ParentService>() &&
        Get.find<ParentService>().languageLocked.value;
    final text = Theme.of(context).textTheme;
    final settings = Get.find<SettingsService>();
    final reminders = settings.dailyReminderEnabled.value;
    return PasswordDialogFrame(
      compact: true,
      title: authText('setup_title'),
      description: authText('setup_description'),
      icon: Icons.auto_stories_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(authText('setup_language'), style: text.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final locale in LanguageService.supported)
                ChoiceChip(
                  key: ValueKey('setup_language_${locale.languageCode}'),
                  label: Text(
                    LanguageService.labels[locale.languageCode]!,
                    style: AppFonts.body(locale, base: text.labelLarge),
                  ),
                  selected: selected == locale.languageCode,
                  onSelected: locked
                      ? null
                      : (_) => language.setLanguage(locale),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                ),
            ],
          ),
          if (locked)
            Text(authText('setup_language_locked'), style: text.bodySmall),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  authText('setup_notifications'),
                  style: text.titleSmall,
                ),
              ),
              if (requesting)
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                SettingsLiquidGlassSwitch(
                  key: const ValueKey('setup_reminders_toggle'),
                  keyPrefix: 'setup_reminders',
                  semanticLabel: authText('setup_notifications'),
                  value: reminders,
                  onChanged: setReminders,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            authText('setup_notifications_description'),
            style: text.bodyMedium,
          ),
          const SizedBox(height: 6),
          Text(
            authText('setup_reminder_time', {
              'time': MaterialLocalizations.of(context).formatTimeOfDay(
                TimeOfDay(
                  hour: settings.dailyReminderHour.value,
                  minute: settings.dailyReminderMinute.value,
                ),
              ),
            }),
            style: text.bodySmall,
          ),
          if (permission != null || permissionFailed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  authText(
                    permissionFailed
                        ? 'setup_permission_error'
                        : switch (permission!) {
                            NotificationPermissionResult.granted =>
                              'setup_permission_granted',
                            NotificationPermissionResult.denied =>
                              'setup_permission_denied',
                            NotificationPermissionResult.unsupported =>
                              'setup_permission_unsupported',
                          },
                  ),
                  style: text.bodySmall,
                ),
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(authText('setup_family'), style: text.titleSmall),
              ),
              IconButton(
                key: const ValueKey('setup_family_info'),
                tooltip: authText('setup_family_info'),
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierColor: Colors.black.withValues(alpha: .22),
                  builder: (_) => AuthGatewayScope(
                    child: PasswordDialogFrame(
                      title: authText('setup_family'),
                      description: authText('setup_family_description'),
                      icon: Icons.family_restroom_rounded,
                      child: AuthPrimaryButton(
                        onPressed: () => Navigator.of(context).pop(),
                        label: authText('setup_understood'),
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.info_outline_rounded),
              ),
            ],
          ),
          AuthPrimaryButton(
            label: authText('setup_open_family'),
            filled: false,
            onPressed: () => open(const ParentGateScreen()),
          ),
          const SizedBox(height: 18),
          AuthPrimaryButton(
            label: authText('setup_done'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              key: const ValueKey('setup_about'),
              onPressed: () => open(const AboutPage()),
              icon: const Icon(Icons.info_outline_rounded, size: 18),
              label: Text(authText('setup_about')),
            ),
          ),
          Text(
            authText('setup_later'),
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ],
      ),
    );
  });
}
