import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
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

  void changeTab(int index) {
    final now = DateTime.now();
    final isProfileDoubleTap =
        index == 2 &&
        tabIndex.value == 2 &&
        _lastProfileTapAt != null &&
        now.difference(_lastProfileTapAt!) <= const Duration(milliseconds: 350);

    if (index == 2) {
      _lastProfileTapAt = now;
    } else {
      _lastProfileTapAt = null;
    }
    tabIndex.value = index;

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
        backgroundColor: AppColors.brightOrange,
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
        // The nav bar is glass, so content is meant to pass behind it.
        extendBody: true,
        // Search and Profile draw their own headers inside their tabs.
        appBar: selectedTab == 0 ? _BalnaduHeader(streak: streak) : null,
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

/// The Home header keeps the prominent wordmark on the left and the streak
/// counter on the right. The language toggle remains available on the other
/// app tabs and in readers.
class _BalnaduHeader extends StatelessWidget implements PreferredSizeWidget {
  final int streak;

  const _BalnaduHeader({required this.streak});

  @override
  Size get preferredSize => const Size.fromHeight(100);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 100,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace: const GlassAppBarBackground(),
      centerTitle: false,
      titleSpacing: 18,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            key: const ValueKey('home_header_wordmark'),
            width: 190,
            height: 70,
            child: Image.asset(
              'assets/logo/name.png',
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
              filterQuality: FilterQuality.high,
              semanticLabel: 'Balnadu',
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: _StreakCard(days: streak),
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  final int days;

  const _StreakCard({required this.days});

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(18),
      sheen: false,
      child: SizedBox(
        width: 72,
        height: 48,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: AppColors.saffronDeep,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$days',
                    style: AppFonts.display(
                      Get.locale,
                      base: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'streak_label'.tr,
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
                    18,
                    20,
                    kGlassNavContentUnderlapPadding,
                  ),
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
                    const SizedBox(height: 13),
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
                        if (story != stories.last) const SizedBox(height: 14),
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
        final title = Text(
          _titleKey.isEmpty ? story.title : _titleKey.tr,
          softWrap: true,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: narrowCard ? 18 : 21,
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
        final action = Container(
          width: narrowCard ? 40 : 48,
          height: narrowCard ? 40 : 48,
          decoration: BoxDecoration(
            color: AppColors.creamCard,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.goldDeep.withValues(alpha: .24),
            ),
          ),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: narrowCard ? 20 : 24,
            color: AppColors.maroonDeep,
          ),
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
            : Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      story.coverImagePath,
                      width: 92,
                      height: 92,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [title, const SizedBox(height: 4), caption],
                    ),
                  ),
                  const SizedBox(width: 9),
                  action,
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
                padding: EdgeInsets.all(narrowCard ? 12 : 13),
                child: content,
              ),
            ),
          ),
        );
      },
    );
  }
}
