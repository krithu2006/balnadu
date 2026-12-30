import '../widgets/motion_tabs.dart';
import '../widgets/balnadu_motion.dart';
import '../widgets/artwork_flight.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../features/adventure/home_modes.dart';
import '../data/comic_catalog.dart';
import '../data/sample_stories.dart';
import '../services/language_service.dart';
import '../services/in_app_notifications.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/balnadu_wordmark.dart';
import '../widgets/decorations.dart';
import '../widgets/glass_nav_cluster.dart';
import '../widgets/profile_switcher_sheet.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/home_story_cards.dart';
import '../widgets/home_utility_menu_route.dart';
import '../widgets/home_scroll_under_header.dart';
import '../widgets/in_app_notification_banner.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/glass.dart';
import '../widgets/heritage_surface.dart';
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
import 'notification_centre_screen.dart';

class HomeController extends GetxController {
  final RxInt tabIndex = 0.obs;
  DateTime? _lastProfileTapAt;
  bool _storyRouteOpen = false;

  Future<void> openStoryRoute(
    Widget Function() page, {
    bool artwork = false,
  }) async {
    final quietHours =
        Get.isRegistered<ParentService>() &&
        Get.find<ParentService>().quietHoursBlockAccess;
    if (quietHours) return;
    requestAcceptedLightHaptic();
    if (_storyRouteOpen) return;
    _storyRouteOpen = true;
    try {
      final route = Get.to<void>(
        page,
        transition: artwork ? Transition.noTransition : null,
        duration: BalnaduMotion.artwork,
      );
      await route;
    } finally {
      _storyRouteOpen = false;
    }
  }

  void selectDestination(int index) {
    changeTab(index);
    if (index == 1) Get.find<SearchTabController>().focusSearchField();
  }

  void changeTab(int index) {
    final now = DateTime.now();
    final isProfileDoubleTap =
        index == 2 &&
        tabIndex.value == 2 &&
        _lastProfileTapAt != null &&
        now.difference(_lastProfileTapAt!) <= const Duration(milliseconds: 350);

    _lastProfileTapAt = index == 2 ? now : null;
    if (index != tabIndex.value) {
      if (tabIndex.value == 1) {
        Get.find<SearchTabController>().searchFocusNode.unfocus();
      }
      tabIndex.value = index;
      requestAcceptedSelectionHaptic();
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
      SearchTab(
        onTabSelected: controller.changeTab,
        keyboardOpen: MediaQuery.viewInsetsOf(context).bottom > 0,
      ),
      // Profile glass must always sample its own backing during crossfades.
      ColoredBox(
        color: AppColors.cream,
        child: const Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(child: CustomPaint(painter: LotusWatermarkPainter())),
            KeyedSubtree(
              key: PageStorageKey('profile_navigation_page'),
              child: ProfileTab(),
            ),
          ],
        ),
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

      return ArtworkStage(
        child: Scaffold(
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
                        onDestinationSelected: controller.selectDestination,
                        backgroundColor: AppColors.creamWarm,
                        selectedIconTheme: IconThemeData(
                          color: AppColors.maroon,
                        ),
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
                      child: MotionTabs(index: selectedTab, pages: tabs),
                    ),
                  ],
                ),
              ),
              if (!isDesktop)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AnimatedSlide(
                    offset: MediaQuery.viewInsetsOf(context).bottom > 0
                        ? const Offset(0, 1.1)
                        : Offset.zero,
                    duration: BalnaduMotion.duration(
                      context,
                      BalnaduMotion.fade,
                    ),
                    curve: Curves.easeOut,
                    child: GlassNavCluster(
                      selectedIndex: selectedTab,
                      onDestinationSelected: controller.selectDestination,
                      homeLabel: 'home'.tr,
                      searchLabel: 'search'.tr,
                      profileLabel: 'profile'.tr,
                    ),
                  ),
                ),
              if (InAppNotifications.maybe case final inbox?)
                Positioned.fill(
                  child: HomeNoticeLayer(
                    service: inbox,
                    homeSelected: selectedTab == 0,
                  ),
                ),
            ],
          ),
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
  final int total;
  const HomeJourney(this.story, this.comic, this.index, this.total);
}

