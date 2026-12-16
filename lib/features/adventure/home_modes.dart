import 'package:flutter/material.dart';
import '../../widgets/home_scroll_under_header.dart';
import '../../utils/request_accepted_haptic.dart';
import '../../widgets/glass_nav_cluster.dart';
import 'liquid_mode_switch.dart';
import 'world_clock.dart';
import 'world.dart';
export 'access.dart';

class HomeModes extends StatefulWidget {
  const HomeModes({
    super.key,
    required this.read,
    required this.header,
    this.now = WorldClock.localTime,
  });
  final Widget read;
  final Widget Function(Widget, bool) header;
  final DateTime Function() now;
  @override
  State<HomeModes> createState() => _HomeModesState();
}

class _HomeModesState extends State<HomeModes> {
  bool play = false;
  late final clock = WorldClock(widget.now);
  bool current = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    current = ModalRoute.isCurrentOf(context) ?? true;
    clock.show(play && current);
  }

  void select(bool value) {
    if (play == value) return;
    requestAcceptedLightHaptic();
    clock.show(value && current);
    setState(() => play = value);
  }

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: clock,
    builder: (context, moon, _) {
      final night = play && moon;
      return HomeScrollUnderHeader(
        header: widget.header(
          LiquidGlassModeSwitch(isPlay: play, night: night, onChanged: select),
          night,
        ),
        scrollable: KeyedSubtree(
          key: PageStorageKey((widget.key, play)),
          child: play
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned.fill(
                      top: -MediaQuery.sizeOf(context).longestSide * .10,
                      child: RepaintBoundary(
                        child: Scenery(
                          night ? 'gardenMoon' : 'gardenSun',
                          width: 1254,
                          fit: BoxFit.cover,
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
                              (night
                                      ? const Color(0xff102339)
                                      : Theme.of(context).colorScheme.surface)
                                  .withValues(alpha: .48),
                              (night
                                      ? const Color(0xff102339)
                                      : Theme.of(context).colorScheme.surface)
                                  .withValues(alpha: .76),
                              Colors.transparent,
                            ],
                            stops: const [0, .16, .39],
                          ),
                        ),
                      ),
                    ),
                    ListView(
                      key: const ValueKey('world_scroll'),
                      padding: EdgeInsets.only(
                        top: 72 + MediaQuery.paddingOf(context).top,
                        bottom:
                            kGlassNavContentUnderlapPadding +
                            GlassNavCluster.bottomSystemClearance(context),
                      ),
                      // Keep the painted pond scrollable under the fixed controls on tall screens.
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight:
                                (MediaQuery.sizeOf(context).height -
                                        MediaQuery.paddingOf(context).top -
                                        24 -
                                        kGlassNavContentUnderlapPadding -
                                        GlassNavCluster.bottomSystemClearance(
                                          context,
                                        ))
                                    .clamp(0, double.infinity),
                          ),
                          child: AdventureWorld(night: night),
                        ),
                      ],
                    ),
                  ],
                )
              : widget.read,
        ),
      );
    },
  );
}
