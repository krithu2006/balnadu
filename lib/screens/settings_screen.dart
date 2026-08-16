import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final languageService = Get.find<LanguageService>();
    final settings = Get.find<SettingsService>();
    final progress = Get.find<ProgressService>();
    final theme = Get.find<AppThemeService>();

    return Obx(() {
      final locale = languageService.currentLocale.value;
      final themeMode = theme.mode.value;
      theme.isDark.value; // repaint this screen when the palette flips
      final textSize = settings.textSize.value;
      final audioOn = settings.audioNarrationEnabled.value;
      final autoplayOn = settings.autoplayNarration.value;
      final musicOn = settings.backgroundMusicEnabled.value;

      return Scaffold(
        appBar: AppBar(title: Text('settings_title'.tr)),
        backgroundColor: AppColors.cream,
        body: SafeArea(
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
                child: Row(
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
                      onChanged: audioOn ? settings.setAutoplayNarration : null,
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
                titleKey: null,
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _confirmReset(context, progress),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.clay,
                      side: BorderSide(color: AppColors.clay),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: Text('settings_reset_progress'.tr),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _AboutSection(),
            ],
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
            titleKey!.tr,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.inkFaint,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.creamCard,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow.withValues(
                  alpha: AppColors.isDark ? 0.35 : 0.08,
                ),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: child,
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
      children: [
        Icon(
          icon,
          color: disabled
              ? AppColors.ink.withValues(alpha: 0.3)
              : AppColors.saffronDeep,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            labelKey.tr,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: disabled ? AppColors.ink.withValues(alpha: 0.4) : null,
            ),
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

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          Text(
            'Thirtu Jain Stories',
            style: Theme.of(context).textTheme.titleMedium,
          ),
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
    );
  }
}
