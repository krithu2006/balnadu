import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/theme_service.dart';
import '../theme/app_theme.dart';

/// Theme selection applies immediately; preview brightness is local to the
/// gallery and never writes the child's Light / Dark / System preference.
class ThemePicker extends StatefulWidget {
  const ThemePicker({super.key});

  @override
  State<ThemePicker> createState() => _ThemePickerState();
}

class _ThemePickerState extends State<ThemePicker> {
  late bool _previewDark = Get.find<AppThemeService>().isDark.value;

  @override
  Widget build(BuildContext context) {
    final service = Get.find<AppThemeService>();
    return Obx(() {
      final active = service.colorTheme.value;
      final palette = service.activePalette;
      return Theme(
        data: AppTheme.forLocale(Get.locale, palette),
        child: SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .9,
            width: 760,
            child: Material(
              color: palette.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.secondaryText.withValues(alpha: .3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        key: const ValueKey('theme_gallery_scroll'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'theme_picker_title'.tr,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: palette.primaryText,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'theme_preview_hint'.tr,
                              style: TextStyle(color: palette.secondaryText),
                            ),
                            const SizedBox(height: 12),
                            SegmentedButton<bool>(
                              segments: [
                                ButtonSegment(
                                  value: false,
                                  icon: const Icon(Icons.light_mode_outlined),
                                  label: Text('theme_light'.tr),
                                ),
                                ButtonSegment(
                                  value: true,
                                  icon: const Icon(Icons.dark_mode_outlined),
                                  label: Text('theme_dark'.tr),
                                ),
                              ],
                              selected: {_previewDark},
                              onSelectionChanged: (value) =>
                                  setState(() => _previewDark = value.single),
                              showSelectedIcon: false,
                              style: ButtonStyle(
                                backgroundColor:
                                    WidgetStateProperty.resolveWith(
                                      (states) =>
                                          states.contains(WidgetState.selected)
                                          ? palette.buttonFill
                                          : palette.background,
                                    ),
                                foregroundColor:
                                    WidgetStateProperty.resolveWith(
                                      (states) =>
                                          states.contains(WidgetState.selected)
                                          ? palette.onButton
                                          : palette.primaryText,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final columns =
                                    constraints.maxWidth >= 560 &&
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(16) <=
                                            21
                                    ? 2
                                    : 1;
                                final width =
                                    (constraints.maxWidth -
                                        (columns - 1) * 16) /
                                    columns;
                                return Wrap(
                                  spacing: 16,
                                  runSpacing: 16,
                                  children: [
                                    for (final option in AppColorTheme.values)
                                      SizedBox(
                                        width: width,
                                        child: _ThemePreview(
                                          option: option,
                                          palette: option.palette(_previewDark),
                                          selected: active == option,
                                          onTap: () =>
                                              service.setColorTheme(option),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      key: const ValueKey('theme_picker_done'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('theme_picker_done'.tr),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview({
    required this.option,
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  final AppColorTheme option;
  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Semantics(
      key: ValueKey('color_theme_${option.name}'),
      label: '${option.label}, ${option.moodKey.tr}',
      selected: selected,
      button: true,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          key: ValueKey('theme_preview_${option.name}'),
          color: p.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: selected
                  ? p.primaryAccent
                  : p.secondaryText.withValues(alpha: .3),
              width: selected ? 3 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            excludeFromSemantics: true,
            splashColor: p.primaryAccent.withValues(alpha: .12),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          option.label,
                          style: text.titleMedium?.copyWith(
                            color: p.primaryText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: selected ? p.primaryAccent : p.secondaryText,
                        size: 26,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        option.moodKey.tr,
                        style: text.bodyMedium?.copyWith(
                          color: p.secondaryText,
                        ),
                      ),
                      if (selected)
                        Container(
                          key: const ValueKey('theme_selected_badge'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: p.buttonFill,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'theme_selected'.tr,
                            style: text.labelSmall?.copyWith(color: p.onButton),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: p.secondaryText.withValues(alpha: .18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: p.softGreenTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.auto_stories_rounded,
                              color: p.secondaryAccent,
                              size: 24,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'theme_preview_story'.tr,
                          style: text.titleMedium?.copyWith(
                            color: p.primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'theme_preview_description'.tr,
                          style: text.bodyMedium?.copyWith(
                            color: p.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 14),
                        // A visual sample, not a second interactive control.
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: p.buttonFill,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'read'.tr,
                            textAlign: TextAlign.center,
                            style: text.labelLarge?.copyWith(color: p.onButton),
                          ),
                        ),
                        const SizedBox(height: 14),
                        LinearProgressIndicator(
                          value: .6,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(6),
                          color: p.highlight,
                          backgroundColor: p.goldTint,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
