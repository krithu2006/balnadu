import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_comic.dart';
import '../data/sample_stories.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/daily_quote_card.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          Get.find<LanguageService>().currentLocale.value;
          return Text('app_title'.tr);
        }),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: LanguageToggleButton(),
          ),
        ],
      ),
      // Faint lotus/mandala watermarks sit behind every tab for warmth.
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: LotusWatermarkPainter()),
            ),
          ),
          Obx(() => tabs[controller.tabIndex.value]),
        ],
      ),
      bottomNavigationBar: Obx(
        () => NavigationBar(
          selectedIndex: controller.tabIndex.value,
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
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final languageService = Get.find<LanguageService>();
    final progressService = Get.find<ProgressService>();

    return Obx(() {
      languageService.currentLocale.value;
      final streak = progressService.currentStreak.value;
      final story = bahubaliStory();
      // Read inside the Obx so finishing (or abandoning) a story flips the
      // card between its "Read" and "Continue Reading" states right away.
      final resumeAt = progressService.readerPositions[story.id];
      final comicResumeAt = progressService.comicPositions[story.id];

      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: StreakPill(days: streak, iconSize: 18),
            ),
            const SizedBox(height: 12),
            const DailyQuoteCard(),
            const SizedBox(height: 26),
            StoryCard(
              story: story,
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
            const SizedBox(height: 30),
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 17,
                  color: AppColors.ink.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'more_stories_soon'.tr,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.ink.withValues(alpha: 0.55),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LockedStoryCard(title: 'coming_soon_1'.tr),
            const SizedBox(height: 12),
            LockedStoryCard(title: 'coming_soon_2'.tr),
          ],
        ),
      );
    });
  }
}