List<HomeJourney> homeJourneys(List<Story> stories, ProgressService progress) {
  HomeJourney? storyJourney;
  HomeJourney? comicJourney;
  for (final story in stories) {
    final page = progress.readerPosition(story.id);
    final panel = progress.comicPosition(story.id);
    if (storyJourney == null && page > 0 && page < story.pages.length) {
      storyJourney = HomeJourney(story, false, page, story.pages.length);
    }
    if (comicJourney == null && panel > 0) {
      final total = actualComicPageCount(story);
      if (panel < total) comicJourney = HomeJourney(story, true, panel, total);
    }
  }
  return [?storyJourney, ?comicJourney];
}

Story? homeFeaturedStory(
  List<Story> stories,
  ProgressService progress, {
  List<HomeJourney> journeys = const [],
}) {
  if (stories.isEmpty) return null;
  for (final story in stories) {
    if (progress.readerPosition(story.id) == 0 &&
        progress.comicPosition(story.id) == 0) {
      return story;
    }
  }
  return stories.firstWhere(
    (story) => !journeys.any((journey) => journey.story.id == story.id),
    orElse: () => stories.first,
  );
}

class _HomeTab extends StatelessWidget {
  final ValueChanged<int> onTabSelected;
  final List<Story> Function() storyCatalog;
  const _HomeTab({required this.onTabSelected, required this.storyCatalog});

