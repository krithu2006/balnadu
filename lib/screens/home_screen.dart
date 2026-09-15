import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_title.dart';
import '../widgets/balnadu_wordmark.dart';
import '../widgets/decorations.dart';
import '../widgets/glass.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import 'profile_tab.dart';
import 'search_tab.dart';
import 'story_detail_screen.dart';

class HomeController extends GetxController {
  final RxInt tabIndex = 0.obs;
  DateTime? _lastProfileTapAt;
  DateTime? _lastSearchTapAt;

  void changeTab(int index) {
    final now = DateTime.now();
    final isSearchDoubleTap =
        index == 1 &&
        tabIndex.value == 1 &&
        _lastSearchTapAt != null &&
        now.difference(_lastSearchTapAt!) <= const Duration(milliseconds: 350);
    final isProfileDoubleTap =
        index == 2 &&
        tabIndex.value == 2 &&
        _lastProfileTapAt != null &&
        now.difference(_lastProfileTapAt!) <= const Duration(milliseconds: 350);

    if (index == 1) {
      _lastSearchTapAt = now;
      _lastProfileTapAt = null;
    } else if (index == 2) {
      _lastProfileTapAt = now;
      _lastSearchTapAt = null;
    } else {
      _lastProfileTapAt = null;
      _lastSearchTapAt = null;
    }
    tabIndex.value = index;

    if (isSearchDoubleTap) {
      _lastSearchTapAt = null;
      Get.find<SearchTabController>().focusSearchField();
    }

    if (isProfileDoubleTap) {
      _lastProfileTapAt = null;
      quickSwitchProfile();
    }
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleAppOpened());
  }

  void _handleAppOpened() {
    final progress = Get.find<ProgressService>();
    progress.recordAppOpened();
    if (progress.justHitNewStreakDay.value) {
      progress.justHitNewStreakDay.value = false;
      Get.snackbar(
        'streak_toast_title'.tr,
        'streak_toast_message'.trParams({
          'days': '${progress.currentStreak.value}',
        }),
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.primaryFill,
        colorText: Colors.white,
        icon: const Icon(
          Icons.local_fire_department_rounded,
          color: Colors.white,
        ),
        margin: const EdgeInsets.all(14),
        borderRadius: 18,
        duration: const Duration(seconds: 3),
      );
    }
  }
}

class HomeScreen extends StatelessWidget {
  HomeScreen({super.key});

  final HomeController controller = Get.put(HomeController());

  @override
  Widget build(BuildContext context) {
    Theme.of(
      context,
    ); // Repaint palette colors even when brightness is unchanged.
    final tabs = [
      _HomeTab(onTabSelected: controller.changeTab),
      const SearchTab(),
      const ProfileTab(),
    ];

    return Obx(() {
      Get.find<LanguageService>().currentLocale.value;
      final selectedTab = controller.tabIndex.value;
      final streak = Get.find<ProgressService>().currentStreak.value;
      final isDesktop = ResponsiveLayout.isDesktop(context);

      final destinations = [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home_rounded),
          label: 'home'.tr,
        ),
        NavigationDestination(
          icon: const Icon(Icons.search_outlined),
          selectedIcon: const Icon(Icons.search_rounded),
          label: 'search'.tr,
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline_rounded),
          selectedIcon: const Icon(Icons.person_rounded),
          label: 'profile'.tr,
        ),
      ];

