import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_comic.dart';
import '../data/sample_stories.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/decorations.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/streak_pill.dart';
import '../widgets/story_card.dart';
import 'comic_reader_screen.dart';
import 'profile_tab.dart';
import 'search_tab.dart';
import 'story_reader_screen.dart';

class HomeController extends GetxController {
  final RxInt tabIndex = 0.obs;

  void changeTab(int index) => tabIndex.value = index;

  @override
  void onInit() {
    super.onInit();
    // Deferred to post-frame: a badge unlocked by hitting a new streak day
    // shows a dialog, which needs a live navigator/overlay to attach to.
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
    final tabs = [const _HomeTab(), const SearchTab(), const ProfileTab()];

    return Obx(() {
      Get.find<LanguageService>().currentLocale.value;
      final selectedTab = controller.tabIndex.value;
      final streak = Get.find<ProgressService>().currentStreak.value;

      return Scaffold(
        appBar: selectedTab == 0
            ? _HomeStorybookHeader(streak: streak)
            : AppBar(
                title: Text('app_title'.tr),
                actions: const [
                  Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: LanguageToggleButton(),
                  ),
                ],
              ),
        // Keep the existing background treatment on Search/Profile unchanged.
        body: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: LotusWatermarkPainter()),
              ),
            ),
            tabs[selectedTab],
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedTab,
          onDestinationSelected: controller.changeTab,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: 'home'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.search_outlined),
              selectedIcon: const Icon(Icons.search),
              label: 'search'.tr,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: 'profile'.tr,
            ),
          ],
        ),
      );
    });
  }
}

/// A warm illustrated masthead used only while the Home tab is selected.
/// Search and Profile keep the original app bar unchanged.
class _HomeStorybookHeader extends StatelessWidget
    implements PreferredSizeWidget {
  final int streak;

  const _HomeStorybookHeader({required this.streak});

  @override
  Size get preferredSize => const Size.fromHeight(112);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 76,
      centerTitle: false,
      titleSpacing: 18,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      flexibleSpace: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF4DE), Color(0xFFF9DFC0), Color(0xFFF4CFAF)],
          ),
        ),
        child: CustomPaint(painter: _HeaderOrnamentPainter()),
      ),
      title: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.brightOrange, AppColors.maroon],
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: .72)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.maroon.withValues(alpha: .22),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.auto_stories_rounded, color: Colors.white, size: 25),
                Positioned(
                  right: 5,
                  top: 5,
                  child: Icon(
                    Icons.auto_awesome,
                    color: AppColors.gold,
                    size: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              'app_title'.tr,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.display(
                Get.locale,
                base: const TextStyle(
                  color: AppColors.maroonDeep,
                  fontSize: 20,
                  height: .98,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.25,
                ),
              ),
            ),
          ),
        ],
      ),
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: 12),
          child: LanguageToggleButton(),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(36),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 15, 10),
          child: Row(
            children: [
              Expanded(child: _StorybookDivider()),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: LotusIcon(size: 17, color: AppColors.maroon),
              ),
              const Expanded(child: _StorybookDivider()),
              const SizedBox(width: 12),
              StreakPill(days: streak, iconSize: 17, homeStyle: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _StorybookDivider extends StatelessWidget {
  const _StorybookDivider();

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          AppColors.maroon.withValues(alpha: 0),
          AppColors.maroon.withValues(alpha: .32),
        ],
      ),
    ),
  );
}

class _HeaderOrnamentPainter extends CustomPainter {
  const _HeaderOrnamentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.maroon.withValues(alpha: .07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              AppColors.gold.withValues(alpha: .20),
              AppColors.gold.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(center: Offset(size.width * .82, 10), radius: 92),
          );
    canvas.drawCircle(Offset(size.width * .82, 10), 92, glow);
    final center = Offset(size.width - 20, 28);
    for (var radius = 22.0; radius <= 74; radius += 17) {
      canvas.drawCircle(center, radius, line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final languageService = Get.find<LanguageService>();
    final progressService = Get.find<ProgressService>();

    return Obx(() {
      languageService.currentLocale.value;
      final story = bahubaliStory();
      // Read inside the Obx so finishing (or abandoning) a story flips the
      // card between its "Read" and "Continue Reading" states right away.
      final resumeAt = progressService.readerPositions[story.id];
      final comicResumeAt = progressService.comicPositions[story.id];

      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFAF1), AppColors.cream, Color(0xFFF9EBD8)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _HomeAtmospherePainter()),
              ),
            ),
            SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 34),
                children: [
                  StoryCard(
                    story: story,
                    homeHero: true,
                    resumeAt: resumeAt,
                    comicResumeAt: comicResumeAt,
                    comicPageCount: bahubaliComicPageCount,
                    onRead: () => Get.to(() => StoryReaderScreen()),
                    onComic: () => Get.to(() => ComicReaderScreen()),
                    onStartOver: () {
                      progressService.clearReaderPosition(story.id);
                      Get.to(() => StoryReaderScreen());
                    },
                    onStartOverComic: () {
                      progressService.clearComicPosition(story.id);
                      Get.to(() => ComicReaderScreen());
                    },
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
                    decoration: BoxDecoration(
                      color: AppColors.maroonDeep.withValues(alpha: .055),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.maroon.withValues(alpha: .10),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.maroon,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 17,
                            color: AppColors.gold,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            'more_stories_soon'.tr,
                            style: AppFonts.display(
                              Get.locale,
                              base: const TextStyle(
                                color: AppColors.maroonDeep,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  LockedStoryCard(title: 'coming_soon_1'.tr),
                  const SizedBox(height: 12),
                  LockedStoryCard(title: 'coming_soon_2'.tr),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Low-opacity temple and sunrise shapes make the Home background feel like
/// an illustrated endpaper while keeping all copy easy to read.
class _HomeAtmospherePainter extends CustomPainter {
  const _HomeAtmospherePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sunCenter = Offset(size.width * .12, 82);
    final sun = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.gold.withValues(alpha: .16),
          AppColors.saffron.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 105));
    canvas.drawCircle(sunCenter, 105, sun);

    final temple = Paint()
      ..color = AppColors.maroon.withValues(alpha: .032)
      ..style = PaintingStyle.fill;
    final baseline = size.height - 8;
    final path = Path()
      ..moveTo(0, baseline)
      ..lineTo(0, baseline - 54)
      ..lineTo(size.width * .14, baseline - 54)
      ..lineTo(size.width * .18, baseline - 83)
      ..lineTo(size.width * .22, baseline - 54)
      ..lineTo(size.width * .40, baseline - 54)
      ..lineTo(size.width * .45, baseline - 102)
      ..lineTo(size.width * .50, baseline - 54)
      ..lineTo(size.width * .73, baseline - 54)
      ..lineTo(size.width * .78, baseline - 76)
      ..lineTo(size.width * .83, baseline - 54)
      ..lineTo(size.width, baseline - 54)
      ..lineTo(size.width, baseline)
      ..close();
    canvas.drawPath(path, temple);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
