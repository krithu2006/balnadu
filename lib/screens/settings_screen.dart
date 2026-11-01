import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../app_info.dart';
import '../services/auth_service.dart';
import '../services/balnadu_haptic_service.dart';
import '../widgets/auth/account_section.dart';
import '../services/language_service.dart';
import '../services/local_notification_service.dart';
import '../services/backup_service.dart';
import '../services/parent_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../services/narration_configuration.dart';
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
import 'story_reader_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _narrationExpanded = false;
  final ScrollController _mainScrollController = ScrollController();

  @override
  void dispose() {
    _mainScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final languageService = Get.find<LanguageService>();
    final settings = Get.find<SettingsService>();
    final progress = Get.find<ProgressService>();
    final theme = Get.find<AppThemeService>();
    final notifications = Get.isRegistered<LocalNotificationService>()
        ? Get.find<LocalNotificationService>()
        : null;

    return Obx(() {
      final locale = languageService.currentLocale.value;
      final themeMode = theme.mode.value;
      theme.isDark.value; // repaint this screen when the palette flips
      final colorTheme = theme.colorTheme.value;
      final textSize = settings.textSize.value;
      final lineSpacing = settings.lineSpacing.value;
      final dyslexiaFont = settings.dyslexiaFriendlyFont.value;
      final audioOn = settings.audioNarrationEnabled.value;
      final autoplayOn = settings.autoplayNarration.value;
      final narrationGender = settings.narrationVoiceGender.value;
      final narrationRate = settings.narrationSpeechRate.value;
      final narrationPitch = settings.narrationPitch.value;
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
            Positioned(top: -62, right: -66, child: _MandalaCorner()),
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
                          titleKey: 'settings_narration_section',
                          child: Column(
                            children: [
                              _SwitchRow(
                                icon: Icons.volume_up_outlined,
                                labelKey: 'settings_audio_narration',
                                value: audioOn,
                                onChanged: settings.setAudioNarrationEnabled,
                              ),
                              _CardDivider(),
                              _SwitchRow(
                                icon: Icons.play_circle_outline_rounded,
                                labelKey: 'settings_autoplay',
                                value: autoplayOn,
                                onChanged: audioOn
                                    ? settings.setAutoplayNarration
                                    : null,
                              ),
                              _CardDivider(),
                              _ExpandableRow(
                                icon: Icons.tune_rounded,
                                label: 'settings_advanced_narration'.tr,
                                subtitle: 'settings_advanced_narration_hint'.tr,
                                expanded: _narrationExpanded,
                                onTap: () => setState(
                                  () =>
                                      _narrationExpanded = !_narrationExpanded,
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                child: _narrationExpanded
                                    ? Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          4,
                                          8,
                                          4,
                                          6,
                                        ),
                                        child: _NarrationSettingsControls(
                                          locale: locale,
                                          gender: narrationGender,
                                          speechRate: narrationRate,
                                          pitch: narrationPitch,
                                          settings: settings,
                                        ),
                                      )
                                    : const SizedBox(width: double.infinity),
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
  await _showDataProgress(context, 'settings_export_preparing'.tr, () async {
    try {
      final dir = await getTemporaryDirectory();
      final file = await BackupService().writeTemporaryBackup(dir);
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
    } catch (_) {
      Get.snackbar(
        'settings_export_data_failed'.tr,
        'settings_action_failed_message'.tr,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.maroonSurface,
        colorText: Colors.white,
        margin: const EdgeInsets.all(14),
        borderRadius: 18,
      );
    }
  });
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

void _showDataMessage(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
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

  Future<bool> _authorize({required bool needsScheduling}) async {
    final service = notifications;
    if (service == null) {
      _showPermissionMessage(NotificationPermissionResult.unsupported);
      return false;
    }
    final result = await service.requestPermission(
      needsScheduling: needsScheduling,
    );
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
      mainButton: unsupported
          ? null
          : TextButton(
              onPressed: notifications?.openSystemNotificationSettings,
              child: Text(
                'settings_notifications_open_system'.tr,
                style: const TextStyle(color: Colors.white),
              ),
            ),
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

  Future<void> _toggleDaily(BuildContext context, bool value) async {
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
    if (selected == null || !await _authorize(needsScheduling: true)) return;
    settings.setDailyReminderTime(hour: selected.hour, minute: selected.minute);
    settings.setDailyReminderEnabled(true);
    final scheduled = await notifications?.scheduleDailyReminder() ?? false;
    if (!scheduled) {
      settings.setDailyReminderEnabled(false);
      _showScheduleFailure();
    }
  }

  Future<void> _changeDailyTime(BuildContext context) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: dailyReminderHour,
        minute: dailyReminderMinute,
      ),
    );
    if (selected == null) return;
    final oldHour = dailyReminderHour;
    final oldMinute = dailyReminderMinute;
    settings.setDailyReminderTime(hour: selected.hour, minute: selected.minute);
    final scheduled = await notifications?.scheduleDailyReminder() ?? false;
    if (!scheduled) {
      settings.setDailyReminderTime(hour: oldHour, minute: oldMinute);
      await notifications?.scheduleDailyReminder();
      _showScheduleFailure();
    }
  }

  Future<void> _toggleStreak(bool value) async {
    if (!value) {
      settings.setStreakRiskWarningEnabled(false);
      await notifications?.cancelStreakWarnings();
      return;
    }
    if (!await _authorize(needsScheduling: true)) return;
    settings.setStreakRiskWarningEnabled(true);
    final scheduled = await notifications?.scheduleStreakWarnings() ?? false;
    if (!scheduled) {
      settings.setStreakRiskWarningEnabled(false);
      _showScheduleFailure();
    }
  }

  Future<void> _toggleBadges(bool value) async {
    if (!value) {
      settings.setBadgeNotificationsEnabled(false);
      return;
    }
    if (!await _authorize(needsScheduling: false)) return;
    settings.setBadgeNotificationsEnabled(true);
  }

  Future<void> _toggleNewStories(bool value) async {
    if (!value) {
      settings.setNewStoryNotificationsEnabled(false);
      return;
    }
    if (!await _authorize(needsScheduling: false)) return;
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
        onChanged: (value) => unawaited(_toggleDaily(context, value)),
        detail: dailyReminderOn
            ? MaterialLocalizations.of(context).formatTimeOfDay(reminderTime)
            : null,
        onDetailTap: () => unawaited(_changeDailyTime(context)),
      ),
      _NotificationCell(
        keyPrefix: 'settings_streak_warning_switch',
        icon: Icons.shield_outlined,
        label: 'settings_streak_risk_warning'.tr,
        value: streakWarningOn,
        onChanged: (value) => unawaited(_toggleStreak(value)),
      ),
      _NotificationCell(
        keyPrefix: 'settings_badge_alerts_switch',
        icon: Icons.emoji_events_outlined,
        label: 'settings_badge_notifications'.tr,
        value: badgeNotificationsOn,
        onChanged: (value) => unawaited(_toggleBadges(value)),
      ),
      _NotificationCell(
        keyPrefix: 'settings_new_story_alerts_switch',
        icon: Icons.auto_stories_outlined,
        label: 'settings_new_story_notifications'.tr,
        value: newStoryNotificationsOn,
        onChanged: (value) => unawaited(_toggleNewStories(value)),
      ),
    ];
    return Column(
      children: [
        for (var index = 0; index < cells.length; index += 2) ...[
          if (index > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: cells[index]),
                const SizedBox(width: 8),
                Expanded(child: cells[index + 1]),
              ],
            ),
          ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.creamCard.withValues(
          alpha: AppColors.isDark ? .22 : .36,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.ink.withValues(alpha: AppColors.isDark ? .16 : .09),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: AppColors.saffronDeep, size: 25),
              SettingsLiquidGlassSwitch(
                keyPrefix: keyPrefix,
                semanticLabel: label,
                value: value,
                onChanged: onChanged,
              ),
            ],
          ),
          const SizedBox(height: 2),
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
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.saffronText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NarrationSettingsControls extends StatefulWidget {
  final Locale locale;
  final NarrationVoiceGender gender;
  final double speechRate;
  final double pitch;
  final SettingsService settings;

  const _NarrationSettingsControls({
    required this.locale,
    required this.gender,
    required this.speechRate,
    required this.pitch,
    required this.settings,
  });

  @override
  State<_NarrationSettingsControls> createState() =>
      _NarrationSettingsControlsState();
}

class _NarrationSettingsControlsState
    extends State<_NarrationSettingsControls> {
  final FlutterTts _previewTts = FlutterTts();
  bool _previewing = false;

  @override
  void initState() {
    super.initState();
    _previewTts.setStartHandler(() {
      if (mounted) setState(() => _previewing = true);
    });
    _previewTts.setCompletionHandler(_previewFinished);
    _previewTts.setCancelHandler(_previewFinished);
    _previewTts.setErrorHandler((_) {
      _previewFinished();
      _showPreviewError();
    });
  }

  @override
  void dispose() {
    unawaited(_previewTts.stop());
    super.dispose();
  }

  void _previewFinished() {
    if (mounted) setState(() => _previewing = false);
  }

  Future<void> _togglePreview() async {
    if (_previewing) {
      await _previewTts.stop();
      _previewFinished();
      return;
    }

    setState(() => _previewing = true);
    final locale = ReaderController.ttsLocaleFor(widget.locale);
    final sample = ReaderController.sanitizeNarrationText(
      'settings_narration_test_phrase'.tr,
    );
    try {
      await _previewTts.stop();
      final setup = await NarrationConfiguration.apply(
        _previewTts,
        locale: locale,
        gender: widget.gender,
        speechRate: widget.speechRate,
        pitch: widget.pitch,
        isCurrent: () => mounted && _previewing,
      );
      if (!mounted || !_previewing) return;
      if (!setup.canSpeak) {
        _previewFinished();
        _showPreviewError();
        return;
      }
      if (!setup.matchesPreference) _showVoicePreferenceFallback();
      final result = await _previewTts.speak(sample);
      if (!ReaderController.speakResultWasAccepted(result, isWeb: kIsWeb)) {
        _previewFinished();
        _showPreviewError();
      }
    } catch (_) {
      _previewFinished();
      _showPreviewError();
    }
  }

  void _showPreviewError() {
    if (!mounted) return;
    Get.snackbar(
      'settings_test_voice_failed'.tr,
      'settings_test_voice_failed_hint'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
      duration: const Duration(seconds: 2),
    );
  }

  void _showVoicePreferenceFallback() {
    if (!mounted) return;
    Get.snackbar(
      'settings_${widget.gender.name}_voice_unavailable'.tr,
      'settings_${widget.gender.name}_voice_unavailable_hint'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
      duration: const Duration(seconds: 3),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'settings_voice_preference'.tr,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final gender in NarrationVoiceGender.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _ChoiceButton(
                    key: ValueKey('settings_voice_${gender.name}'),
                    label: _genderLabel(gender),
                    selected: gender == widget.gender,
                    onTap: () {
                      if (widget.settings.narrationVoiceGender.value !=
                          gender) {
                        requestAcceptedSelectionHaptic();
                      }
                      widget.settings.setNarrationVoiceGender(gender);
                    },
                    fullWidth: true,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _NarrationSlider(
          label: 'settings_speech_rate'.tr,
          leadingLabel: 'settings_speech_slow'.tr,
          trailingLabel: 'settings_speech_fast'.tr,
          value: widget.speechRate,
          min: .35,
          max: .70,
          divisions: 14,
          onChanged: widget.settings.setNarrationSpeechRate,
        ),
        const SizedBox(height: 14),
        _NarrationSlider(
          label: 'settings_pitch'.tr,
          leadingLabel: 'settings_pitch_low'.tr,
          trailingLabel: 'settings_pitch_high'.tr,
          value: widget.pitch,
          min: .90,
          max: 1.20,
          divisions: 12,
          onChanged: widget.settings.setNarrationPitch,
        ),
        const SizedBox(height: 16),
        _ActionButton(
          key: const ValueKey('settings_test_voice'),
          icon: _previewing
              ? Icons.stop_circle_outlined
              : Icons.play_circle_outline_rounded,
          label: _previewing
              ? 'settings_stop_voice_test'.tr
              : 'settings_test_voice'.tr,
          hint: 'settings_test_voice_hint'.tr,
          onPressed: _togglePreview,
        ),
      ],
    );
  }

  String _genderLabel(NarrationVoiceGender gender) => switch (gender) {
    NarrationVoiceGender.male => 'settings_voice_male'.tr,
    NarrationVoiceGender.female => 'settings_voice_female'.tr,
  };
}

class _NarrationSlider extends StatelessWidget {
  final String label;
  final String leadingLabel;
  final String trailingLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _NarrationSlider({
    required this.label,
    required this.leadingLabel,
    required this.trailingLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              value.toStringAsFixed(2),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.maroon,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Text(leadingLabel, style: Theme.of(context).textTheme.bodySmall),
            Expanded(
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                divisions: divisions,
                activeColor: AppColors.saffronDeep,
                label: value.toStringAsFixed(2),
                onChanged: onChanged,
              ),
            ),
            Text(trailingLabel, style: Theme.of(context).textTheme.bodySmall),
          ],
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
    );
  }
}

