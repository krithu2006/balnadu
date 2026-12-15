import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:get/get.dart';

import '../../data/learning_games.dart';
import '../../theme/app_theme.dart';
import '../../utils/request_accepted_haptic.dart';
import '../../widgets/glass.dart';
import '../../widgets/glass_nav_cluster.dart';
import '../../widgets/spring_press_feedback.dart';
import 'world.dart';
export 'access.dart';

class HomeModes extends StatefulWidget {
  const HomeModes({super.key, required this.read});
  final Widget read;
  @override
  State<HomeModes> createState() => _HomeModesState();
}

class _HomeModesState extends State<HomeModes>
    with SingleTickerProviderStateMixin {
  late final lens = AnimationController(vsync: this);
  bool play = false;
  void select(bool value) {
    if (value == play) return;
    requestAcceptedLightHaptic();
    setState(() => play = value);
    final end = play ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      lens.value = end;
    } else {
      lens.animateWith(
        SpringSimulation(
          SpringPressFeedback.releaseSpring,
          lens.value,
          end,
          lens.velocity,
        ),
      );
    }
  }

  @override
  void dispose() {
    lens.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: PageStorageKey((widget.key, play)),
    child: play
        ? Padding(
            padding: const EdgeInsets.only(top: 70),
            child: ListView(
              key: const ValueKey('world_scroll'),
              padding: EdgeInsets.only(
                top: 7,
                bottom:
                    kGlassNavContentUnderlapPadding +
                    GlassNavCluster.bottomSystemClearance(context),
              ),
              children: const [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: ModeSwitch(),
                ),
                AdventureWorld(),
              ],
            ),
          )
        : widget.read,
  );
}

class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key});
  @override
  Widget build(BuildContext context) {
    final host = context.findAncestorStateOfType<_HomeModesState>()!;
    final roomy = MediaQuery.textScalerOf(context).scale(16) > 21;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: roomy ? 480 : 264),
          child: GlassSurface.chrome(
            borderRadius: BorderRadius.circular(32),
            padding: const EdgeInsets.all(3),
            fill: AppColors.creamCard.withValues(alpha: .31),
            border: Border.all(color: AppColors.gold.withValues(alpha: .48)),
            boxShadow: const [],
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: host.lens,
                    builder: (context, child) => Align(
                      alignment: Alignment(host.lens.value * 2 - 1, 0),
                      child: child,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: .5,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(
                            alpha: AppColors.isDark ? .24 : .36,
                          ),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: AppColors.glassSpecular.withValues(
                              alpha: .76,
                            ),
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
                        child: Semantics(
                          selected: host.play == play,
                          child: TextButton(
                            key: ValueKey(play ? 'mode_play' : 'mode_read'),
                            onPressed: () => host.select(play),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.ink,
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 4,
                              ),
                            ),
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 7,
                              children: [
                                Icon(
                                  play
                                      ? Icons.sports_esports_outlined
                                      : Icons.menu_book_rounded,
                                  size: 21,
                                ),
                                Text(
                                  play
                                      ? gameCopy(('Play', 'ಆಡಿ', 'खेलें'))
                                      : 'read'.tr,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: play == host.play
                                        ? FontWeight.w900
                                        : FontWeight.w600,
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
