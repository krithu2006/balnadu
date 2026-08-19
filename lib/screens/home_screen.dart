import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/decorations.dart';
import '../widgets/glass.dart';
import '../widgets/language_toggle_button.dart';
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
        appBar: switch (selectedTab) {
          0 => _BalnaduHeader(streak: streak),
          // Profile draws its own Balnadu header inside the tab; a second
          // app bar here would repeat the wordmark.
          2 => null,
          _ => glassAppBar(
            title: Text('app_title'.tr),
            centerTitle: true,
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12),
                child: LanguageToggleButton(),
              ),
            ],
          ),
        },
        body: Row(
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
                      child: CustomPaint(painter: LotusWatermarkPainter()),
                    ),
                  ),
                  Positioned.fill(child: tabs[selectedTab]),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: isDesktop
            ? null
            : _GlassNavBar(
                selectedIndex: selectedTab,
                onDestinationSelected: controller.changeTab,
                destinations: destinations,
              ),
      );
    });
  }
}

/// Vertical space the floating glass nav bar takes over the body. The
/// Scaffold sets `extendBody: true` so content passes behind the glass, so
/// each tab adds this to the bottom padding of its scroll view to keep the
/// last item reachable. Does not include the system inset — the tabs' own
/// `SafeArea` still handles that.
const double kGlassNavBarInset = _GlassNavBar.height + _GlassNavBar.gap;

/// The bottom navigation, as a floating frosted bar. [NavigationBar] keeps
/// all of its own selection and semantics behaviour; only its background is
/// taken away so the glass shows through.
class _GlassNavBar extends StatelessWidget {
  static const double height = 64;
  static const double gap = 12;

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<NavigationDestination> destinations;

  const _GlassNavBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, gap),
        child: GlassSurface.chrome(
          borderRadius: const BorderRadius.all(Radius.circular(26)),
          fill: AppColors.glassFillStrong,
          boxShadow: AppColors.glassShadowLifted,
          child: SizedBox(
            height: height,
            child: NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: onDestinationSelected,
              destinations: destinations,
              height: height,
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              shadowColor: Colors.transparent,
              elevation: 0,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            ),
          ),
        ),
      ),
    );
  }
}

/// The Home header follows the compact Balnadu wordmark reference. The
/// language toggle remains available on the other app tabs and in readers.
class _BalnaduHeader extends StatelessWidget implements PreferredSizeWidget {
  final int streak;

  const _BalnaduHeader({required this.streak});

  @override
  Size get preferredSize => const Size.fromHeight(92);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 92,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      flexibleSpace: const GlassAppBarBackground(),
      titleSpacing: 18,
      title: Row(
        children: [
          const BalnaduMark(size: 54),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Balnadu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      color: AppColors.maroonDeep,
                      fontSize: 25,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.35,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Jain Stories • Wisdom • Heritage',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.inkSoft,
                    fontSize: 10.5,
                    letterSpacing: .25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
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
    return Container(
      width: 72,
      height: 48,
      padding: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: AppColors.creamWarm,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldDeep.withValues(alpha: .22)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? 0.26 : 0.08,
            ),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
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
                  // Bottom pad clears the floating glass nav bar the body
                  // now extends behind.
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    18,
                    20,
                    28 + kGlassNavBarInset,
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
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 2.35,
                        children: [
                          for (final story in stories)
                            _CompactStoryCard(
                              story: story,
                              onTap: () => Get.to(
                                () => BahubaliDetailScreen(
                                  storyOverride: story,
                                  onTabSelected: onTabSelected,
                                ),
                              ),
                            ),
                        ],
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

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.creamWarm,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          constraints: const BoxConstraints(minHeight: 122),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.goldDeep.withValues(alpha: .20),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow.withValues(
                  alpha: AppColors.isDark ? 0.26 : 0.08,
                ),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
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
                  children: [
                    Text(
                      story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.display(
                        Get.locale,
                        base: TextStyle(
                          color: AppColors.ink,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      story.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.inkSoft,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 9),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.creamCard,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.goldDeep.withValues(alpha: .24),
                  ),
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: AppColors.maroonDeep,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
