import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_info.dart';
import '../services/account_deletion_client.dart';
import '../services/account_deletion_journal.dart';
import '../services/auth_service.dart';
import '../services/balnadu_haptic_service.dart';
import '../services/cloud_sync_service.dart';
import '../widgets/auth/account_section.dart';
import '../services/local_notification_service.dart';
import '../services/native_notification_policy.dart';
import '../services/backup_service.dart';
import '../services/parent_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../services/share_image_cache_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../utils/verified_haptic_operation.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/theme_picker.dart';
import '../widgets/reading_style_selector.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/settings_liquid_glass_controls.dart';
import '../widgets/settings_scroll_under_header.dart';
import 'about_page.dart';
import 'parent_gate_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.deletionClient});

  final AccountDeletionClient? deletionClient;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ScrollController _mainScrollController = ScrollController();
  bool _deletionInProgress = false;

  AccountDeletionClient? get _deletionClient {
    final endpoint = AccountDeletionClient.configuredEndpoint;
    return widget.deletionClient ??
        (endpoint == null ? null : AccountDeletionClient(endpoint));
  }

  Future<void> _deleteAccount(
    BuildContext context,
    AccountDeletionClient client, {
    bool recover = false,
  }) async {
    if (_deletionInProgress) return;
    _deletionInProgress = true;
    final auth = Get.find<AuthService>();
    final account = auth.account.value;
    final uid = account?.uid;
    final backend = auth.backend;
    final parent = Get.find<ParentService>();
    final target = parent.captureTarget(includeSession: false);
    final temporaryAuthorization =
        parent.requiresDestructiveAuthorization &&
        !parent.dashboardSessionAuthenticated.value;
    try {
      if (uid == null || backend is! AccountDeletionAuthBackend) return;
      if (parent.requiresDestructiveAuthorization) {
        final verified = await Get.to<bool>(
          () => PinUnlockScreen(onUnlocked: () => Get.back(result: true)),
        );
        if (verified != true) return;
      }
      if (!mounted || !context.mounted || !target()) return;
      final authorization = parent.captureTarget();
      final password = TextEditingController();
      final bool? confirmed;
      try {
        confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => Dialog(
            backgroundColor: Colors.transparent,
            child: GlassSurface.chrome(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (recover ? 'deletion_resolve' : 'delete_account').tr,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      (recover
                              ? 'deletion_resolve_explanation'
                              : 'delete_account_explanation')
                          .tr,
                    ),
                    if (account!.canChangePassword) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: password,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: 'delete_account_password'.tr,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    OverflowBar(
                      children: [
                        TextButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          child: Text('cancel'.tr),
                        ),
                        TextButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          child: Text(
                            (recover
                                    ? 'deletion_resolve'
                                    : 'delete_account_confirm')
                                .tr,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        if (confirmed != true ||
            !authorization() ||
            auth.account.value?.uid != uid ||
            !context.mounted) {
          return;
        }
        final journal = AccountDeletionJournal(
          await SharedPreferences.getInstance(),
        );
        if (!context.mounted) return;
        var outcome = DeletionRequestState.unconfirmed;
        await _showDataProgress(
          context,
          (journal.blocksSync(uid)
                  ? 'deletion_recovering'
                  : 'delete_account_verifying')
              .tr,
          () async {
            final verified = await auth.confirmParentRecovery(
              password: account!.canChangePassword ? password.text : null,
            );
            if (!verified || !authorization()) return;
            final token = await (backend as AccountDeletionAuthBackend)
                .freshDeletionToken(uid);
            if (token == null || !authorization()) return;
            if (!authorization() || auth.account.value?.uid != uid) return;
            outcome = recover
                ? await journal.recover(uid, token, client)
                : await journal.submit(uid, token, client);
          },
        );
        if (context.mounted) {
          _showDataMessage(context, switch (outcome) {
            DeletionRequestState.pending => 'delete_account_pending'.tr,
            DeletionRequestState.completed => 'delete_account_completed'.tr,
            DeletionRequestState.unconfirmed => 'delete_account_unconfirmed'.tr,
            DeletionRequestState.noRequest => 'deletion_no_request'.tr,
          }, replace: true);
        }
        if (outcome == DeletionRequestState.noRequest &&
            Get.isRegistered<CloudSyncService>()) {
          await Get.find<CloudSyncService>().syncNow();
        }
        if ((outcome == DeletionRequestState.pending ||
                outcome == DeletionRequestState.completed) &&
            auth.account.value?.uid == uid) {
          await auth.signOut();
        }
      } finally {
        password.dispose();
      }
    } catch (_) {
      if (context.mounted) {
        _showDataMessage(
          context,
          'delete_account_unconfirmed'.tr,
          replace: true,
        );
      }
    } finally {
      if (temporaryAuthorization && target()) parent.endDashboardSession();
      _deletionInProgress = false;
    }
  }

  Future<void> _checkDeletionReceipt(
    BuildContext context,
    AccountDeletionClient client,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    final account = Get.find<AuthService>().account.value;
    final journal = AccountDeletionJournal(prefs);
    final uid = account?.uid ?? journal.accounts.lastOrNull;
    var outcome = DeletionRequestState.unconfirmed;
    if (uid != null) {
      await _showDataProgress(context, 'deletion_receipt_check'.tr, () async {
        outcome = await journal.check(uid, client);
        if (outcome != DeletionRequestState.unconfirmed &&
            Get.find<AuthService>().account.value?.uid == uid) {
          await Get.find<AuthService>().signOut();
        }
      });
    }
    if (!context.mounted) return;
    final state = switch (outcome) {
      DeletionRequestState.pending => 'delete_account_pending',
      DeletionRequestState.completed => 'delete_account_completed',
      DeletionRequestState.unconfirmed => 'delete_account_unconfirmed',
      DeletionRequestState.noRequest => 'deletion_no_request',
    };
    final local = uid == null || outcome == DeletionRequestState.unconfirmed
        ? ''
        : journal.localCleanupPending(uid)
        ? 'deletion_local_pending'.tr
        : 'deletion_local_complete'.tr;
    final resolve = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassSurface.chrome(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(local.isEmpty ? state.tr : '${state.tr}\n\n$local'),
              if (account != null &&
                  uid != null &&
                  journal.blocksSync(uid) &&
                  outcome == DeletionRequestState.unconfirmed)
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text('deletion_resolve'.tr),
                ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('close'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (resolve == true &&
        context.mounted &&
        Get.find<AuthService>().account.value?.uid == uid) {
      await _deleteAccount(context, client, recover: true);
    }
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    final progress = Get.find<ProgressService>();
    final theme = Get.find<AppThemeService>();
    final notifications = Get.isRegistered<LocalNotificationService>()
        ? Get.find<LocalNotificationService>()
        : null;

    return Obx(() {
      final themeMode = theme.mode.value;
      theme.isDark.value; // repaint this screen when the palette flips
      final colorTheme = theme.colorTheme.value;
      final textSize = settings.textSize.value;
      final lineSpacing = settings.lineSpacing.value;
      final dyslexiaFont = settings.dyslexiaFriendlyFont.value;
      final dailyReminderOn = settings.dailyReminderEnabled.value;
      final dailyReminderHour = settings.dailyReminderHour.value;
      final dailyReminderMinute = settings.dailyReminderMinute.value;
      final streakWarningOn = settings.streakRiskWarningEnabled.value;
      final badgeNotificationsOn = settings.badgeNotificationsEnabled.value;
      final newStoryNotificationsOn =
          settings.newStoryNotificationsEnabled.value;

      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            const Positioned.fill(child: GlassLotusOrnament()),
            SafeArea(
              child: ResponsiveContent(
                maxWidth: 760,
                child: FloatingPageOverlay(
                  header: const _SettingsHeader(),
                  collapseOnScroll: true,
                  protectScrollUnder: false,
                  child: SettingsScrollUnderProtection(
                    child: FloatingPageScrollView(
                      key: const ValueKey('settings_main_scroll'),
                      underlapOnScroll: true,
                      controller: _mainScrollController,
                      padding: EdgeInsets.fromLTRB(
                        20,
                        FloatingPageOverlay.bodyTopPadding,
                        20,
                        36,
                      ),
                      children: [
                        if (Get.isRegistered<AuthService>()) ...[
                          const SizedBox(height: 24),
                          AccountSection(auth: Get.find<AuthService>()),
                        ],
                        const SizedBox(height: 28),
                        _Section(
                          titleKey: 'settings_reading_section',
                          child: Column(
                            children: [
                              _ReadingStyleRow(settings: settings),
                              _CardDivider(),
                              _LanguageSettingRow(),
                              _CardDivider(),
                              _SegmentedSettingRow(
                                keyPrefix: 'settings_appearance',
                                icon: Icons.light_mode_outlined,
                                label: 'settings_appearance'.tr,
                                labels: [
                                  for (final option in AppThemeMode.values)
                                    _themeModeLabel(option),
                                ],
                                selectedIndex: AppThemeMode.values.indexOf(
                                  themeMode,
                                ),
                                onSelected: (index) {
                                  final value = AppThemeMode.values[index];
                                  if (theme.mode.value != value) {
                                    requestAcceptedSelectionHaptic();
                                  }
                                  theme.setMode(value);
                                },
                              ),
                              _CardDivider(),
                              SpringPressFeedback.builder(
                                builder: (context, states) => Material(
                                  color: Colors.transparent,
                                  child: ListTile(
                                    statesController: states,
                                    key: const ValueKey('settings_color_theme'),
                                    leading: Icon(
                                      Icons.palette_outlined,
                                      color: AppColors.goldText,
                                    ),
                                    title: Text('settings_color_theme'.tr),
                                    subtitle: Text(colorTheme.label),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () {
                                      requestAcceptedLightHaptic();
                                      showModalBottomSheet<void>(
                                        context: context,
                                        isScrollControlled: true,
                                        constraints: const BoxConstraints(
                                          maxWidth: 760,
                                        ),
                                        backgroundColor: Colors.transparent,
                                        builder: (_) => const ThemePicker(
                                          enablePressFeedback: true,
                                          enableHaptics: true,
                                          enableLiquidControls: true,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              _CardDivider(),
                              _SegmentedSettingRow(
                                keyPrefix: 'settings_text_size',
                                icon: Icons.text_fields_rounded,
                                label: 'settings_text_size'.tr,
                                labels: [
                                  for (final size in ReaderTextSize.values)
                                    _textSizeLabel(size),
                                ],
                                selectedIndex: ReaderTextSize.values.indexOf(
                                  textSize,
                                ),
                                onSelected: (index) {
                                  final value = ReaderTextSize.values[index];
                                  if (settings.textSize.value != value) {
                                    requestAcceptedSelectionHaptic();
                                  }
                                  settings.setTextSize(value);
                                },
                              ),
                              _CardDivider(),
                              _SegmentedSettingRow(
                                keyPrefix: 'settings_line_spacing',
                                icon: Icons.format_line_spacing_rounded,
                                label: 'settings_line_spacing'.tr,
                                labels: [
                                  for (final spacing in LineSpacing.values)
                                    _lineSpacingLabel(spacing),
                                ],
                                selectedIndex: LineSpacing.values.indexOf(
                                  lineSpacing,
                                ),
                                onSelected: (index) {
                                  final value = LineSpacing.values[index];
                                  if (settings.lineSpacing.value != value) {
                                    requestAcceptedSelectionHaptic();
                                  }
                                  settings.setLineSpacing(value);
                                },
                              ),
                              _CardDivider(),
                              _SwitchRow(
                                icon: Icons.font_download_outlined,
                                labelKey: 'settings_dyslexia_font',
                                value: dyslexiaFont,
                                onChanged: settings.setDyslexiaFriendlyFont,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _Section(
                          titleKey: null,
                          child: _AppTouchFeedbackRow(settings: settings),
                        ),
                        const SizedBox(height: 24),
                        _Section(
                          titleKey: 'settings_notifications',
                          padding: const EdgeInsets.all(10),
                          child: _NotificationSettingsControls(
                            settings: settings,
                            notifications: notifications,
                            dailyReminderOn: dailyReminderOn,
                            dailyReminderHour: dailyReminderHour,
                            dailyReminderMinute: dailyReminderMinute,
                            streakWarningOn: streakWarningOn,
                            badgeNotificationsOn: badgeNotificationsOn,
                            newStoryNotificationsOn: newStoryNotificationsOn,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _Section(
                          titleKey: 'settings_my_data',
                          child: Column(
                            children: [
                              _ActionButton(
                                key: const ValueKey('settings_export_data'),
                                icon: Icons.file_download_outlined,
                                label: 'settings_export_data'.tr,
                                hint: 'settings_export_data_hint'.tr,
                                onPressed: () => _exportData(context),
                              ),
                              _CardDivider(),
                              _ActionButton(
                                key: const ValueKey('settings_import_data'),
                                icon: Icons.file_upload_outlined,
                                label: 'settings_import_data'.tr,
                                hint: 'settings_import_data_hint'.tr,
                                onPressed: () => _importData(context),
                              ),
                              _CardDivider(),
                              _ActionButton(
                                key: const ValueKey('settings_clear_cache'),
                                icon: Icons.image_outlined,
                                label: 'settings_clear_cache'.tr,
                                hint: 'settings_clear_cache_hint'.tr,
                                onPressed: () => _clearCache(context),
                              ),
                              _CardDivider(),
                              _ActionButton(
                                key: const ValueKey('settings_reset_progress'),
                                icon: Icons.restart_alt_rounded,
                                label: 'settings_reset_progress'.tr,
                                hint: 'settings_reset_progress_hint'.tr,
                                color: AppColors.clay,
                                onPressed: () =>
                                    _confirmReset(context, progress),
                              ),
                              if (_deletionClient
                                  case final AccountDeletionClient client)
                                if (Get.isRegistered<AuthService>()) ...[
                                  _CardDivider(),
                                  _ActionButton(
                                    key: const ValueKey(
                                      'settings_deletion_receipt',
                                    ),
                                    icon: Icons.receipt_long_outlined,
                                    label: 'deletion_receipt_check'.tr,
                                    hint: 'deletion_receipt_hint'.tr,
                                    onPressed: () =>
                                        _checkDeletionReceipt(context, client),
                                  ),
                                ],
                              if (_deletionClient
                                  case final AccountDeletionClient client)
                                if (Get.isRegistered<AuthService>() &&
                                    Get.find<AuthService>().account.value !=
                                        null) ...[
                                  _CardDivider(),
                                  _ActionButton(
                                    key: const ValueKey(
                                      'settings_delete_account',
                                    ),
                                    icon: Icons.person_remove_outlined,
                                    label: 'delete_account'.tr,
                                    hint: 'delete_account_hint'.tr,
                                    color: AppColors.clay,
                                    onPressed: () =>
                                        _deleteAccount(context, client),
                                  ),
                                ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        _Section(
                          titleKey: 'settings_about_section',
                          child: Column(
                            children: [
                              _ActionButton(
                                key: const ValueKey('settings_about'),
                                icon: Icons.info_outline_rounded,
                                label: 'about_title'.tr,
                                hint: 'about_settings_hint'.tr,
                                onPressed: () {
                                  requestAcceptedLightHaptic();
                                  Get.to(() => const AboutPage());
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Balnadu  •  ${'settings_version'.tr} $appVersion',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: AppColors.inkSoft,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  String _textSizeLabel(ReaderTextSize size) => switch (size) {
    ReaderTextSize.small => 'text_size_small'.tr,
    ReaderTextSize.medium => 'text_size_medium'.tr,
    ReaderTextSize.large => 'text_size_large'.tr,
  };

  String _lineSpacingLabel(LineSpacing spacing) => switch (spacing) {
    LineSpacing.compact => 'line_spacing_compact'.tr,
    LineSpacing.normal => 'line_spacing_normal'.tr,
    LineSpacing.relaxed => 'line_spacing_relaxed'.tr,
  };

  String _themeModeLabel(AppThemeMode mode) => switch (mode) {
    AppThemeMode.light => 'theme_light'.tr,
    AppThemeMode.dark => 'theme_dark'.tr,
    AppThemeMode.system => 'theme_system'.tr,
  };
}

/// Deletes only the temporary files this app itself writes (share-card images)
/// rather than the whole OS temp directory, which other
/// plugins may also be using mid-session.
Future<void> _clearCache(BuildContext context) async {
  try {
    final dir = await getTemporaryDirectory();
    final count = await ShareImageCacheService.clearGeneratedImages(dir);
    Get.snackbar(
      'settings_clear_cache'.tr,
      count > 0
          ? 'settings_clear_cache_done'.trParams({'count': '$count'})
          : 'settings_clear_cache_empty'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
    );
  } catch (_) {
    Get.snackbar(
      'settings_clear_cache'.tr,
      'settings_action_failed_message'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
    );
  }
}

/// Writes a JSON snapshot of the child's tracked progress to a temp file and
/// hands it to the OS share sheet, so a parent can save or send it wherever
/// they like. Never includes the parent PIN.
Future<void> _exportData(BuildContext context) async {
  if (!context.mounted) return;
  final parent = Get.find<ParentService>();
  final target = parent.captureTarget(includeSession: false);
  final route = ModalRoute.of(context);
  final requiresPin = parent.requiresDestructiveAuthorization;
  final temporaryAuthorization =
      requiresPin && !parent.dashboardSessionAuthenticated.value;
  try {
    if (requiresPin) {
      final verified = await Get.to<bool>(
        () => PinUnlockScreen(onUnlocked: () => Get.back(result: true)),
      );
      if (verified != true || !context.mounted || !target()) return;
    }
    if (!context.mounted || route?.isCurrent != true || !target()) return;
    final authorization = parent.captureTarget();
    bool current() =>
        context.mounted &&
        route?.isActive == true &&
        target() &&
        authorization();
    await _showDataProgress(context, 'settings_export_preparing'.tr, () async {
      await BackupService().shareActiveBackup(
        temporaryDirectory: getTemporaryDirectory,
        callerIsCurrent: current,
        share: (file) async {
          final filename = file.uri.pathSegments.last;
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile(file.path, mimeType: 'application/json', name: filename),
              ],
              fileNameOverrides: [filename],
              subject: 'settings_export_data'.tr,
            ),
          );
        },
      );
    });
  } catch (_) {
    if (context.mounted && target()) {
      _showDataMessage(context, 'settings_export_data_failed'.tr);
    }
  } finally {
    if (temporaryAuthorization && target()) parent.endDashboardSession();
  }
}

Future<void> _importData(BuildContext context) async {
  final parent = Get.find<ParentService>();
  final target = parent.captureTarget(includeSession: false);
  bool Function()? authorization;
  final ownerRoute = ModalRoute.of(context);
  final feedbackToken = Object();
  bool isFeedbackOwnerCurrent() =>
      context.mounted && ownerRoute?.isCurrent == true;
  var feedback = VerifiedHapticOperation.capture(
    isCurrent: isFeedbackOwnerCurrent,
    token: feedbackToken,
  );
  VerifiedHapticOperation? restoreFeedback;
  var feedbackFinished = false;
  void finishFeedback({required bool success}) {
    if (feedbackFinished) return;
    feedbackFinished = true;
    if (success) {
      feedback.confirmation();
    } else {
      feedback.warning();
    }
  }

  try {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null) return;
    if (!context.mounted) return;
    // Accepting a file is an explicit new user action after the native picker.
    feedback.dispose();
    feedback = VerifiedHapticOperation.capture(
      isCurrent: isFeedbackOwnerCurrent,
      token: feedbackToken,
    );
    final length = await picked.length();
    if (!context.mounted) return;
    if ((length ?? 0) > 5 * 1024 * 1024) {
      _showDataMessage(context, 'settings_backup_invalid'.tr);
      finishFeedback(success: false);
      return;
    }
    final bytes = await picked.readAsBytes();
    if (!context.mounted) return;
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      _showDataMessage(context, 'settings_backup_invalid'.tr);
      finishFeedback(success: false);
      return;
    }

    final ValidatedBalnaduBackup backup;
    try {
      backup = BackupService.decodeAndValidate(utf8.decode(bytes));
    } catch (_) {
      _showDataMessage(context, 'settings_backup_invalid'.tr);
      finishFeedback(success: false);
      return;
    }
    if (!context.mounted || !target()) return;
    if (parent.requiresDestructiveAuthorization) {
      final verified = await Get.to<bool>(
        () => PinUnlockScreen(onUnlocked: () => Get.back(result: true)),
      );
      if (verified != true || !context.mounted || !target()) return;
    }
    authorization = parent.captureTarget();
    final restore = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.creamCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('settings_restore_title'.tr),
        content: Text(
          'settings_restore_message'.trParams({
            'date': MaterialLocalizations.of(
              dialogContext,
            ).formatShortDate(backup.exportedAt.toLocal()),
            'version': backup.appVersion,
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('cancel'.tr),
          ),
          ElevatedButton(
            onPressed: () {
              // Restore acceptance starts new foreground work, not a queued pulse.
              if (restoreFeedback == null) {
                feedback.dispose();
                restoreFeedback = VerifiedHapticOperation.capture(
                  isCurrent: isFeedbackOwnerCurrent,
                  token: feedbackToken,
                );
              }
              feedback = restoreFeedback!;
              Navigator.of(dialogContext).pop(true);
            },
            child: Text('settings_restore_button'.tr),
          ),
        ],
      ),
    );
    if (restore != true || !context.mounted) return;
    await _showDataProgress(context, 'settings_restore_loading'.tr, () async {
      await BackupService().restore(
        backup,
        targetIsCurrent: () => target() && authorization!(),
      );
    });
    if (context.mounted) {
      _showDataMessage(context, 'settings_restore_success'.tr);
      finishFeedback(success: true);
    }
  } on FormatException {
    if (context.mounted) {
      _showDataMessage(context, 'settings_backup_invalid'.tr);
      finishFeedback(success: false);
    }
  } catch (_) {
    if (context.mounted) {
      _showDataMessage(context, 'settings_import_failed'.tr);
      finishFeedback(success: false);
    }
  } finally {
    feedback.dispose();
    restoreFeedback?.dispose();
  }
}

Future<void> _showDataProgress(
  BuildContext context,
  String message,
  Future<void> Function() operation,
) async {
  if (!context.mounted) return;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppColors.creamCard,
        content: Row(
          children: [
            CircularProgressIndicator(color: AppColors.goldText),
            const SizedBox(width: 18),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  try {
    await operation();
  } finally {
    if (context.mounted &&
        Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}

void _showDataMessage(
  BuildContext context,
  String message, {
  bool replace = false,
}) {
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  if (replace) {
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
  }
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: AppColors.maroonSurface,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Future<void> _confirmReset(
  BuildContext context,
  ProgressService progress,
) async {
  final parent = Get.find<ParentService>();
  final target = parent.captureTarget(includeSession: false);
  if (parent.requiresDestructiveAuthorization) {
    final verified = await Get.to<bool>(
      () => PinUnlockScreen(onUnlocked: () => Get.back(result: true)),
    );
    if (verified != true || !context.mounted) return;
  }
  if (!target()) return;
  final authorization = parent.captureTarget();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('settings_reset_confirm_title'.tr),
      content: Text('settings_reset_confirm_message'.tr),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text('cancel'.tr),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.clay),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text('settings_reset_confirm_button'.tr),
        ),
      ],
    ),
  );
  if (confirmed == true && target() && authorization()) {
    await progress.resetProgress();
  }
}

class _NotificationSettingsControls extends StatelessWidget {
  final SettingsService settings;
  final LocalNotificationService? notifications;
  final bool dailyReminderOn;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool streakWarningOn;
  final bool badgeNotificationsOn;
  final bool newStoryNotificationsOn;

  const _NotificationSettingsControls({
    required this.settings,
    required this.notifications,
    required this.dailyReminderOn,
    required this.dailyReminderHour,
    required this.dailyReminderMinute,
    required this.streakWarningOn,
    required this.badgeNotificationsOn,
    required this.newStoryNotificationsOn,
  });

  Future<void> _asParent(
    BuildContext context,
    Future<void> Function(bool Function()) change,
  ) async {
    final parent = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>()
        : null;
    final owner = parent?.captureTarget(includeSession: false);
    var unlockForAction = false;
    try {
      if (parent != null && !parent.canManage) {
        if (!parent.credentialsAvailable || !parent.isPinSet) {
          await Get.to<void>(() => const ParentGateScreen());
          return;
        }
        unlockForAction = true;
        final verified = await Get.to<bool>(
          () => PinUnlockScreen(onUnlocked: () => Get.back(result: true)),
        );
        if (verified != true || owner?.call() != true) return;
      }
      final authorized = parent?.captureTarget(
        includeSession: parent.pinLockEnabled.value,
      );
      bool current() =>
          context.mounted &&
          (authorized?.call() ?? true) &&
          (parent?.canManage ?? true);
      if (current()) await change(current);
    } finally {
      if (unlockForAction && owner?.call() == true) {
        parent?.endDashboardSession();
      }
    }
  }

  Future<bool> _authorize(
    bool Function() current, {
    required bool needsScheduling,
  }) async {
    final service = notifications;
    if (service == null) {
      _showPermissionMessage(NotificationPermissionResult.unsupported);
      return false;
    }
    final result = await service.requestPermission(
      needsScheduling: needsScheduling,
    );
    if (!current()) return false;
    if (result == NotificationPermissionResult.granted) return true;
    _showPermissionMessage(result);
    return false;
  }

  void _showPermissionMessage(NotificationPermissionResult result) {
    final unsupported = result == NotificationPermissionResult.unsupported;
    Get.snackbar(
      unsupported
          ? 'settings_notifications'.tr
          : 'settings_notifications_denied_title'.tr,
      unsupported
          ? 'settings_notifications_unsupported'.tr
          : 'settings_notifications_denied_message'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
    );
  }

  void _showScheduleFailure() {
    Get.snackbar(
      'settings_notifications'.tr,
      'settings_notifications_schedule_failed'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
    );
  }

  Future<void> _toggleDaily(
    BuildContext context,
    bool value,
    bool Function() current,
  ) async {
    if (!value) {
      settings.setDailyReminderEnabled(false);
      await notifications?.cancelDailyReminder();
      return;
    }
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: dailyReminderHour,
        minute: dailyReminderMinute,
      ),
    );
    if (selected == null ||
        !current() ||
        !await _authorize(current, needsScheduling: true) ||
        !current()) {
      return;
    }
    settings.setDailyReminderTime(hour: selected.hour, minute: selected.minute);
    settings.setDailyReminderEnabled(true);
    final scheduled = await notifications?.scheduleDailyReminder() ?? false;
    if (!scheduled && current()) {
      settings.setDailyReminderEnabled(false);
      _showScheduleFailure();
    }
  }

  Future<void> _changeDailyTime(
    BuildContext context,
    bool Function() current,
  ) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: dailyReminderHour,
        minute: dailyReminderMinute,
      ),
    );
    if (selected == null || !current()) return;
    final oldHour = dailyReminderHour;
    final oldMinute = dailyReminderMinute;
    settings.setDailyReminderTime(hour: selected.hour, minute: selected.minute);
    final scheduled = await notifications?.scheduleDailyReminder() ?? false;
    if (!scheduled && current()) {
      settings.setDailyReminderTime(hour: oldHour, minute: oldMinute);
      await notifications?.scheduleDailyReminder();
      if (current()) _showScheduleFailure();
    }
  }

  Future<void> _toggleStreak(bool value, bool Function() current) async {
    if (!value) {
      settings.setStreakRiskWarningEnabled(false);
      await notifications?.cancelStreakWarnings();
      return;
    }
    if (!await _authorize(current, needsScheduling: true) || !current()) return;
    settings.setStreakRiskWarningEnabled(true);
    final scheduled = await notifications?.scheduleStreakWarnings() ?? false;
    if (!scheduled && current()) {
      settings.setStreakRiskWarningEnabled(false);
      _showScheduleFailure();
    }
  }

  Future<void> _toggleBadges(bool value, bool Function() current) async {
    if (!value) {
      settings.setBadgeNotificationsEnabled(false);
      await notifications?.cancelUpdate(NativeNoticeKind.achievement);
      return;
    }
    if (!await _authorize(current, needsScheduling: false) || !current()) {
      return;
    }
    settings.setBadgeNotificationsEnabled(true);
  }

  Future<void> _toggleNewStories(bool value, bool Function() current) async {
    if (!value) {
      settings.setNewStoryNotificationsEnabled(false);
      await notifications?.cancelUpdate(NativeNoticeKind.library);
      return;
    }
    if (!await _authorize(current, needsScheduling: false) || !current()) {
      return;
    }
    settings.setNewStoryNotificationsEnabled(true);
    await notifications?.checkForNewStories();
  }

  @override
  Widget build(BuildContext context) {
    final reminderTime = TimeOfDay(
      hour: dailyReminderHour,
      minute: dailyReminderMinute,
    );
    final cells = <Widget>[
      _NotificationCell(
        keyPrefix: 'settings_daily_reminder_switch',
        icon: Icons.calendar_month_outlined,
        label: 'settings_daily_reminder'.tr,
        value: dailyReminderOn,
        onChanged: (value) => unawaited(
          _asParent(
            context,
            (current) => _toggleDaily(context, value, current),
          ),
        ),
        detail: dailyReminderOn
            ? MaterialLocalizations.of(context).formatTimeOfDay(reminderTime)
            : null,
        onDetailTap: () => unawaited(
          _asParent(context, (current) => _changeDailyTime(context, current)),
        ),
      ),
      _NotificationCell(
        keyPrefix: 'settings_streak_warning_switch',
        icon: Icons.shield_outlined,
        label: 'settings_streak_risk_warning'.tr,
        value: streakWarningOn,
        onChanged: (value) => unawaited(
          _asParent(context, (current) => _toggleStreak(value, current)),
        ),
      ),
      _NotificationCell(
        keyPrefix: 'settings_badge_alerts_switch',
        icon: Icons.emoji_events_outlined,
        label: 'settings_badge_notifications'.tr,
        value: badgeNotificationsOn,
        onChanged: (value) => unawaited(
          _asParent(context, (current) => _toggleBadges(value, current)),
        ),
      ),
      _NotificationCell(
        keyPrefix: 'settings_new_story_alerts_switch',
        icon: Icons.auto_stories_outlined,
        label: 'settings_new_story_notifications'.tr,
        value: newStoryNotificationsOn,
        onChanged: (value) => unawaited(
          _asParent(context, (current) => _toggleNewStories(value, current)),
        ),
      ),
    ];
    return Column(
      children: [
        if (notifications case final service? when service.isSupported)
          Obx(() {
            final permission = service.androidPermission.value;
            final paused = service.schedulesPaused;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('native_notification_help'.tr),
                ),
                if (permission != null)
                  TextButton(
                    key: const ValueKey('native_notification_system_settings'),
                    onPressed: () => unawaited(
                      _asParent(
                        context,
                        (_) => service.openSystemNotificationSettings(),
                      ),
                    ),
                    child: Text(
                      (permission
                              ? 'native_permission_on'
                              : 'native_permission_off')
                          .tr,
                    ),
                  ),
                if (paused) Text('native_quiet_pause'.tr),
                const SizedBox(height: 8),
              ],
            );
          }),
        for (final (index, cell) in cells.indexed) ...[
          if (index > 0) const SizedBox(height: 6),
          cell,
        ],
      ],
    );
  }
}

class _NotificationCell extends StatelessWidget {
  final String keyPrefix;
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? detail;
  final VoidCallback? onDetailTap;

  const _NotificationCell({
    required this.keyPrefix,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.detail,
    this.onDetailTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
      fill: AppColors.creamCard.withValues(alpha: AppColors.isDark ? .22 : .27),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: AppColors.ink.withValues(alpha: AppColors.isDark ? .16 : .09),
      ),
      boxShadow: const [],
      child: Row(
        children: [
          Icon(icon, color: AppColors.saffronDeep, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                    height: 1.18,
                  ),
                ),
                if (detail != null)
                  SpringPressFeedback.builder(
                    enabled: onDetailTap != null,
                    builder: (context, states) => InkWell(
                      key: const ValueKey('settings_daily_reminder_time'),
                      statesController: states,
                      onTap: onDetailTap,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 2),
                        child: Text(
                          detail!,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: AppColors.saffronText,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SettingsLiquidGlassSwitch(
            keyPrefix: keyPrefix,
            semanticLabel: label,
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AppTouchFeedbackRow extends StatelessWidget {
  const _AppTouchFeedbackRow({required this.settings});

  final SettingsService settings;

  Future<void> _save(BuildContext context, bool value) async {
    final saved = await settings.setAppTouchFeedbackEnabled(value);
    if (!saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('settings_app_touch_feedback_save_failed'.tr)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final supported = Get.isRegistered<BalnaduHapticService>()
        ? Get.find<BalnaduHapticService>().isSupported
        : !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Obx(() {
      final value = settings.appTouchFeedbackEnabled.value;
      return Padding(
        key: const ValueKey('settings_app_touch_feedback_row'),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: MergeSemantics(
          child: Row(
            children: [
              Icon(
                Icons.vibration_rounded,
                color: supported
                    ? AppColors.saffronDeep
                    : AppColors.ink.withValues(alpha: .3),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'settings_app_touch_feedback'.tr,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'settings_app_touch_feedback_hint'.tr,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                    ),
                    if (!supported) ...[
                      const SizedBox(height: 3),
                      Text(
                        'settings_app_touch_feedback_unavailable'.tr,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SettingsLiquidGlassSwitch(
                keyPrefix: 'settings_app_touch_feedback_switch',
                switchKey: const ValueKey('settings_app_touch_feedback_switch'),
                gentleThumbMotion: true,
                value: value,
                onChanged: supported
                    ? (value) => unawaited(_save(context, value))
                    : null,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String labelKey;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _SwitchRow({
    required this.icon,
    required this.labelKey,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onChanged == null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          color: disabled
              ? AppColors.ink.withValues(alpha: 0.3)
              : AppColors.saffronDeep,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                labelKey.tr,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: disabled ? AppColors.ink.withValues(alpha: 0.4) : null,
                ),
              ),
            ],
          ),
        ),
        SettingsLiquidGlassSwitch(
          keyPrefix: '${labelKey}_switch',
          semanticLabel: labelKey.tr,
          gentleThumbMotion: labelKey == 'settings_dyslexia_font',
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader();

  @override
  Widget build(BuildContext context) {
    return FloatingPageHeader(
      title: 'settings_title'.tr,
      backKey: const ValueKey('settings_back_button'),
      titleKey: const ValueKey('settings_header_title'),
      protectLensContent: true,
      translucentOnScroll: true,
    );
  }
}

class _SegmentedSettingRow extends StatelessWidget {
  final String keyPrefix;
  final IconData icon;
  final String label;
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _SegmentedSettingRow({
    required this.keyPrefix,
    required this.icon,
    required this.label,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(16) >= 25.6;
    final labelWidget = Row(
      children: [
        Icon(icon, color: AppColors.saffronDeep, size: 25),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            maxLines: largeText ? null : 2,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              height: 1.16,
            ),
          ),
        ),
      ],
    );

    final segments = SettingsGlassSegmentedControl(
      keyPrefix: keyPrefix,
      labels: labels,
      selectedIndex: selectedIndex,
      onSelected: onSelected,
      adaptToLargeText: largeText,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 330 ||
            (largeText && constraints.maxWidth < 480)) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Column(
              children: [labelWidget, const SizedBox(height: 9), segments],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(flex: 5, child: labelWidget),
              const SizedBox(width: 10),
              Expanded(flex: 7, child: segments),
            ],
          ),
        );
      },
    );
  }
}

/// Keeps the Settings row layout while using the same compact picker as the
/// app headers and readers.
class _LanguageSettingRow extends StatelessWidget {
  const _LanguageSettingRow();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Icon(Icons.language_rounded, color: AppColors.saffronDeep, size: 25),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'settings_language'.tr,
            maxLines: 2,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
              height: 1.16,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const LanguageToggleButton(
          popupKey: ValueKey('settings_language_button'),
          enablePressFeedback: true,
          enableHaptics: true,
        ),
      ],
    ),
  );
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      color: AppColors.ink.withValues(alpha: AppColors.isDark ? .16 : .09),
    );
  }
}

class _Section extends StatelessWidget {
  final String? titleKey;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _Section({
    required this.titleKey,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (titleKey != null) ...[
          Text(
            titleKey!.tr.toUpperCase(),
            style: AppFonts.display(
              Get.locale,
              base: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: AppColors.saffronText,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        GlassSurface(
          borderRadius: BorderRadius.circular(20),
          padding: padding,
          // Settings sections sit in the scrolling column, so they don't need
          // their own backdrop layer. The floating header remains the blurred
          // lens while these cards use a lighter tinted glass surface.
          blurSigma: 0,
          fill: AppColors.glassFill.withValues(
            alpha: AppColors.isDark ? .20 : .14,
          ),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? hint;
  final Color? color;
  final VoidCallback onPressed;

  const _ActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.hint,
    this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.maroon;
    return SpringPressFeedback.builder(
      builder: (context, states) => Material(
        color: Colors.transparent,
        child: InkWell(
          statesController: states,
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Icon(icon, color: fg, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (hint != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          hint!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.inkFaint),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.inkSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact selector; open readers adopt this preference on their next opening.
class _ReadingStyleRow extends StatelessWidget {
  final SettingsService settings;
  const _ReadingStyleRow({required this.settings});

  @override
  Widget build(BuildContext context) => Obx(() {
    final style = settings.readerStyle.value;
    return SpringPressFeedback.builder(
      builder: (context, states) => Material(
        color: Colors.transparent,
        child: ListTile(
          statesController: states,
          key: const ValueKey('settings_reader_style'),
          leading: Icon(readerStyleIcon(style), color: AppColors.goldText),
          title: Text('settings_reader_style'.tr),
          subtitle: Text('reader_style_${style.name}'.tr),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () {
            requestAcceptedLightHaptic();
            showReadingStyleSelector(
              context,
              enablePressFeedback: true,
              enableHaptics: true,
            );
          },
        ),
      ),
    );
  });
}