      return Scaffold(
        backgroundColor: AppColors.cream,
        // Both the nav cluster and the Home chrome are glass, so content is
        // meant to pass behind them.
        extendBody: true,
        // No AppBar. Home's wordmark and streak float as separate glass
        // pills over the content — see _HomeChrome — the same way the Story
        // Reader's chrome does. Search and Profile draw their own headers
        // inside their tabs.
        body: Stack(
          children: [
            Positioned.fill(
              child: Row(
                children: [
                  if (isDesktop)
                    NavigationRail(
                      selectedIndex: selectedTab,
                      onDestinationSelected: controller.changeTab,
                      backgroundColor: AppColors.creamWarm,
                      selectedIconTheme: IconThemeData(color: AppColors.maroon),
                      selectedLabelTextStyle: TextStyle(
                        color: AppColors.maroon,
                        fontWeight: FontWeight.w800,
                      ),
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final destination in destinations)
                          NavigationRailDestination(
                            icon: destination.icon,
                            selectedIcon: destination.selectedIcon,
                            label: Text(destination.label),
                          ),
                      ],
                    ),
                  Expanded(
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: LotusWatermarkPainter(),
                            ),
                          ),
                        ),
                        Positioned.fill(child: tabs[selectedTab]),
                        // Sits over the tab content only: nesting it here
                        // rather than in the outer Stack keeps it clear of
                        // the desktop NavigationRail beside it.
                        if (selectedTab == 0)
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: _HomeChrome(streak: streak),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!isDesktop)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: GlassNavCluster(
                  selectedIndex: selectedTab,
                  onDestinationSelected: controller.changeTab,
                  homeLabel: 'home'.tr,
                  searchLabel: 'search'.tr,
                  profileLabel: 'profile'.tr,
                ),
              ),
          ],
        ),
      );
    });
  }
}

/// Home's floating chrome: the wordmark and the streak counter, each on its
/// own pane of glass.
///
/// This replaces a full-width `AppBar` with a `GlassAppBarBackground`. That
/// bar *was* frosted, but spanning edge to edge with a hairline bottom rim it
/// read as a flat header rather than as chrome hovering over the page. Two
/// inset pills with content scrolling behind them is the same language the
/// Story Reader uses, and it lets the artwork and cards run to the top of the
/// screen.
class _HomeChrome extends StatelessWidget {
  /// Height of the pills, and the inset above them. `_HomeTab` reserves
  /// [reservedHeight] at the top of its scroll view to match.
  // Tall enough to hold the wordmark artwork with real breathing room:
  // the mark is 42 high, so anything near 46 clamped it to a sliver of
  // padding top and bottom.
  static const double pillHeight = 66;
  static const double topInset = 8;
  static const double sideInset = 14;

  /// Top padding a Home scroll view needs so its first item clears the
  /// chrome. Excludes the system inset, which each tab's own SafeArea owns.
  static const double reservedHeight = topInset + pillHeight + 18;

  final int streak;

