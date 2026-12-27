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
      child: ClearNavigation(
        child: FractionallySizedBox(
          heightFactor:
              ((MediaQuery.sizeOf(context).width >= 640 ? 610 : 790) /
                      MediaQuery.sizeOf(context).height)
                  .clamp(.48, .96),
          child: Material(
            color: p.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, box) {
                  final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                  final wide = box.maxWidth >= 640 && scale <= 1.35;
                  final short = box.maxHeight < 460;
                  final compact = box.maxWidth / scale < 310;
                  final shadows = LiquidNavigationGlass.foregroundShadows(
                    context,
                  );
                  final action =
                      (changed ? 'theme_apply_action' : 'theme_picker_done').tr;
                  final header = LiquidNavigationGlass(
                    borderRadius: BorderRadius.circular(28),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).closeButtonTooltip,
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.close_rounded,
                            color: p.primaryText,
                            shadows: shadows,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            (compact
                                    ? 'theme_compact_title'
                                    : 'settings_color_theme')
                                .tr,
                            style: text.titleMedium?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: p.primaryText,
                              shadows: shadows,
                            ),
                          ),
                        ),
                        if (compact || short)
                          IconButton(
                            tooltip: 'theme_preview_label'.tr,
                            onPressed: () => scroll.jumpTo(0),
                            icon: Icon(
                              Icons.visibility_outlined,
                              color: p.primaryText,
                              shadows: shadows,
                            ),
                          ),
                        _press(
                          (states) => Tooltip(
                            message: action,
                            child: TextButton(
                              key: const ValueKey('theme_picker_done'),
                              statesController: states,
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: EdgeInsets.symmetric(
                                  horizontal: compact ? 0 : 12,
                                ),
                                backgroundColor: changed
                                    ? p.buttonFill
                                    : Colors.transparent,
                                foregroundColor: changed
                                    ? p.onButton
                                    : p.primaryAccent,
                              ),
                              onPressed: () {
                                if (widget.enableHaptics) {
                                  requestAcceptedLightHaptic();
                                }
                                if (changed) service.setColorTheme(choice);
                                Navigator.pop(context);
                              },
                              child: compact
                                  ? Icon(
                                      Icons.check_rounded,
                                      semanticLabel: action,
                                      shadows: changed ? null : shadows,
                                    )
                                  : Text(
                                      action,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        shadows: changed ? null : shadows,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  final sample = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            choice.label,
                            style: text.headlineSmall?.copyWith(
                              fontSize: short ? 18 : 22,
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
                      const SizedBox(height: 6),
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
                          (limits.maxWidth / (138 * scale.clamp(1, 1.55)))
                              .floor()
                              .clamp(1, 4);
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in AppColorTheme.values)
                            SizedBox(
                              width:
                                  (limits.maxWidth - (count - 1) * 8) / count,
                              child: _press(
                                (states) => _Tile(
                                  short: short && wide,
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
                            14,
                            short ? 64 : 74,
                            14,
                            28,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (wide)
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: sample),
                                    const SizedBox(width: 16),
                                    Expanded(child: gallery),
                                  ],
                                )
                              else ...[
                                sample,
                                const SizedBox(height: 14),
                                gallery,
                              ],
                              const SizedBox(height: 12),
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
                        top: short ? 4 : 9,
                        left: 12,
                        right: 12,
                        child: header,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  });
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.short,
    required this.option,
    required this.selected,
    required this.applied,
    required this.states,
    required this.onTap,
  });
  final AppColorTheme option;
  final bool selected, applied, short;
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
          color: Colors.transparent,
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
          child: OpticalGlass(
            lens: Lens.card,
            color: p.background,
            radius: BorderRadius.circular(19),
            press: SpringPressFeedback.animationOf(context),
            child: InkWell(
              statesController: states,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: 48, child: GranthaDivider(palette: p)),
                        const Spacer(),
                        if (applied)
                          Container(
                            key: const ValueKey('theme_selected_badge'),
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: p.buttonFill,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.push_pin_rounded,
                              color: p.onButton,
                              size: 13,
                            ),
                          ),
                        const SizedBox(width: 4),
                        Icon(
                          selected
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 20,
                          color: p.primaryAccent,
                        ),
                      ],
                    ),
                    Text(
                      option.label,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: p.primaryText,
                      ),
                    ),
                    if (!short)
                      Text(
                        applied && !selected
                            ? 'theme_applied_label'.tr
                            : option.moodKey.tr,
                        style: text.bodySmall?.copyWith(color: p.secondaryText),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
