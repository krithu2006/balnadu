import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass.dart';

/// One floating dock. Callback indices remain Home 0, Search 1, Profile 2.
class GlassNavCluster extends StatelessWidget {
  static const double height = 64;
  static const double gap = 12;
  static const double maxWidth = 520;
  static const double frostedBlur = 20;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String homeLabel, searchLabel, profileLabel;

  const GlassNavCluster({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.homeLabel,
    required this.searchLabel,
    required this.profileLabel,
  });

  static Color frostedFill(BuildContext context) =>
      AppColors.creamCard.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? .86 : .76,
      );

  @override
  Widget build(BuildContext context) {
    final destinations = [
      (0, homeLabel, Icons.home_outlined, Icons.home_rounded),
      (2, profileLabel, Icons.person_outline_rounded, Icons.person_rounded),
      (1, searchLabel, Icons.search_outlined, Icons.search_rounded),
    ];
    final position = selectedIndex == 0
        ? -1.0
        : selectedIndex == 2
        ? 0.0
        : 1.0;
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, gap),
            child: SizedBox(
              height: height,
              child: GlassSurface(
                blurSigma: frostedBlur,
                fill: frostedFill(context),
                borderRadius: BorderRadius.circular(32),
                padding: const EdgeInsets.all(5),
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(
                    children: [
                      AnimatedAlign(
                        alignment: Alignment(position, 0),
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
                        curve: Curves.easeInOutCubic,
                        child: Container(
                          key: navToggleThumbKey,
                          width: constraints.maxWidth / 3,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(27),
                            color: Color.alphaBlend(
                              AppColors.softGreen.withValues(alpha: .14),
                              AppColors.creamCard,
                            ),
                            border: Border.all(
                              color: AppColors.softGreen.withValues(alpha: .22),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final item in destinations)
                            Expanded(
                              child: Semantics(
                                button: true,
                                selected: selectedIndex == item.$1,
                                inMutuallyExclusiveGroup: true,
                                label: item.$2,
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    onTap: () => onDestinationSelected(item.$1),
                                    borderRadius: BorderRadius.circular(27),
                                    child: ExcludeSemantics(
                                      child: SizedBox.expand(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              selectedIndex == item.$1
                                                  ? item.$4
                                                  : item.$3,
                                              size: 22,
                                              color: selectedIndex == item.$1
                                                  ? AppColors.softGreen
                                                  : AppColors.inkSoft,
                                            ),
                                            const SizedBox(height: 3),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                  ),
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  item.$2,
                                                  maxLines: 1,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .labelMedium
                                                      ?.copyWith(
                                                        color: AppColors.ink,
                                                        fontSize: 11,
                                                        height: 1,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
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
          ),
        ),
      ),
    );
  }
}

const double kGlassNavClusterInset =
    GlassNavCluster.height + GlassNavCluster.gap;
const double kGlassNavContentUnderlapPadding = kGlassNavClusterInset + 24;
const Key navToggleThumbKey = ValueKey('nav_toggle_thumb');
