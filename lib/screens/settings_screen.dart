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
import '../widgets/responsive_layout.dart';
import 'story_reader_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
      final textSize = settings.textSize.value;
      final lineSpacing = settings.lineSpacing.value;
      final dyslexiaFont = settings.dyslexiaFriendlyFont.value;
      final audioOn = settings.audioNarrationEnabled.value;
      final autoplayOn = settings.autoplayNarration.value;
      final musicOn = settings.backgroundMusicEnabled.value;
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
        appBar: glassAppBar(title: Text('settings_title'.tr)),
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: ResponsiveContent(
            maxWidth: 760,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _Section(
                  titleKey: 'settings_language',
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final l in LanguageService.supported)
                        _ChoiceButton(
                          label: LanguageService.labels[l.languageCode]!,
                          selected: l.languageCode == locale.languageCode,
                          onTap: () => languageService.setLanguage(l),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _Section(
                  titleKey: 'settings_appearance',
                  child: Row(
                    children: [
                      for (final option in AppThemeMode.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _ChoiceButton(
                              label: _themeModeLabel(option),
                              icon: _themeModeIcon(option),
                              selected: option == themeMode,
                              onTap: () => theme.setMode(option),
                              fullWidth: true,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _Section(
                  titleKey: 'settings_text_size',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          for (final size in ReaderTextSize.values)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _ChoiceButton(
                                  label: _textSizeLabel(size),
                                  selected: size == textSize,
                                  onTap: () => settings.setTextSize(size),
                                  fullWidth: true,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'settings_line_spacing'.tr,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: AppColors.inkSoft,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final spacing in LineSpacing.values)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _ChoiceButton(
                                  label: _lineSpacingLabel(spacing),
                                  selected: spacing == lineSpacing,
                                  onTap: () => settings.setLineSpacing(spacing),
                                  fullWidth: true,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _SwitchRow(
                        icon: Icons.accessibility_new_rounded,
                        labelKey: 'settings_dyslexia_font',
                        subtitleKey: 'settings_dyslexia_font_hint',
                        value: dyslexiaFont,
                        onChanged: settings.setDyslexiaFriendlyFont,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'settings_reading_preview_label'.tr,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: AppColors.inkSoft,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.saffron.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'settings_reading_preview_text'.tr,
                          style: AppFonts.body(
                            locale,
                            dyslexic: dyslexiaFont,
                            base: TextStyle(
                              fontSize: textSize.bodySize,
                              height: lineSpacing.heightMultiplier,
                              fontWeight: FontWeight.w500,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _Section(
                  titleKey: null,
                  child: Column(
                    children: [
                      _SwitchRow(
                        icon: Icons.record_voice_over_rounded,
                        labelKey: 'settings_audio_narration',
                        value: audioOn,
                        onChanged: settings.setAudioNarrationEnabled,
                      ),
                      const Divider(height: 24),
                      _SwitchRow(
                        icon: Icons.auto_awesome_motion_rounded,
                        labelKey: 'settings_autoplay',
                        value: autoplayOn,
                        onChanged: audioOn
                            ? settings.setAutoplayNarration
                            : null,
                      ),
                      const Divider(height: 24),
                      _SwitchRow(
                        icon: Icons.music_note_rounded,
                        labelKey: 'settings_background_music',
                        value: musicOn,
                        onChanged: settings.setBackgroundMusicEnabled,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _Section(
                  titleKey: 'settings_narration_settings',
                  child: _NarrationSettingsControls(
                    locale: locale,
                    gender: narrationGender,
                    speechRate: narrationRate,
                    pitch: narrationPitch,
                    settings: settings,
                  ),
                ),
                const SizedBox(height: 18),
                _Section(
                  titleKey: 'settings_notifications',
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
                const SizedBox(height: 18),
                _Section(
                  titleKey: 'settings_data_management',
                  child: Column(
                    children: [
                      _ActionButton(
                        icon: Icons.cleaning_services_rounded,
                        label: 'settings_clear_cache'.tr,
                        hint: 'settings_clear_cache_hint'.tr,
                        onPressed: () => _clearCache(context),
                      ),
                      const SizedBox(height: 12),
                      _ActionButton(
                        icon: Icons.file_download_outlined,
                        label: 'settings_export_data'.tr,
                        hint: 'settings_export_data_hint'.tr,
                        onPressed: () => _exportData(progress),
                      ),
                      const SizedBox(height: 12),
                      _ActionButton(
                        icon: Icons.restart_alt_rounded,
                        label: 'settings_reset_progress'.tr,
                        color: AppColors.clay,
                        onPressed: () => _confirmReset(context, progress),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _AboutAndHelpSection(),
              ],
            ),
          ),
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

  IconData _themeModeIcon(AppThemeMode mode) => switch (mode) {
    AppThemeMode.light => Icons.light_mode_rounded,
    AppThemeMode.dark => Icons.dark_mode_rounded,
    AppThemeMode.system => Icons.brightness_auto_rounded,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SwitchRow(
          icon: Icons.notifications_active_rounded,
          labelKey: 'settings_daily_reminder',
          value: dailyReminderOn,
          onChanged: (value) => unawaited(_toggleDaily(context, value)),
        ),
        if (dailyReminderOn) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => unawaited(_changeDailyTime(context)),
              icon: const Icon(Icons.schedule_rounded, size: 18),
              label: Text(
                '${'settings_daily_reminder_time'.tr}: '
                '${MaterialLocalizations.of(context).formatTimeOfDay(reminderTime)}',
              ),
            ),
          ),
        ],
        const Divider(height: 24),
        _SwitchRow(
          icon: Icons.local_fire_department_outlined,
          labelKey: 'settings_streak_risk_warning',
          value: streakWarningOn,
          onChanged: (value) => unawaited(_toggleStreak(value)),
        ),
        const Divider(height: 24),
        _SwitchRow(
          icon: Icons.emoji_events_outlined,
          labelKey: 'settings_badge_notifications',
          value: badgeNotificationsOn,
          onChanged: (value) => unawaited(_toggleBadges(value)),
        ),
        const Divider(height: 24),
        _SwitchRow(
          icon: Icons.auto_stories_outlined,
          labelKey: 'settings_new_story_notifications',
          value: newStoryNotificationsOn,
          onChanged: (value) => unawaited(_toggleNewStories(value)),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 15,
              color: AppColors.inkFaint,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'settings_notifications_hint'.tr,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.inkFaint),
              ),
            ),
          ],
        ),
      ],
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
        Map<String, String>? voice;
        for (var attempt = 1; attempt <= 3 && voice == null; attempt++) {
          final rawVoices = await _previewTts.getVoices.timeout(
            const Duration(milliseconds: 900),
          );
          if (rawVoices is Iterable) {
            voice = ReaderController.preferredVoiceFor(
              rawVoices,
              locale,
              genderPreference: widget.gender,
            );
          }
          if (voice == null && attempt < 3) {
            await Future<void>.delayed(const Duration(milliseconds: 250));
          }
        }
        if (voice != null) {
          final result = await _previewTts.setVoice(voice);
          selectedVoice = kIsWeb
              ? result == null || result == 1
              : result == 1 || result == true;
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
    NarrationVoiceGender.systemDefault => 'settings_voice_default'.tr,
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

class _Section extends StatelessWidget {
  final String? titleKey;
  final Widget child;

  const _Section({required this.titleKey, required this.child});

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
                color: AppColors.maroon,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        GlassSurface(
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.all(16),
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
  final IconData? icon;

  const _ChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.fullWidth = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.ink;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: fullWidth ? double.infinity : null,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            // primaryFill rather than brightOrange: this pill carries white
            // text, and brightOrange is too light behind it to hit contrast.
            color: selected ? AppColors.primaryFill : AppColors.cream,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColors.primaryFill
                  : AppColors.saffron.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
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
  final String? subtitleKey;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _SwitchRow({
    required this.icon,
    required this.labelKey,
    this.subtitleKey,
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
              if (subtitleKey != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitleKey!.tr,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.inkFaint),
                ),
              ],
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.saffronDeep,
        ),
      ],
    );
  }
}

/// Full-width outlined action row used in Data Management: an icon, a label,
/// an optional one-line hint underneath, and a tap target for the whole row.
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
        borderRadius: BorderRadius.circular(18),
        onTap: onPressed,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: fg.withValues(alpha: 0.45)),
          ),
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
                        color: fg,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutAndHelpSection extends StatelessWidget {
  const _AboutAndHelpSection();

  static const _faqCount = 4;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Column(
            children: [
              Text('Balnadu', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                '${'settings_version'.tr} 1.0.0',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 6),
              Text(
                'settings_credits'.tr,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.inkFaint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _Section(
          titleKey: 'settings_help_title',
          child: Column(
            children: [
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
              const SizedBox(height: 14),
              _ActionButton(
                icon: Icons.mail_outline_rounded,
                label: 'settings_feedback'.tr,
                hint: 'settings_feedback_hint'.tr,
                onPressed: _sendFeedback,
              ),
            ],
          ),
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