class _MandalaCorner extends StatelessWidget {
  const _MandalaCorner();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: AppColors.isDark ? .11 : .16,
        child: CustomPaint(
          size: const Size.square(230),
          painter: _MandalaPainter(AppColors.saffronDeep),
        ),
      ),
    );
  }
}

class _MandalaPainter extends CustomPainter {
  final Color color;

  const _MandalaPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35;
    for (final radius in [34.0, 58.0, 82.0, 106.0]) {
      canvas.drawCircle(center, radius, paint);
    }
    for (var ring = 0; ring < 3; ring++) {
      final petals = 12 + ring * 4;
      final orbit = 48.0 + ring * 27;
      final petal = 18.0 + ring * 3;
      for (var i = 0; i < petals; i++) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(i * 6.28318530718 / petals);
        canvas.translate(0, -orbit);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: petal, height: petal * 2),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MandalaPainter oldDelegate) =>
      oldDelegate.color != color;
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
    final labelWidget = Row(
      children: [
        Icon(icon, color: AppColors.saffronDeep, size: 25),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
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
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 330) {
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

class _ExpandableRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool expanded;
  final VoidCallback onTap;

  const _ExpandableRow({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.expanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: AppColors.saffronDeep, size: 25),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              AnimatedRotation(
                turns: expanded ? .25 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.inkSoft,
                  size: 27,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
          child: SizedBox(width: double.infinity, child: child),
        ),
      ],
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool fullWidth;

  const _ChoiceButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.saffronText : AppColors.ink;

    return SpringPressFeedback.builder(
      builder: (context, states) => Material(
        color: Colors.transparent,
        child: InkWell(
          statesController: states,
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: fullWidth ? double.infinity : null,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? (AppColors.isDark
                        ? AppColors.creamCard.withValues(alpha: .92)
                        : Colors.white.withValues(alpha: .94))
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AppColors.saffron.withValues(alpha: .12)
                    : Colors.transparent,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.shadow.withValues(alpha: .10),
                        blurRadius: 9,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      height: 1.05,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The native input retains H1 ownership; its glass presentation is silent.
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
          value: value,
          onChanged: onChanged,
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
                Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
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