  void _openStory(Story story, {bool featured = false}) {
    Get.find<HomeController>().openStoryRoute(
      () => BahubaliDetailScreen(
        storyOverride: story,
        artworkTag: ValueKey(
          featured ? 'home_featured_${story.id}' : 'home_story_${story.id}',
        ),
        onTabSelected: onTabSelected,
      ),
      artwork: true,
    );
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    Get.find<LanguageService>().currentLocale.value;
    final progress = Get.find<ProgressService>();
    final stories = storyCatalog();
    final journeys = homeJourneys(stories, progress);
    final featured = homeFeaturedStory(stories, progress, journeys: journeys);
    final adjacent = stories
        .where((story) => story.id != featured?.id)
        .firstOrNull;
    final profiles = Get.find<ProfileService>();
    final name = profiles.profiles.isEmpty
        ? ''
        : profiles.activeProfile.name.trim();
    return Stack(
      children: [
        const Positioned.fill(child: HeritageSurface(page: HeritagePage.home)),
        SafeArea(
          top: !adventureReview,
          bottom: false,
          child: ResponsiveContent(
            maxWidth: adventureReview ? double.infinity : 900,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final inset = constraints.maxWidth <= 360 ? 16.0 : 22.0;
                final homeWidth = constraints.maxWidth.clamp(0.0, 900.0);
                final brandInset =
                    inset + (constraints.maxWidth - homeWidth) / 2;
                final available = homeWidth - inset * 2;
                const headerTop = 14.0;
                const headerExtent = headerTop + 48 + 8;
                final read = ListView(
                  key: const ValueKey('home_scroll'),
                  padding: EdgeInsets.fromLTRB(
                    inset,
                    headerExtent + 7,
                    inset,
                    kGlassNavContentUnderlapPadding +
                        GlassNavCluster.bottomSystemClearance(context),
                  ),
                  children: [
                    Text(
                      name.isEmpty
                          ? 'home_welcome_back'.tr
                          : 'home_welcome_name'.trParams({'name': name}),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
                      KeyedSubtree(
                        key: const PageStorageKey('journey_shelf_position'),
                        child: SingleChildScrollView(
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
                                    total: journey.total,
                                    onTap: () {
                                      Get.find<HomeController>().openStoryRoute(
                                        () => journey.comic
                                            ? ComicReaderScreen(
                                                story: journey.story,
                                              )
                                            : StoryReaderScreen(
                                                story: journey.story,
                                              ),
                                      );
                                    },
                                  ),
                                ),
                                if (journey != journeys.last)
                                  const SizedBox(width: 12),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (featured != null) ...[
                      _PrepareCover(
                        path: storyDetailArtworkPath(featured),
                        adjacent: adjacent == null
                            ? null
                            : storyDetailArtworkPath(adjacent),
                        child: HomeSpotlightCard(
                          story: featured,
                          starting: journeys.isEmpty,
                          onTap: () => _openStory(featured, featured: true),
                        ),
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
                          final columns = constraints.maxWidth >= 720 ? 2 : 1;
                          final cardWidth =
                              (constraints.maxWidth - (columns - 1) * 16) /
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
                                        progress.readerPosition(story.id) > 0 ||
                                        progress.comicPosition(story.id) > 0,
                                    onTap: () => _openStory(story),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                );
                Widget header(Widget? slider, bool night) {
                  final inset = adventureReview
                      ? (homeWidth <= 360 ? 8.0 : 14.0) +
                            (constraints.maxWidth - homeWidth) / 2
                      : brandInset;
                  final space = constraints.maxWidth - 2 * inset;
                  final logoHeight = adventureReview
                      ? (space < 330 ? 34.0 : 39.0)
                      : 47.0;
                  final logoWidth =
                      logoHeight * 1942 / 809 + (adventureReview ? 4 : 16);
                  final sliderWidth = (space - logoWidth - 60).clamp(
                    96.0,
                    174.0,
                  );
                  final offset = adventureReview
                      ? ((space - sliderWidth) / 2).clamp(
                          logoWidth + 6,
                          double.infinity,
                        )
                      : 0.0;
                  return Positioned(
                    top: headerTop + MediaQuery.paddingOf(context).top,
                    left: inset,
                    right: inset,
                    child: Row(
                      key: const ValueKey('home_brand_header'),
                      children: [
                        IgnorePointer(
                          child: LiquidNavigationGlass(
                            key: const ValueKey('home_brand_lens'),
                            strength: 1,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(25),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: adventureReview ? 2 : 8,
                            ),
                            child: BalnaduWordmark(height: logoHeight),
                          ),
                        ),
                        if (slider != null) ...[
                          SizedBox(width: offset - logoWidth),
                          SizedBox(
                            width: sliderWidth,
                            height: 48,
                            child: slider,
                          ),
                        ],
                        const Spacer(),
                        HomeUtilityMenuAnchor(
                          builder: (context, anchor) =>
                              SpringPressFeedback.builder(
                                compressionScale: .95,
                                builder: (context, states) =>
                                    GlassSurface.chrome(
                                      lens: Lens.control,
                                      borderRadius: BorderRadius.circular(25),
                                      fill: AppColors.creamCard.withValues(
                                        alpha: anchor.isOpen
                                            ? .33
                                            : (AppColors.isDark ? .18 : .12),
                                      ),
                                      boxShadow: const [],
                                      border: Border.all(
                                        color: AppColors.glassSpecular
                                            .withValues(alpha: .18),
                                        width: .7,
                                      ),
                                      child: Material(
                                        type: MaterialType.transparency,
                                        child: IconButton(
                                          statesController: states,
                                          key: const ValueKey(
                                            'home_utility_menu_button',
                                          ),
                                          tooltip: 'home_menu'.tr,
                                          constraints:
                                              const BoxConstraints.tightFor(
                                                width: 48,
                                                height: 48,
                                              ),
                                          enableFeedback: false,
                                          style: ButtonStyle(
                                            overlayColor:
                                                WidgetStateProperty.resolveWith(
                                                  (states) {
                                                    if (states.contains(
                                                      WidgetState.pressed,
                                                    )) {
                                                      return AppColors
                                                          .glassSpecular
                                                          .withValues(
                                                            alpha: .32,
                                                          );
                                                    }
                                                    if (states.contains(
                                                          WidgetState.hovered,
                                                        ) ||
                                                        states.contains(
                                                          WidgetState.focused,
                                                        )) {
                                                      return AppColors.ink
                                                          .withValues(
                                                            alpha: .09,
                                                          );
                                                    }
                                                    return null;
                                                  },
                                                ),
                                          ),
                                          onPressed: () {
                                            requestAcceptedLightHaptic();
                                            _showHomeMenu(context, anchor);
                                          },
                                          icon: Icon(
                                            Icons.menu_rounded,
                                            color: night
                                                ? Colors.white
                                                : AppColors.ink,
                                            size: 23,
                                          ),
                                        ),
                                      ),
                                    ),
                              ),
                        ),
                      ],
                    ),
                  );
                }

                if (!adventureReview) {
                  return HomeScrollUnderHeader(
                    scrollable: read,
                    header: header(null, false),
                  );
                }
                return HomeModes(
                  key: ValueKey(profiles.activeProfileId.value),
                  read: SafeArea(
                    bottom: false,
                    child: ResponsiveContent(maxWidth: 900, child: read),
                  ),
                  header: header,
                );
              },
            ),
          ),
        ),
      ],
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

enum _HomeMenuAction { switchChild, parents, settings, about, notifications }

void _dismissHomeMenu(BuildContext context, [_HomeMenuAction? action]) {
  if (!context.mounted) return;
  final route = ModalRoute.of(context);
  if (route is HomeUtilityMenuRoute<_HomeMenuAction> &&
      route.isCurrent &&
      !route.closing) {
    requestAcceptedLightHaptic();
    route.dismiss(action);
  }
}

Future<void> _showHomeMenu(BuildContext context, HomeMenuAnchor anchor) async {
  final action = await showHomeUtilityMenu<_HomeMenuAction>(
    context: context,
    anchor: anchor,
    triggerLabel: 'home_menu'.tr,
    barrierLabel: 'close'.tr,
    barrierColor: const Color(0x142C1C0E),
    pageBuilder: (context, animation, secondaryAnimation) =>
        HomeUtilityMenuTransition(
          child: Material(
            color: Colors.transparent,
            child: GlassSurface(
              lens: Lens.menu,
              key: const ValueKey('home_utility_menu'),
              blurSigma: 10,
              borderRadius: BorderRadius.circular(28),
              fill: AppColors.creamCard.withValues(
                alpha: AppColors.isDark ? .34 : .38,
              ),
              border: Border.all(
                color: AppColors.glassSpecular.withValues(alpha: .25),
                width: .7,
              ),
              boxShadow: AppColors.glassShadow,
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
                          onPressed: () => _dismissHomeMenu(context),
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
                    if (InAppNotifications.maybe case final inbox?)
                      Obx(() {
                        final count = inbox.unreadCount;
                        return _MenuEntry(
                          action: _HomeMenuAction.notifications,
                          icon: Icons.notifications_none_rounded,
                          label: 'inbox_title'.tr,
                          unreadCount: count,
                        );
                      }),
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
  );
  if (!context.mounted) return;
  switch (action) {
    case _HomeMenuAction.switchChild:
      await showProfileSwitcherSheet(context, anchored: true);
    case _HomeMenuAction.parents:
      Get.to(() => const ParentGateScreen());
    case _HomeMenuAction.settings:
      Get.to(() => const SettingsScreen());
    case _HomeMenuAction.about:
      Get.to(() => const AboutPage());
    case _HomeMenuAction.notifications:
      await openNotificationCentre(context);
    case null:
      break;
  }
}

class _MenuEntry extends StatelessWidget {
  final _HomeMenuAction action;
  final IconData icon;
  final String label;
  final int unreadCount;
  const _MenuEntry({
    required this.action,
    required this.icon,
    required this.label,
    this.unreadCount = 0,
  });
  @override
  Widget build(BuildContext context) => SpringPressFeedback(
    child: InkWell(
      key: ValueKey('home_menu_${action.name}'),
      borderRadius: BorderRadius.circular(16),
      onTap: () => _dismissHomeMenu(context, action),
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
            if (unreadCount > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Semantics(
                  label: 'inbox_unread_count'.trParams({
                    'count': '$unreadCount',
                  }),
                  excludeSemantics: true,
                  child: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.saffronText,
                    ),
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
        enableHaptics: true,
        enablePressFeedback: true,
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

// Warm the feature and the first distinct shelf destination in sequence.
// Use the very same provider key as the detail image and the flying copy.
class _PrepareCover extends StatefulWidget {
  const _PrepareCover({
    required this.path,
    required this.adjacent,
    required this.child,
  });
  final String? adjacent;
  final String path;
  final Widget child;
  @override
  State<_PrepareCover> createState() => _PrepareCoverState();
}

class _PrepareCoverState extends State<_PrepareCover> {
  (String, String?)? _requested;
  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    final pair = (path, widget.adjacent);
    if (_requested != pair) {
      _requested = pair;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        for (final cover in {path, pair.$2}) {
          if (!context.mounted ||
              _requested != pair ||
              ModalRoute.isCurrentOf(context) == false) {
            return;
          }
          if (cover != null && cover.isNotEmpty) {
            await precacheImage(AssetImage(cover), context, onError: (_, _) {});
          }
        }
      });
    }
    return widget.child;
  }
}
