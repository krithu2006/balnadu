import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/balnadu_wordmark.dart';
import '../widgets/decorations.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/home_story_cards.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/glass.dart';
import 'settings_screen.dart';
import 'about_page.dart';
import 'parent_gate_screen.dart';
import '../models/story.dart';
import '../services/profile_service.dart';
import '../services/parent_service.dart';
import '../widgets/language_toggle_button.dart';
import 'story_reader_screen.dart';
import 'comic_reader_screen.dart';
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
  HomeScreen({super.key, this.storyCatalog = allStories});

  final List<Story> Function() storyCatalog;

  final HomeController controller = Get.put(HomeController());

  @override
  Widget build(BuildContext context) {
    Theme.of(
      context,
    ); // Repaint palette colors even when brightness is unchanged.
    final tabs = [
      KeyedSubtree(
        key: const PageStorageKey('home_navigation_page'),
        child: _HomeTab(
          onTabSelected: controller.changeTab,
          storyCatalog: storyCatalog,
        ),
      ),
      const SearchTab(),
      const KeyedSubtree(
        key: PageStorageKey('profile_navigation_page'),
        child: ProfileTab(),
      ),
    ];

    return Obx(() {
      Get.find<LanguageService>().currentLocale.value;
      final selectedTab = controller.tabIndex.value;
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
        extendBody: true,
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

/// Uses only saved, unfinished reader positions. Registry order is the stable
/// tie breaker because the existing progress store has no reading timestamps.
class HomeJourney {
  final Story story;
  final bool comic;
  final int index;
  const HomeJourney(this.story, this.comic, this.index);

  int get total => comic ? story.comicPageCount : story.pages.length;
}

List<HomeJourney> homeJourneys(List<Story> stories, ProgressService progress) {
  HomeJourney? storyJourney;
  HomeJourney? comicJourney;
  for (final story in stories) {
    final page = progress.readerPosition(story.id);
    final panel = progress.comicPosition(story.id);
    if (storyJourney == null && page > 0 && page < story.pages.length) {
      storyJourney = HomeJourney(story, false, page);
    }
    if (comicJourney == null && panel > 0 && panel < story.comicPageCount) {
      comicJourney = HomeJourney(story, true, panel);
    }
  }
  return [?storyJourney, ?comicJourney];
}

Story? homeFeaturedStory(List<Story> stories, ProgressService progress) {
  if (stories.isEmpty) return null;
  for (final story in stories) {
    if (progress.readerPosition(story.id) == 0 &&
        progress.comicPosition(story.id) == 0) {
      return story;
    }
  }
  return stories.first;
}

class _HomeTab extends StatelessWidget {
  final ValueChanged<int> onTabSelected;
  final List<Story> Function() storyCatalog;
  const _HomeTab({required this.onTabSelected, required this.storyCatalog});

  void _openStory(Story story) => Get.to(
    () => BahubaliDetailScreen(
      storyOverride: story,
      onTabSelected: onTabSelected,
    ),
  );

  @override
  Widget build(BuildContext context) => Obx(() {
    Get.find<LanguageService>().currentLocale.value;
    final progress = Get.find<ProgressService>();
    final stories = storyCatalog();
    final journeys = homeJourneys(stories, progress);
    final featured = homeFeaturedStory(stories, progress);
    final profiles = Get.find<ProfileService>();
    final name = profiles.profiles.isEmpty
        ? ''
        : profiles.activeProfile.name.trim();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.cream, AppColors.creamTint, AppColors.cream],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -100,
            right: -100,
            width: 390,
            height: 460,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      AppColors.softGreen.withValues(alpha: .10),
                      AppColors.softGreen.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            top: 20,
            right: -70,
            width: 340,
            height: 340,
            child: IgnorePointer(
              child: CustomPaint(painter: LotusWatermarkPainter()),
            ),
          ),
          SafeArea(
            bottom: false,
            child: ResponsiveContent(
              maxWidth: 900,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final inset = constraints.maxWidth <= 360 ? 16.0 : 22.0;
                  final available = constraints.maxWidth - inset * 2;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: ListView(
                          key: const ValueKey('home_scroll'),
                          padding: EdgeInsets.fromLTRB(
                            inset,
                            14,
                            inset,
                            kGlassNavContentUnderlapPadding +
                                MediaQuery.paddingOf(context).bottom +
                                22,
                          ),
                          children: [
                            const SizedBox(height: 50),
                            const SizedBox(height: 25),
                            Text(
                              name.isEmpty
                                  ? 'home_welcome_back'.tr
                                  : 'home_welcome_name'.trParams({
                                      'name': name,
                                    }),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: AppColors.inkSoft,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'home_choose_journey'.tr,
                              style: AppFonts.display(
                                Get.locale,
                                base: TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 29,
                                  height: 1.12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            if (journeys.isNotEmpty) ...[
                              _FloatingHeading(
                                'home_continue_journey'.tr,
                                icon: Icons.bookmark_border_rounded,
                              ),
                              const SizedBox(height: 12),
                              SingleChildScrollView(
                                key: const ValueKey('home_continue_shelf'),
                                scrollDirection: Axis.horizontal,
                                clipBehavior: Clip.none,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final journey in journeys) ...[
                                      SizedBox(
                                        width:
                                            (journeys.length == 1
                                                    ? available
                                                    : available - 22)
                                                .clamp(240.0, 420.0),
                                        child: HomeContinuationCard(
                                          story: journey.story,
                                          comic: journey.comic,
                                          index: journey.index,
                                          onTap: () => journey.comic
                                              ? Get.to(
                                                  () => ComicReaderScreen(
                                                    story: journey.story,
                                                  ),
                                                )
                                              : Get.to(
                                                  () => StoryReaderScreen(
                                                    story: journey.story,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      if (journey != journeys.last)
                                        const SizedBox(width: 12),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                            if (featured != null) ...[
                              HomeSpotlightCard(
                                story: featured,
                                starting: journeys.isEmpty,
                                onTap: () => _openStory(featured),
                              ),
                              const SizedBox(height: 28),
                            ],
                            if (stories.isNotEmpty) ...[
                              _FloatingHeading(
                                'home_explore_stories'.tr,
                                icon: Icons.auto_stories_outlined,
                              ),
                              const SizedBox(height: 15),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final columns = constraints.maxWidth >= 720
                                      ? 2
                                      : 1;
                                  final cardWidth =
                                      (constraints.maxWidth -
                                          (columns - 1) * 16) /
                                      columns;
                                  return Wrap(
                                    key: const ValueKey('home_explore_stories'),
                                    spacing: 16,
                                    runSpacing: 16,
                                    children: [
                                      for (final story in stories)
                                        SizedBox(
                                          width: cardWidth,
                                          child: HomeLandscapeStoryCard(
                                            story: story,
                                            started:
                                                progress.readerPosition(
                                                      story.id,
                                                    ) >
                                                    0 ||
                                                progress.comicPosition(
                                                      story.id,
                                                    ) >
                                                    0,
                                            onTap: () => _openStory(story),
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      Positioned(
                        top: 14,
                        left: inset,
                        right: inset,
                        child: Row(
                          key: const ValueKey('home_brand_header'),
                          children: [
                            const BalnaduWordmark(height: 47),
                            const Spacer(),
                            SpringPressFeedback.builder(
                              builder: (context, states) => GlassSurface.chrome(
                                borderRadius: BorderRadius.circular(25),
                                fill: AppColors.creamCard.withValues(
                                  alpha: AppColors.isDark ? .18 : .12,
                                ),
                                boxShadow: const [],
                                border: Border.all(
                                  color: AppColors.glassSpecular.withValues(
                                    alpha: .18,
                                  ),
                                  width: .7,
                                ),
                                child: IconButton(
                                  statesController: states,
                                  key: const ValueKey(
                                    'home_utility_menu_button',
                                  ),
                                  tooltip: 'home_menu'.tr,
                                  onPressed: () => _showHomeMenu(context),
                                  icon: Icon(
                                    Icons.menu_rounded,
                                    color: AppColors.ink,
                                    size: 23,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  });
}

class _FloatingHeading extends StatelessWidget {
  final String title;
  final IconData icon;
  const _FloatingHeading(this.title, {required this.icon});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      GlassIconTile(icon, size: 32, color: AppColors.softGreen),
      const SizedBox(width: 9),
      Flexible(
        child: Text(
          title,
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              color: AppColors.ink,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      const SizedBox(width: 14),
      SizedBox(
        width: 28,
        child: Divider(color: AppColors.maroon.withValues(alpha: .3)),
      ),
    ],
  );
}

enum _HomeMenuAction { switchChild, parents, settings, about }

Future<void> _showHomeMenu(BuildContext context) async {
  final action = await showGeneralDialog<_HomeMenuAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'close'.tr,
    barrierColor: AppColors.ink.withValues(alpha: .12),
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -.025), end: Offset.zero)
                .animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          ),
        ),
    pageBuilder: (context, animation, secondaryAnimation) => SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 72, 16, 16),
          child: SizedBox(
            width: 294,
            child: Material(
              color: Colors.transparent,
              child: GlassSurface.overlay(
                key: const ValueKey('home_utility_menu'),
                fill: AppColors.creamCard.withValues(
                  alpha: AppColors.isDark ? .86 : .88,
                ),
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 12),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'home_menu'.tr,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ),
                          IconButton(
                            key: const ValueKey('home_menu_close'),
                            tooltip: 'close'.tr,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: Icon(
                              Icons.close_rounded,
                              color: AppColors.inkSoft,
                              size: 21,
                            ),
                          ),
                        ],
                      ),
                      _MenuEntry(
                        action: _HomeMenuAction.switchChild,
                        icon: Icons.switch_account_outlined,
                        label: 'profile_switch_title'.tr,
                      ),
                      _MenuEntry(
                        action: _HomeMenuAction.parents,
                        icon: Icons.family_restroom_rounded,
                        label: 'home_parent_menu'.tr,
                      ),
                      const _HomeLanguageEntry(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Divider(
                          height: 1,
                          color: AppColors.ink.withValues(alpha: .1),
                        ),
                      ),
                      _MenuEntry(
                        action: _HomeMenuAction.settings,
                        icon: Icons.tune_rounded,
                        label: 'settings_title'.tr,
                      ),
                      _MenuEntry(
                        action: _HomeMenuAction.about,
                        icon: Icons.info_outline_rounded,
                        label: 'settings_about_section'.tr,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (!context.mounted) return;
  switch (action) {
    case _HomeMenuAction.switchChild:
      await showProfileSwitcherSheet(context);
    case _HomeMenuAction.parents:
      Get.to(() => const ParentGateScreen());
    case _HomeMenuAction.settings:
      Get.to(() => const SettingsScreen());
    case _HomeMenuAction.about:
      Get.to(() => const AboutPage());
    case null:
      break;
  }
}

class _MenuEntry extends StatelessWidget {
  final _HomeMenuAction action;
  final IconData icon;
  final String label;
  const _MenuEntry({
    required this.action,
    required this.icon,
    required this.label,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    key: ValueKey('home_menu_${action.name}'),
    borderRadius: BorderRadius.circular(16),
    onTap: () => Navigator.of(context).pop(action),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      child: Row(
        children: [
          Icon(icon, color: AppColors.maroon, size: 21),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.inkFaint,
            size: 19,
          ),
        ],
      ),
    ),
  );
}

class _HomeLanguageEntry extends StatelessWidget {
  const _HomeLanguageEntry();

  @override
  Widget build(BuildContext context) {
    final language = Get.find<LanguageService>();
    final parent = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>()
        : null;
    return Obx(() {
      final locale = language.currentLocale.value;
      final locked = parent?.languageLocked.value ?? false;
      return LanguageSelectorMenu(
        popupKey: const ValueKey('home_menu_language_selector'),
        current: locale,
        locked: locked,
        onSelected: language.setLanguage,
        child: Padding(
          key: const ValueKey('home_menu_language'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
          child: Row(
            children: [
              Icon(Icons.language_rounded, color: AppColors.maroon, size: 21),
              const SizedBox(width: 14),
              Expanded(child: Text('settings_language'.tr)),
              Text(
                locale.languageCode.toUpperCase(),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.goldText,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: AppColors.inkSoft),
            ],
          ),
        ),
      );
    });
  }
}