  const _HomeChrome({required this.streak});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(sideInset, topInset, sideInset, 0),
        child: SizedBox(
          height: pillHeight,
          // Neither string here is fixed: the mark is set in a wide serif,
          // and 'streak_label' is "लगातार दिन" in Hindi against "Streak" in
          // English. At their intrinsic widths the pair overflowed a 360pt
          // phone by up to 85pt.
          //
          // The 2:1 flex caps each pill's share of the row without forcing
          // it to fill that share — a loose Flexible still shrinks to its
          // natural size when it fits. An even split shrank the mark even on
          // screens with room to spare, and leaving the streak pill
          // unconstrained let Hindi's long label squeeze the mark to
          // two-thirds of its English size.
          child: Row(
            children: [
              Flexible(
                flex: 2,
                child: GlassSurface.chrome(
                  key: const ValueKey('home_header_wordmark'),
                  borderRadius: BorderRadius.circular(pillHeight / 2),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  fill: AppColors.glassFillStrong,
                  child: const Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BalnaduWordmark(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(child: _StreakPill(days: streak)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The streak counter, as a pill that matches the wordmark's height.
///
/// Was a 72×48 two-line block, which read as a small card rather than as a
/// sibling of the wordmark. One row of fire + count + label sits at the same
/// height and the same corner radius, so the two float as a pair.
class _StreakPill extends StatelessWidget {
  final int days;

  const _StreakPill({required this.days});

  @override
  Widget build(BuildContext context) {
    return GlassSurface.chrome(
      borderRadius: BorderRadius.circular(_HomeChrome.pillHeight / 2),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      fill: AppColors.glassFillStrong,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                color: AppColors.saffronDeep,
                size: 17,
              ),
              const SizedBox(width: 5),
              Text(
                '$days',
                style: AppFonts.display(
                  Get.locale,
                  base: TextStyle(
                    color: AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'streak_label'.tr,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  final ValueChanged<int> onTabSelected;

  const _HomeTab({required this.onTabSelected});

  @override
  Widget build(BuildContext context) {
    final language = Get.find<LanguageService>();

    return Obx(() {
      language.currentLocale.value;
      final stories = allStories();

      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.cream, AppColors.creamTint],
          ),
        ),
        child: SafeArea(
          child: ResponsiveContent(
            maxWidth: 960,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final useGrid = constraints.maxWidth >= ResponsiveLayout.tablet;
                return ListView(
                  // Keep only a small tail so story cards can travel below
                  // the floating glass instead of stopping above it.
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    // Clears the floating chrome, which no longer reserves
                    // layout space of its own.
                    _HomeChrome.reservedHeight,
                    20,
                    kGlassNavContentUnderlapPadding,
                  ),
                  children: [
                    const _SectionHeader(),
                    const SizedBox(height: 16),
                    if (useGrid)
                      Builder(
                        builder: (context) {
                          // Use the largest practical column count that keeps
                          // the catalog balanced. The ListView below owns 20px
                          // horizontal padding on each side, so calculate
                          // against the actual grid width; using the outer
                          // constraint here makes cards too wide for the
                          // available row and starves their text column.
                          const spacing = 16.0;
                          // Three cards should fit across common tablets
                          // (700px–834px) rather than waiting for desktop
                          // width and leaving the third story orphaned.
                          const minimumCardWidth = 200.0;
                          final gridWidth = (constraints.maxWidth - 40.0).clamp(
                            0.0,
                            double.infinity,
                          );
                          final widthBasedColumns =
                              ((gridWidth + spacing) /
                                      (minimumCardWidth + spacing))
                                  .floor()
                                  .clamp(1, 3);
                          final columns = stories.length < widthBasedColumns
                              ? stories.length
                              : widthBasedColumns;
                          final cardWidth = columns == 0
                              ? 0.0
                              : (gridWidth - spacing * (columns - 1)) / columns;
                          return Wrap(
                            alignment: WrapAlignment.center,
                            spacing: spacing,
                            runSpacing: spacing,
                            children: [
                              for (final story in stories)
                                SizedBox(
                                  width: cardWidth,
                                  child: _CompactStoryCard(
                                    story: story,
                                    onTap: () => Get.to(
                                      () => BahubaliDetailScreen(
                                        storyOverride: story,
                                        onTabSelected: onTabSelected,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      )
                    else
                      for (final story in stories) ...[
                        _CompactStoryCard(
                          story: story,
                          onTap: () => Get.to(
                            () => BahubaliDetailScreen(
                              storyOverride: story,
                              onTabSelected: onTabSelected,
                            ),
                          ),
                        ),
                        if (story != stories.last) const SizedBox(height: 16),
                      ],
                  ],
                );
              },
            ),
          ),
        ),
      );
    });
  }
}

/// The "Stories" heading, paired with a short gold rule.
///
/// The heading carried no hierarchy of its own before — it was a bare line of
/// text the same warm colour as everything under it. The rule echoes the
/// hairlines either side of the Story Reader's scene motif, so the two
/// screens share an ornament rather than each inventing one.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'stories_section'.tr,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.gold.withValues(alpha: .55),
                  AppColors.gold.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactStoryCard extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;

  const _CompactStoryCard({required this.story, required this.onTap});

  String get _titleKey => switch (story.id) {
    'bahubali' => 'home_bahubali_name',
    'shravanabelagola' => 'home_shravanabelagola_name',
    'parshvanath' => 'home_parshvanath_name',
    _ => '',
  };

  String get _captionKey => switch (story.id) {
    'bahubali' => 'home_bahubali_caption',
    'shravanabelagola' => 'home_shravanabelagola_caption',
    'parshvanath' => 'home_parshvanath_caption',
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Three-column tablet cards are roughly 210–296px wide. Stack their
        // content so localized titles/captions get the full card width;
        // phone cards remain in the original horizontal arrangement.
        final narrowCard =
            MediaQuery.sizeOf(context).width >= ResponsiveLayout.tablet &&
            constraints.maxWidth < 320;
        // The row layout left the title barely 107-147pt beside a 92pt
        // cover, which squeezed "Shravanabelagola" down to an 8-12pt font —
        // technically one line, but not something a six-year-old can read.
        // Trimming the cover on phone-width cards (which is every common
        // phone: a 360pt screen yields a 320pt card) buys the title back
        // ~25pt and keeps it legible. Tablet grid cards are wider than this
        // and keep the full-size cover.
        final tightRow = constraints.maxWidth < 340;
        final coverSize = tightRow ? 68.0 : 76.0;
        final titleText = _titleKey.isEmpty ? story.title : _titleKey.tr;
        // "Shravanabelagola" has nowhere to break, so a wrapping Text split
        // it mid-word ("Shravanabel / agola") in the narrow column left
        // beside the cover. Step the size down by length first, then let
        // OneLineTitle measure what actually renders and shrink any
        // remaining overflow — which is what keeps the wide Kannada and
        // Hindi titles honest, since their grapheme counts are low.
        final title = OneLineTitle(
          text: titleText,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: adaptiveTitleFontSize(
                titleText,
                base: narrowCard ? 18 : 21,
                medium: narrowCard ? 16 : 19,
                small: narrowCard ? 15 : 17,
              ),
              fontWeight: FontWeight.w800,
            ),
          ),
        );
        final caption = Text(
          _captionKey.isEmpty ? story.subtitle : _captionKey.tr,
          softWrap: true,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.inkSoft,
            fontSize: narrowCard ? 12.5 : null,
            height: 1.25,
          ),
        );
        // A filled, bordered 48px disc on a card that is already entirely
        // tappable was redundant affordance competing with the cover art.
        // A plain chevron still says "there is more inside" and hands ~20px
        // of width back to the title column, which is most of what made the
        // long titles break in the first place.
        final action = Icon(
          Icons.chevron_right_rounded,
          size: narrowCard ? 26 : 30,
          color: AppColors.inkFaint,
        );

        final content = narrowCard
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 1.7,
                      child: Image.asset(
                        story.coverImagePath,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  title,
                  const SizedBox(height: 4),
                  caption,
                  const SizedBox(height: 9),
                  Align(alignment: Alignment.centerRight, child: action),
                ],
              )
            // The title gets its own full-width line above the cover row.
            //
            // This is not cosmetic. Once a title has to be scaled to fit, its
            // rendered size is decided entirely by the width available to it
            // — the font size picked beforehand cancels out. Beside a 92pt
            // cover and a chevron the title had ~173pt on a 360pt phone,
            // which rendered "Shravanabelagola" at 10.7pt however the base
            // size was chosen (8.2pt on a 320pt phone). It needs ~259pt to
            // hold 16pt, and only the full card width supplies that. On its
            // own line it lands at 18pt, with every shorter title untouched
            // at its full size.
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          story.coverImagePath,
                          width: coverSize,
                          height: coverSize,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                      SizedBox(width: tightRow ? 11 : 14),
                      Expanded(child: caption),
                      SizedBox(width: tightRow ? 4 : 9),
                      action,
                    ],
                  ),
                ],
              );

        return GlassSurface(
          borderRadius: BorderRadius.circular(24),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                constraints: const BoxConstraints(minHeight: 122),
                padding: EdgeInsets.all(narrowCard ? 13 : 14),
                child: content,
              ),
            ),
          ),
        );
      },
    );
  }
}
