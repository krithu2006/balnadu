import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/language_service.dart';
import '../services/local_notification_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/responsive_layout.dart';
import 'story_reader_screen.dart';

class _ColorThemePicker extends StatelessWidget {
  const _ColorThemePicker();

  @override
  Widget build(BuildContext context) {
    final theme = Get.find<AppThemeService>();
    return Obx(() {
      final active = theme.colorTheme.value;
      final dark = theme.isDark.value;
      return SafeArea(
        child: GlassSurface.overlay(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'settings_color_theme'.tr,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: AppColors.ink),
                ),
                const SizedBox(height: 12),
                for (final option in AppColorTheme.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassSurface(
                      fill: option.palette(dark).creamCard,
                      border: Border.all(color: option.palette(dark).gold),
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          key: ValueKey('color_theme_${option.name}'),
                          title: Text(
                            option.label,
                            style: TextStyle(color: option.palette(dark).ink),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Wrap(
                              spacing: 6,
                              children: [
                                for (final color in [
                                  option.colors[0],
                                  option.colors[1],
                                  option.colors[2],
                                  option.palette(dark).cream,
                                ])
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: option
                                            .palette(dark)
                                            .inkSoft
                                            .withValues(alpha: .4),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          trailing: active == option
                              ? Icon(
                                  Icons.check_rounded,
                                  color: option.palette(dark).goldText,
                                )
                              : null,
                          onTap: () => theme.setColorTheme(option),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _narrationExpanded = false;
  bool _helpExpanded = false;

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
        backgroundColor: AppColors.cream,
        body: Stack(
          children: [
            const Positioned(top: -62, right: -66, child: _MandalaCorner()),
            SafeArea(
              child: ResponsiveContent(
                maxWidth: 760,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                  children: [
                    const _SettingsHeader(),
                    const SizedBox(height: 28),
                    _Section(
                      titleKey: 'settings_reading_section',
                      child: Column(
                        children: [
                          const _LanguageSettingRow(),
                          const _CardDivider(),
                          _SegmentedSettingRow(
                            icon: Icons.light_mode_outlined,
                            label: 'settings_appearance'.tr,
                            labels: [
                              for (final option in AppThemeMode.values)
                                _themeModeLabel(option),
                            ],
                            selectedIndex: AppThemeMode.values.indexOf(
                              themeMode,
                            ),
                            onSelected: (index) =>
                                theme.setMode(AppThemeMode.values[index]),
                          ),
                          const _CardDivider(),
                          Material(
                            color: Colors.transparent,
                            child: ListTile(
                              key: const ValueKey('settings_color_theme'),
                              leading: Icon(
                                Icons.palette_outlined,
                                color: AppColors.goldText,
                              ),
                              title: Text('settings_color_theme'.tr),
                              subtitle: Text(colorTheme.label),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => const _ColorThemePicker(),
                              ),
                            ),
                          ),
                          const _CardDivider(),
                          _SegmentedSettingRow(
                            icon: Icons.text_fields_rounded,
                            label: 'settings_text_size'.tr,
                            labels: [
                              for (final size in ReaderTextSize.values)
                                _textSizeLabel(size),
                            ],
                            selectedIndex: ReaderTextSize.values.indexOf(
                              textSize,
                            ),
                            onSelected: (index) => settings.setTextSize(
                              ReaderTextSize.values[index],
                            ),
                          ),
                          const _CardDivider(),
                          _SegmentedSettingRow(
                            icon: Icons.format_line_spacing_rounded,
                            label: 'settings_line_spacing'.tr,
                            labels: [
                              for (final spacing in LineSpacing.values)
                                _lineSpacingLabel(spacing),
                            ],
                            selectedIndex: LineSpacing.values.indexOf(
                              lineSpacing,
                            ),
                            onSelected: (index) => settings.setLineSpacing(
                              LineSpacing.values[index],
                            ),
                          ),
                          const _CardDivider(),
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
                          const _CardDivider(),
                          _SwitchRow(
                            icon: Icons.play_circle_outline_rounded,
                            labelKey: 'settings_autoplay',
                            value: autoplayOn,
                            onChanged: audioOn
                                ? settings.setAutoplayNarration
                                : null,
                          ),
                          const _CardDivider(),
                          _ExpandableRow(
                            icon: Icons.tune_rounded,
                            label: 'settings_advanced_narration'.tr,
                            subtitle: 'settings_advanced_narration_hint'.tr,
                            expanded: _narrationExpanded,
                            onTap: () => setState(
                              () => _narrationExpanded = !_narrationExpanded,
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
                      titleKey: 'settings_data_about_section',
                      child: Column(
                        children: [
                          _ActionButton(
                            icon: Icons.image_outlined,
                            label: 'settings_clear_cache'.tr,
                            hint: 'settings_clear_cache_hint'.tr,
                            onPressed: () => _clearCache(context),
                          ),
                          const _CardDivider(),
                          _ActionButton(
                            icon: Icons.file_download_outlined,
                            label: 'settings_export_data'.tr,
                            onPressed: () => _exportData(progress),
                          ),
                          const _CardDivider(),
                          _ActionButton(
                            icon: Icons.restart_alt_rounded,
                            label: 'settings_reset_progress'.tr,
                            color: AppColors.clay,
                            onPressed: () => _confirmReset(context, progress),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Balnadu  •  ${'settings_version'.tr} 1.0.0',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.inkSoft,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GlassSurface(
                      borderRadius: BorderRadius.circular(20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          _ExpandableRow(
                            icon: Icons.help_outline_rounded,
                            label: 'settings_help_title'.tr,
                            expanded: _helpExpanded,
                            onTap: () =>
                                setState(() => _helpExpanded = !_helpExpanded),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            child: _helpExpanded
                                ? const Padding(
                                    padding: EdgeInsets.fromLTRB(4, 4, 4, 10),
                                    child: _HelpContents(),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                        ],
                      ),
                    ),
                  ],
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

/// Deletes only the temporary files this app itself writes (share-card PNGs,
/// data-export JSON) rather than the whole OS temp directory, which other
/// plugins may also be using mid-session.
Future<void> _clearCache(BuildContext context) async {
  try {
    final dir = await getTemporaryDirectory();
    var count = 0;
    if (dir.existsSync()) {
      for (final entity in dir.listSync()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (name.startsWith('thirtu_achievement_') ||
            name.startsWith('balnadu_export_')) {
          try {
            entity.deleteSync();
            count++;
          } on FileSystemException {
            // Best-effort: a file another process is holding open just stays.
          }
        }
      }
    }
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
Future<void> _exportData(ProgressService progress) async {
  try {
    final data = progress.exportDataJson();
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/balnadu_export_${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
      flush: true,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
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
}

/// Opens the device's mail app with a pre-filled subject. The address is a
/// placeholder until a real support inbox exists; this only opens the
/// user's own mail client — nothing is sent unless they choose to.
Future<void> _sendFeedback() async {
  final uri = Uri(
    scheme: 'mailto',
    path: 'support@balnadu.app',
    query: 'subject=${Uri.encodeComponent('settings_feedback_subject'.tr)}',
  );
  try {
    final launched = await launchUrl(uri);
    if (!launched) throw Exception('no mail handler');
  } catch (_) {
    Get.snackbar(
      'settings_feedback_failed'.tr,
      'settings_action_failed_message'.tr,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
      margin: const EdgeInsets.all(14),
      borderRadius: 18,
    );
  }
}

void _confirmReset(BuildContext context, ProgressService progress) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('settings_reset_confirm_title'.tr),
      content: Text('settings_reset_confirm_message'.tr),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('cancel'.tr),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.clay),
          onPressed: () {
            progress.resetProgress();
            Navigator.of(context).pop();
          },
          child: Text('settings_reset_confirm_button'.tr),
        ),
      ],
    ),
  );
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
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 144,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      children: [
        _NotificationCell(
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
          icon: Icons.shield_outlined,
          label: 'settings_streak_risk_warning'.tr,
          value: streakWarningOn,
          onChanged: (value) => unawaited(_toggleStreak(value)),
        ),
        _NotificationCell(
          icon: Icons.emoji_events_outlined,
          label: 'settings_badge_notifications'.tr,
          value: badgeNotificationsOn,
          onChanged: (value) => unawaited(_toggleBadges(value)),
        ),
        _NotificationCell(
          icon: Icons.auto_stories_outlined,
          label: 'settings_new_story_notifications'.tr,
          value: newStoryNotificationsOn,
          onChanged: (value) => unawaited(_toggleNewStories(value)),
        ),
      ],
    );
  }
}

class _NotificationCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? detail;
  final VoidCallback? onDetailTap;

  const _NotificationCell({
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
              Transform.scale(
                scale: .82,
                child: Switch(
                  value: value,
                  onChanged: onChanged,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.brightOrange,
                ),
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
            InkWell(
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
      dynamic languageResult;
      try {
        languageResult = await _previewTts.setLanguage(locale);
      } catch (_) {
        // A locale-matching voice selected below may still be usable.
      }
      var selectedVoice = false;
      try {
        NarrationVoiceSelection? selection;
        for (var attempt = 1; attempt <= 3 && selection == null; attempt++) {
          final rawVoices = await _previewTts.getVoices.timeout(
            const Duration(milliseconds: 900),
          );
          if (rawVoices is Iterable) {
            selection = ReaderController.voiceSelectionFor(
              rawVoices,
              locale,
              genderPreference: widget.gender,
            );
          }
          if (selection == null && attempt < 3) {
            await Future<void>.delayed(const Duration(milliseconds: 250));
          }
        }
        if (selection != null) {
          final result = await _previewTts.setVoice(selection.voice);
          selectedVoice = kIsWeb
              ? result == null || result == 1
              : result == 1 || result == true;
          if (widget.gender == NarrationVoiceGender.female &&
              !selection.matchesGenderPreference) {
            _showFemaleVoiceFallback();
          }
        }
        if (widget.gender == NarrationVoiceGender.female && selection == null) {
          _showFemaleVoiceFallback();
        }
      } catch (_) {
        // A successful native setLanguage can still choose its local default.
      }
      final languageConfigured =
          !kIsWeb && (languageResult == 1 || languageResult == true);
      if (!languageConfigured && !selectedVoice) {
        _previewFinished();
        _showPreviewError();
        return;
      }
      await _previewTts.setSpeechRate(
        ReaderController.speechRateForPlatform(
          widget.speechRate,
          isWeb: kIsWeb,
        ),
      );
      await _previewTts.setPitch(widget.pitch);
      await _previewTts.setVolume(1.0);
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

  void _showFemaleVoiceFallback() {
    if (!mounted) return;
    Get.snackbar(
      'settings_female_voice_unavailable'.tr,
      'settings_female_voice_unavailable_hint'.tr,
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
                    label: _genderLabel(gender),
                    selected: gender == widget.gender,
                    onTap: () =>
                        widget.settings.setNarrationVoiceGender(gender),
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
    return SizedBox(
      height: 62,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: MaterialLocalizations.of(context).backButtonTooltip,
              child: GlassSurface.chrome(
                borderRadius: BorderRadius.circular(31),
                padding: EdgeInsets.zero,
                fill: AppColors.creamCard.withValues(alpha: .54),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const ValueKey('settings_back_button'),
                    borderRadius: BorderRadius.circular(31),
                    onTap: () => Navigator.of(context).maybePop(),
                    child: SizedBox(
                      width: 62,
                      height: 62,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.saffronDeep,
                        size: 31,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 76),
            child: Text(
              'settings_title'.tr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  color: AppColors.ink,
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
          ),
        ],
      ),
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
  final IconData icon;
  final String label;
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _SegmentedSettingRow({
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

    final segments = Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.cream.withValues(alpha: AppColors.isDark ? .55 : .58),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.ink.withValues(alpha: AppColors.isDark ? .18 : .10),
        ),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: _ChoiceButton(
                label: labels[index],
                selected: index == selectedIndex,
                onTap: () => onSelected(index),
                fullWidth: true,
              ),
            ),
        ],
      ),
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
        const LanguageToggleButton(),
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
    required this.label,
    required this.selected,
    required this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.saffronText : AppColors.ink;

    return Material(
      color: Colors.transparent,
      child: InkWell(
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
    );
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
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.brightOrange,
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
    required this.icon,
    required this.label,
    this.hint,
    this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? AppColors.maroon;
    return Material(
      color: Colors.transparent,
      child: InkWell(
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
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.inkFaint,
                        ),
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
    );
  }
}

class _HelpContents extends StatelessWidget {
  const _HelpContents();

  static const _faqCount = 4;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _CardDivider(),
        const SizedBox(height: 8),
        for (var i = 1; i <= _faqCount; i++) ...[
          if (i > 1)
            Divider(
              height: 20,
              color: AppColors.ink.withValues(
                alpha: AppColors.isDark ? 0.16 : 0.1,
              ),
            ),
          _FaqItem(
            questionKey: 'settings_faq_q$i',
            answerKey: 'settings_faq_a$i',
          ),
        ],
        const SizedBox(height: 12),
        _ActionButton(
          icon: Icons.mail_outline_rounded,
          label: 'settings_feedback'.tr,
          hint: 'settings_feedback_hint'.tr,
          onPressed: _sendFeedback,
        ),
      ],
    );
  }
}

/// One expandable FAQ row: tap the question to reveal the answer. Styled by
/// hand rather than a default [ExpansionTile] so it carries the app's own
/// colours instead of Material's default dividers and ripple.
class _FaqItem extends StatefulWidget {
  final String questionKey;
  final String answerKey;

  const _FaqItem({required this.questionKey, required this.answerKey});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.questionKey.tr,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: AppColors.saffronDeep,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(bottom: 8, right: 28),
            child: Text(
              widget.answerKey.tr,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
            ),
          ),
          crossFadeState: _open
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 180),
        ),
      ],
    );
  }
}
