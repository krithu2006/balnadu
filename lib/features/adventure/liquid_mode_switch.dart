import '../../widgets/glass_gesture.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../data/learning_games.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/glass_nav_cluster.dart';
import '../../widgets/spring_press_feedback.dart';

/// Only the lens listens to pointer progress. Content commits once on release.
class LiquidGlassModeSwitch extends StatefulWidget {
  const LiquidGlassModeSwitch({
    super.key,
    required this.isPlay,
    required this.onChanged,
    this.night = false,
  });
  final bool isPlay, night;
  final ValueChanged<bool> onChanged;
  @override
  State<LiquidGlassModeSwitch> createState() => _SwitchState();
}

class _SwitchState extends State<LiquidGlassModeSwitch>
    with TickerProviderStateMixin {
  late final lens = AnimationController(
    vsync: this,
    value: widget.isPlay ? 1 : 0,
  );
  late final strain = GlassGesture(this);
  int? pointer;
  void finish(PointerEvent e) {
    if (e.pointer != pointer) return;
    pointer = null;
    strain.release(e);
  }

  double? start;
  double origin = 0;
  bool get reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  void settle(bool play, [double velocity = 0]) {
    final end = play ? 1.0 : 0.0;
    if (reduced) {
      lens.value = end;
      return;
    }
    lens.animateWith(
      SpringSimulation(
        SpringPressFeedback.releaseSpring,
        lens.value,
        end,
        velocity,
        snapToEnd: true,
      ),
    );
  }

  void commit(bool play, [double velocity = 0]) {
    start = null;
    settle(play, velocity);
    if (widget.isPlay != play) widget.onChanged(play);
  }

  @override
  void didUpdateWidget(LiquidGlassModeSwitch old) {
    super.didUpdateWidget(old);
    if (old.isPlay != widget.isPlay && !lens.isAnimating && start == null) {
      lens.value = widget.isPlay ? 1 : 0;
    }
  }

  @override
  void dispose() {
    strain.dispose();
    lens.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = widget.night;
    const rim = Colors.white;
    final ink = night ? Colors.white : AppColors.ink;
    final compact = MediaQuery.textScalerOf(context).scale(13) > 16;
    return SizedBox(
      height: 48,
      child: GlassSurface(
        lens: Lens.navigation,
        fill: night
            ? const Color(0x55122640)
            : GlassNavCluster.frostedFill(context),
        blurSigma: GlassNavCluster.frostedBlur,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: rim.withValues(alpha: .30), width: .7),
        boxShadow: const [],
        child: LayoutBuilder(
          builder: (context, box) {
            final travel = box.maxWidth / 2;
            return Listener(
              onPointerDown: (e) {
                if (!reduced && pointer == null) {
                  pointer = e.pointer;
                  strain.sample(e, context.size!);
                }
              },
              onPointerMove: (e) {
                if (e.pointer == pointer) strain.sample(e, context.size!);
              },
              onPointerUp: finish,
              onPointerCancel: finish,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                dragStartBehavior: DragStartBehavior.down,
                onHorizontalDragStart: (d) {
                  lens.stop();
                  start = d.globalPosition.dx;
                  origin = lens.value;
                },
                onHorizontalDragUpdate: (d) {
                  if (start != null) {
                    lens.value =
                        (origin + (d.globalPosition.dx - start!) / travel)
                            .clamp(0, 1);
                  }
                },
                onHorizontalDragCancel: () {
                  if (start != null) {
                    start = null;
                    settle(widget.isPlay);
                  }
                },
                onHorizontalDragEnd: (d) {
                  if (start == null) return;
                  final speed = d.primaryVelocity ?? 0;
                  final distance = (lens.value - origin).abs() * travel;
                  final flick = speed.abs() >= 650 && distance >= 10;
                  commit(
                    flick
                        ? speed > 0
                        : distance < 10
                        ? widget.isPlay
                        : lens.value >= .5,
                    speed / travel,
                  );
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 3,
                      ),
                      child: AnimatedBuilder(
                        animation: Listenable.merge([lens, strain.changes]),
                        builder: (_, child) => Align(
                          alignment: Alignment(2 * lens.value - 1, 0),
                          child: Transform.scale(
                            scaleX: 1 + .055 * strain.x.value.abs(),
                            scaleY: 1 - .065 * strain.x.value.abs(),
                            child: child,
                          ),
                        ),
                        child: SizedBox(
                          width: travel - 6,
                          height: 40,
                          child: DecoratedBox(
                            key: const ValueKey('mode_lens'),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              color: (night ? Colors.white : AppColors.gold)
                                  .withValues(alpha: night ? .17 : .16),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  rim.withValues(alpha: .30),
                                  (night ? rim : AppColors.gold).withValues(
                                    alpha: night ? .12 : .18,
                                  ),
                                  (night ? rim : AppColors.gold).withValues(
                                    alpha: night ? .16 : .09,
                                  ),
                                ],
                              ),
                              border: Border.all(
                                color: rim.withValues(alpha: .58),
                                width: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final play in [false, true])
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final label = play
                                    ? gameCopy(('Play', 'ಆಡಿ', 'खेलें'))
                                    : 'read'.tr;
                                final selected = play == widget.isPlay;
                                final icon = Icon(
                                  play
                                      ? Icons.sports_esports_rounded
                                      : Icons.menu_book_rounded,
                                  size: compact ? 22 : 16,
                                  color: selected
                                      ? (night
                                            ? const Color(0xffffdf91)
                                            : AppColors.saffronText)
                                      : ink,
                                );
                                final style = Theme.of(context)
                                    .textTheme
                                    .labelLarge!
                                    .copyWith(
                                      color: ink,
                                      fontSize: 13,
                                      fontWeight: selected
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                    );
                                final measure = TextPainter(
                                  text: TextSpan(text: label, style: style),
                                  textDirection: TextDirection.ltr,
                                  textScaler: MediaQuery.textScalerOf(context),
                                )..layout();
                                final hide =
                                    compact || measure.width + 26 > travel;
                                measure.dispose();
                                return Semantics(
                                  selected: selected,
                                  label: label,
                                  button: true,
                                  inMutuallyExclusiveGroup: true,
                                  onTap: () => commit(play),
                                  child: ExcludeSemantics(
                                    child: Tooltip(
                                      message: label,
                                      child: TextButton(
                                        key: ValueKey(
                                          play ? 'mode_play' : 'mode_read',
                                        ),
                                        onPressed: () => commit(play),
                                        style: TextButton.styleFrom(
                                          enableFeedback: false,
                                          padding: EdgeInsets.zero,
                                          minimumSize: const Size(48, 48),
                                          overlayColor: Colors.transparent,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            icon,
                                            if (!hide) ...[
                                              const SizedBox(width: 4),
                                              Text(label, style: style),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
