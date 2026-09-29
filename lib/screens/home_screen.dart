import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../data/search_taxonomy.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/balnadu_wordmark.dart';
import '../widgets/decorations.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/story_image.dart';
import '../models/story.dart';
import '../services/profile_service.dart';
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
      _HomeTab(onTabSelected: controller.changeTab, storyCatalog: storyCatalog),
      const SearchTab(),
      const ProfileTab(),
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

String homeVirtueLabel(Story story) {
  if (story.virtues.isEmpty) return story.storyCardDescription;
  final id = story.virtues.first;
  for (final tag in virtueTags) {
    if (tag.id == id) return tag.labelKey.tr;
  }
  return id;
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
  Widget build(BuildContext context) {
    return Obx(() {
      Get.find<LanguageService>().currentLocale.value;
      final progress = Get.find<ProgressService>();
      // Register both maps as reactive dependencies while the Home tab is shown.
      progress.readerPositions.length;
      progress.comicPositions.length;
      final stories = storyCatalog();
      final journeys = homeJourneys(stories, progress);
      final featured = homeFeaturedStory(stories, progress);
      final profiles = Get.find<ProfileService>();
      profiles.activeProfileId.value;
      final name = profiles.profiles.isEmpty
          ? ''
          : profiles.activeProfile.name.trim();
      final width = MediaQuery.sizeOf(context).width;
      final inset = width <= 360 ? 16.0 : 22.0;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.cream, AppColors.creamTint],
          ),
        ),
        child: SafeArea(
          child: ListView(
            key: const ValueKey('home_scroll'),
            padding: EdgeInsets.only(
              top: 12,
              bottom: kGlassNavContentUnderlapPadding,
            ),
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Row(
                  children: [
                    const BalnaduWordmark(height: 36),
                    const Spacer(),
                    IconButton(
                      key: const ValueKey('home_profile_shortcut'),
                      tooltip: 'profile'.tr,
                      onPressed: () => onTabSelected(2),
                      icon: Icon(
                        Icons.account_circle_outlined,
                        color: AppColors.maroon,
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(inset, 21, inset, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty
                          ? 'home_welcome_back'.tr
                          : 'home_welcome_name'.trParams({'name': name}),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.inkSoft,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'home_choose_journey'.tr,
                      style: AppFonts.display(
                        Get.locale,
                        base: TextStyle(
                          color: AppColors.ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          height: 1.18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              if (journeys.isNotEmpty) ...[
                _HomeSectionTitle('home_continue_journey'.tr, inset: inset),
                const SizedBox(height: 12),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(1) > 1.2
                      ? 205
                      : 170,
                  child: ListView.separated(
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    scrollDirection: Axis.horizontal,
                    itemCount: journeys.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, index) {
                      final journey = journeys[index];
                      return SizedBox(
                        width: (width - inset * 2).clamp(260.0, 340.0),
                        child: _ContinueCard(
                          journey: journey,
                          onTap: () => journey.comic
                              ? Get.to(
                                  () => ComicReaderScreen(story: journey.story),
                                )
                              : Get.to(
                                  () => StoryReaderScreen(story: journey.story),
                                ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 27),
              ],
              if (featured != null) ...[
                _HomeSectionTitle(
                  journeys.isEmpty
                      ? 'home_start_journey'.tr
                      : 'home_featured'.tr,
                  inset: inset,
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: inset),
                  child: _FeaturedStoryCard(
                    story: featured,
                    onTap: () => _openStory(featured),
                  ),
                ),
                const SizedBox(height: 29),
              ],
              if (stories.isNotEmpty) ...[
                _HomeSectionTitle('home_explore_stories'.tr, inset: inset),
                const SizedBox(height: 12),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(1) > 1.2
                      ? 300
                      : 248,
                  child: SingleChildScrollView(
                    key: const ValueKey('home_explore_shelf'),
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: inset),
                    child: Row(
                      children: [
                        for (final story in stories) ...[
                          SizedBox(
                            width: 246,
                            child: _ExploreStoryCard(
                              story: story,
                              progress: progress,
                              onTap: () => _openStory(story),
                            ),
                          ),
                          if (story != stories.last) const SizedBox(width: 13),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }
}

class _HomeSectionTitle extends StatelessWidget {
  final String title;
  final double inset;
  const _HomeSectionTitle(this.title, {required this.inset});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: inset),
    child: Text(
      title,
      style: AppFonts.display(
        Get.locale,
        base: TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class _ContinueCard extends StatelessWidget {
  final HomeJourney journey;
  final VoidCallback onTap;
  const _ContinueCard({required this.journey, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final story = journey.story;
    final total = journey.total;
    final current = journey.index + 1;
    final label = journey.comic
        ? 'comic_page_progress'.trParams({'n': '$current', 'total': '$total'})
        : 'resume_at_scene'.trParams({'n': '$current', 'total': '$total'});
    return Semantics(
      button: true,
      label:
          '${story.title}, ${journey.comic ? 'comic_button'.tr : 'read'.tr}, $label',
      child: Material(
        color: AppColors.creamCard,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey(
            'home_continue_${journey.comic ? 'comic' : 'story'}_${story.id}',
          ),
          onTap: onTap,
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: ExcludeSemantics(
                        child: StoryImage(imagePath: story.coverImagePath),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(15, 12, 10, 9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              journey.comic ? 'comic_button'.tr : 'read'.tr,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: AppColors.maroon,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              story.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const Spacer(),
                            Text(
                              label,
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(color: AppColors.inkSoft),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: current / total,
                          minHeight: 5,
                          backgroundColor: AppColors.creamWarm,
                          color: AppColors.maroon,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'home_continue_action'.tr,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.maroon,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: AppColors.maroon,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedStoryCard extends StatelessWidget {
  final Story story;
  final VoidCallback onTap;
  const _FeaturedStoryCard({required this.story, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.creamCard,
    borderRadius: BorderRadius.circular(25),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey('home_featured_${story.id}'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 150,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: StoryImage(
                    key: ValueKey('story_banner_${story.id}'),
                    cacheWidth: 900,
                    imagePath: story.cardBannerPath.isNotEmpty
                        ? story.cardBannerPath
                        : story.coverImagePath,
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        AppColors.maroonDeep.withValues(alpha: .36),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  story.title,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      color: AppColors.ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  story.storyCardDescription,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (story.virtues.isNotEmpty)
                      Text(
                        homeVirtueLabel(story),
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(color: AppColors.maroon),
                      ),
                    Text(
                      'home_explore_action'.tr,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.maroon,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ExploreStoryCard extends StatelessWidget {
  final Story story;
  final ProgressService progress;
  final VoidCallback onTap;
  const _ExploreStoryCard({
    required this.story,
    required this.progress,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final started =
        progress.readerPosition(story.id) > 0 ||
        progress.comicPosition(story.id) > 0;
    return Material(
      color: AppColors.creamCard,
      borderRadius: BorderRadius.circular(21),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('home_story_${story.id}'),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    child: StoryImage(
                      key: ValueKey('story_banner_${story.id}'),
                      cacheWidth: 600,
                      imagePath: story.cardBannerPath.isNotEmpty
                          ? story.cardBannerPath
                          : story.coverImagePath,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 10,
                    child: Container(
                      width: 49,
                      height: 49,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: AppColors.creamCard,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: ExcludeSemantics(
                          child: StoryImage(
                            key: ValueKey('story_thumbnail_${story.id}'),
                            cacheWidth: 130,
                            imagePath: story.coverImagePath,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          started
                              ? 'home_in_progress'.tr
                              : homeVirtueLabel(story),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: AppColors.inkSoft),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: AppColors.maroon,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
