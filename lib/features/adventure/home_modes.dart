import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../utils/request_accepted_haptic.dart';
import '../../widgets/glass_nav_cluster.dart';
import '../../widgets/spring_press_feedback.dart';
import 'liquid_mode_switch.dart';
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
        ? Stack(
            fit: StackFit.expand,
            children: [
              // The world already paints its own moon above the hills.
              Positioned.fill(
                top: Theme.of(context).brightness == Brightness.dark
                    ? -MediaQuery.sizeOf(context).longestSide * .10
                    : 0,
                child: RepaintBoundary(
                  child: Image.asset(
                    'assets/adventure/world/garden${Theme.of(context).brightness == Brightness.dark ? 'Moon' : 'Sun'}.webp',
                    fit: BoxFit.cover,
                    cacheWidth: 1254,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: .55),
                        Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: .78),
                        Colors.transparent,
                      ],
                      stops: const [0, .22, .47],
                    ),
                  ),
                ),
              ),
              ListView(
                key: const ValueKey('world_scroll'),
                padding: EdgeInsets.only(
                  top: 77 + MediaQuery.paddingOf(context).top,
                  bottom:
                      kGlassNavContentUnderlapPadding +
                      GlassNavCluster.bottomSystemClearance(context),
                ),
                children: [
                  if (MediaQuery.sizeOf(context).width >= 620 &&
                      MediaQuery.sizeOf(context).height < 500 &&
                      MediaQuery.textScalerOf(context).scale(16) <= 19)
                    const AdventureWorld(
                      leading: Padding(
                        padding: EdgeInsets.only(left: 12),
                        child: ModeSwitch(),
                      ),
                    )
                  else ...const [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: ModeSwitch(),
                    ),
                    AdventureWorld(),
                  ],
                ],
              ),
            ],
          )
        : widget.read,
  );
}

class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key});
  @override
  Widget build(BuildContext context) {
    final host = context.findAncestorStateOfType<_HomeModesState>()!;
    return LiquidGlassModeSwitch(
      isPlay: host.play,
      onChanged: host.select,
      lensAnimation: host.lens,
    );
  }
}
