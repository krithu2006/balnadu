import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../data/learning_games.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/spring_press_feedback.dart';

/// Phase 10B visual prototype for the Read / Play mode toggle.
///
/// Designed for Codex integration into `home_modes.dart` so the switch sits
/// cleanly below the golden BALNADU wordmark with genuine backdrop blur,
/// specular edges, and a smoothly refracting sliding selection lens.
///
/// Accepts an optional external [lensAnimation] so `_HomeModesState` can drive
/// the sliding lens across Read/Play subtree mounts, and preserves the existing
/// `mode_read` / `mode_play` keys.
class LiquidGlassModeSwitch extends StatefulWidget {
  const LiquidGlassModeSwitch({
    super.key,
    required this.isPlay,
    required this.onChanged,
    this.lensAnimation,
    this.bottomPadding = 14,
  });

  final bool isPlay;
  final ValueChanged<bool> onChanged;
  final Animation<double>? lensAnimation;
  final double bottomPadding;

  @override
  State<LiquidGlassModeSwitch> createState() => _LiquidGlassModeSwitchState();
}

class _LiquidGlassModeSwitchState extends State<LiquidGlassModeSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lens = AnimationController(
    vsync: this,
    value: widget.isPlay ? 1.0 : 0.0,
  );

  Animation<double> get _effectiveLens => widget.lensAnimation ?? _lens;

  @override
  void didUpdateWidget(covariant LiquidGlassModeSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lensAnimation == null && oldWidget.isPlay != widget.isPlay) {
      final end = widget.isPlay ? 1.0 : 0.0;
      if (MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.accessibleNavigationOf(context)) {
        _lens.value = end;
      } else {
        _lens.animateWith(
          SpringSimulation(
            SpringPressFeedback.releaseSpring,
            _lens.value,
            end,
            _lens.velocity,
            tolerance: const Tolerance(distance: 0.001, velocity: 0.01),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _lens.dispose();
    super.dispose();
  }

  void _select(bool value) {
    if (value == widget.isPlay) return;
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final roomy = MediaQuery.textScalerOf(context).scale(16) > 21;
    final shellFill = dark
        ? AppColors.creamCard.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.36);
    final rimColor = dark
        ? AppColors.glassSpecular.withValues(alpha: 0.28)
        : Colors.white.withValues(alpha: 0.78);
    final labelShadows = LiquidNavigationGlass.foregroundShadows(context);

    return Padding(
      padding: EdgeInsets.only(bottom: widget.bottomPadding),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: roomy ? 480 : 264),
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(32),
            padding: const EdgeInsets.all(3.5),
            fill: shellFill,
            border: Border.all(color: rimColor, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.22 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _effectiveLens,
                    builder: (context, child) => Align(
                      alignment: Alignment(_effectiveLens.value * 2 - 1, 0),
                      child: child,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 0.5,
                      heightFactor: 1.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: dark
                                ? [
                                    AppColors.gold.withValues(alpha: 0.34),
                                    AppColors.saffron.withValues(alpha: 0.16),
                                  ]
                                : [
                                    Colors.white.withValues(alpha: 0.62),
                                    AppColors.gold.withValues(alpha: 0.28),
                                  ],
                          ),
                          border: Border.all(
                            color: dark
                                ? AppColors.gold.withValues(alpha: 0.56)
                                : Colors.white.withValues(alpha: 0.88),
                            width: 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.gold.withValues(
                                alpha: dark ? 0.18 : 0.22,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final playOption in [false, true])
                      Expanded(
                        child: Semantics(
                          selected: widget.isPlay == playOption,
                          button: true,
                          child: TextButton(
                            key: ValueKey(
                              playOption ? 'mode_play' : 'mode_read',
                            ),
                            onPressed: () => _select(playOption),
                            style: TextButton.styleFrom(
                              enableFeedback: false,
                              foregroundColor: AppColors.ink,
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              children: [
                                Icon(
                                  playOption
                                      ? Icons.sports_esports_rounded
                                      : Icons.menu_book_rounded,
                                  size: 20,
                                  color: widget.isPlay == playOption
                                      ? (dark
                                            ? AppColors.ink
                                            : AppColors.saffronText)
                                      : AppColors.inkSoft,
                                  shadows: labelShadows,
                                ),
                                Text(
                                  playOption
                                      ? gameCopy(('Play', 'ಆಡಿ', 'खेलें'))
                                      : 'read'.tr,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    color: widget.isPlay == playOption
                                        ? AppColors.ink
                                        : AppColors.inkSoft,
                                    fontWeight: widget.isPlay == playOption
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    shadows: labelShadows,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
  }
}
