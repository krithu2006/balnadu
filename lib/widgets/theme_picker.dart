import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import 'glass.dart';
import 'jain_heritage.dart';
import 'spring_press_feedback.dart';
import 'theme_sample.dart';

class ThemePicker extends StatefulWidget {
  const ThemePicker({
    super.key,
    this.enablePressFeedback = false,
    this.enableHaptics = false,
  });
  final bool enablePressFeedback;
  final bool enableHaptics;

  @override
  State<ThemePicker> createState() => _ThemePickerState();
}

class _ThemePickerState extends State<ThemePicker> {
  final service = Get.find<AppThemeService>();
  final scroll = ScrollController();
  AppColorTheme? draft;
  ThemeSamplePage page = ThemeSamplePage.library;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void _select(AppColorTheme choice) {
    if (choice == (draft ?? service.colorTheme.value)) return;
    if (widget.enableHaptics) requestAcceptedSelectionHaptic();
    setState(() => draft = choice);
    if (scroll.hasClients && scroll.offset > 100) {
      if (MediaQuery.disableAnimationsOf(context) ||
          FocusManager.instance.highlightMode ==
              FocusHighlightMode.traditional) {
        scroll.jumpTo(0);
      } else {
        scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: const Cubic(.23, 1, .32, 1),
        );
      }
    }
  }

  Widget _press(Widget Function(WidgetStatesController?) build) =>
      widget.enablePressFeedback
      ? SpringPressFeedback.builder(builder: (_, states) => build(states))
      : build(null);

  @override
  Widget build(BuildContext context) => Obx(() {
    final active = service.colorTheme.value;
    final choice = draft ?? active;
    final p = choice.palette(false);
    final data = AppTheme.forLocale(Get.locale, p);
    final text = data.textTheme;
    final changed = choice != active;
    return Theme(
      data: data,
      child: FractionallySizedBox(
        heightFactor: (880 / MediaQuery.sizeOf(context).height).clamp(.72, .95),
        child: Material(
          color: p.background,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, box) {
                final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                final wide = box.maxWidth >= 680 && scale <= 1.3;
                final apply = _press(
                  (states) => FilledButton(
                    key: const ValueKey('theme_picker_done'),
                    statesController: states,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(90, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      backgroundColor: p.buttonFill,
                      foregroundColor: p.onButton,
                    ),
                    onPressed: () {
                      if (widget.enableHaptics) requestAcceptedLightHaptic();
                      if (changed) service.setColorTheme(choice);
                      Navigator.pop(context);
                    },
                    child: Text(
                      (changed ? 'theme_apply_action' : 'theme_picker_done').tr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                );
                final header = Row(
                  children: [
                    const SizedBox(width: 12),
                    if (wide || scale <= 1.15)
                      Expanded(
                        child: Text(
                          'settings_color_theme'.tr,
                          style: text.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: p.primaryText,
                          ),
                        ),
                      ),
                    if (!wide && scale > 1.15)
                      Expanded(child: apply)
                    else
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: apply,
                        ),
                      ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: p.primaryText),
                    ),
                  ],
                );
                final sample = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          choice.label,
                          style: text.headlineSmall?.copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: p.primaryText,
                          ),
                        ),
                        Text(
                          (changed
                                  ? 'theme_preview_label'
                                  : 'theme_applied_label')
                              .tr,
                          style: text.labelLarge?.copyWith(
                            color: p.primaryAccent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ThemeSample(
                      palette: p,
                      page: page,
                      onPage: (next) {
                        if (page == next) return;
                        if (widget.enableHaptics) {
                          requestAcceptedSelectionHaptic();
                        }
                        setState(() => page = next);
                      },
                    ),
                  ],
                );
                final gallery = LayoutBuilder(
                  builder: (context, limits) {
                    final count =
                        (limits.maxWidth / (136 * scale.clamp(1, 1.6)))
                            .floor()
                            .clamp(1, 4);
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final option in AppColorTheme.values)
                          SizedBox(
                            width: (limits.maxWidth - (count - 1) * 8) / count,
                            child: _press(
                              (states) => _Tile(
                                option: option,
                                selected: option == choice,
                                applied: option == active,
                                states: states,
                                onTap: () => _select(option),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
                return Stack(
                  children: [
                    Positioned.fill(
                      child: JainHeritage(HeritageFamily.garden, palette: p),
                    ),
                    Positioned.fill(
                      child: SingleChildScrollView(
                        controller: scroll,
                        key: const ValueKey('theme_gallery_scroll'),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          scale > 1.3 ? 58 + 28 * scale : 64 + 22 * scale,
                          16,
                          32,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (wide)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(flex: 11, child: sample),
                                  const SizedBox(width: 16),
                                  Expanded(flex: 10, child: gallery),
                                ],
                              )
                            else ...[
                              sample,
                              const SizedBox(height: 16),
                              gallery,
                            ],
                            const SizedBox(height: 16),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.wb_twilight_rounded,
                                color: p.primaryAccent,
                              ),
                              title: Text('living_world'.tr),
                              subtitle: Text('living_world_info'.tr),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 14,
                      right: 14,
                      child: LiquidNavigationGlass(
                        foregroundProtection: .54,
                        padding: const EdgeInsets.all(4),
                        borderRadius: BorderRadius.circular(32),
                        child: header,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  });
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.option,
    required this.selected,
    required this.applied,
    required this.states,
    required this.onTap,
  });
  final AppColorTheme option;
  final bool selected, applied;
  final WidgetStatesController? states;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = option.palette(false);
    final text = Theme.of(context).textTheme;
    return Semantics(
      key: ValueKey('color_theme_${option.name}'),
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      onTap: onTap,
      label: [
        option.label,
        option.moodKey.tr,
        if (applied) 'theme_applied_label'.tr,
      ].join(', '),
      child: ExcludeSemantics(
        child: Material(
          key: ValueKey('theme_preview_${option.name}'),
          color: p.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
            side: BorderSide(
              width: selected ? 2 : 1,
              color: selected
                  ? p.primaryAccent
                  : p.primaryAccent.withValues(alpha: .32),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            statesController: states,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (final color in [
                        p.primaryAccent,
                        p.secondaryAccent,
                        p.highlight,
                      ])
                        Container(
                          width: 17,
                          height: 17,
                          margin: const EdgeInsets.only(right: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                          ),
                        ),
                      const Spacer(),
                      Icon(
                        selected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 21,
                        color: p.primaryAccent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    option.label,
                    style: text.titleSmall?.copyWith(
                      color: p.primaryText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    option.moodKey.tr,
                    style: text.bodySmall?.copyWith(color: p.secondaryText),
                  ),
                  Visibility(
                    visible: applied,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Container(
                      key: applied
                          ? const ValueKey('theme_selected_badge')
                          : null,
                      margin: const EdgeInsets.only(top: 5),
                      decoration: BoxDecoration(
                        color: p.buttonFill,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      child: Text(
                        'theme_applied_label'.tr,
                        style: text.labelSmall?.copyWith(color: p.onButton),
                      ),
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
