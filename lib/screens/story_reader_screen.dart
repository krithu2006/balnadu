import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../models/story.dart';
import '../models/story_chapter.dart';
import '../models/story_page.dart';
import '../services/audio_player_service.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chapter_complete_card.dart';
import '../widgets/decorations.dart';
import '../widgets/glossary_text.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

class ReaderController extends GetxController {
  final PageFlipViewController flipController = PageFlipViewController();
  final RxInt currentPage = 0.obs;

  /// Audio path for each page, indexed like [Story.pages]. Populated by the
  /// screen so the controller doesn't need to hold the whole Story.
  List<String?> pageAudioPaths = const [];

  /// Chapter number of each page, indexed like [Story.pages], and how many
  /// chapters there are. Same idea as [pageAudioPaths] — chapter *numbers*
  /// are locale-independent, so this survives a language toggle unchanged.
  List<int> pageChapters = const [];
  int chapterCount = 0;

  /// Chapter whose "Chapter Complete" card is currently up, or null.
  final RxnInt chapterJustCompleted = RxnInt();

  /// Chapters the child has already been offered a break at, so flipping
  /// back to re-read a scene doesn't pop the same card up again.
  final Set<int> _acknowledgedChapters = {};

  /// Scene the reader opens on — the furthest one previously reached.
  late final int initialPage;

  /// Set by the screen: what "Continue" does at the end of the last chapter.
  VoidCallback? onStoryFinished;

  static const String storyId = 'bahubali_shravanabelagola';

  DateTime? _openedAt;
  Worker? _narrationWorker;

  AudioPlayerService get _audio => Get.find<AudioPlayerService>();
  SettingsService get _settings => Get.find<SettingsService>();
  ProgressService get _progress => Get.find<ProgressService>();

  String? get _currentAudioPath =>
      currentPage.value < pageAudioPaths.length
          ? pageAudioPaths[currentPage.value]
          : null;

  int get pageCount => pageChapters.length;

  /// True when [index] is the last scene of its chapter — where the reader
  /// offers a break. The final scene of the story counts too, so the last
  /// chapter gets its moment before the quiz.
  bool isChapterEnd(int index) {
    if (index < 0 || index >= pageChapters.length) return false;
    if (index == pageChapters.length - 1) return true;
    return pageChapters[index] != pageChapters[index + 1];
  }

  bool canFlipForwardFrom(int index) =>
      !isChapterEnd(index) ||
      _acknowledgedChapters.contains(pageChapters[index]);

  void onForwardBlocked(int index) {
    _audio.stop();
    chapterJustCompleted.value = pageChapters[index];
  }

  /// "Continue" on the Chapter Complete card: remember that this chapter's
  /// card has been seen, then carry on (or hand over to the quiz).
  void continueAfterChapter() {
    final chapter = chapterJustCompleted.value;
    if (chapter == null) return;
    _acknowledgedChapters.add(chapter);
    chapterJustCompleted.value = null;
    if (currentPage.value >= pageCount - 1) {
      finishStory();
    } else {
      flipController.flipNext();
    }
  }

  /// "Take a Break": the chapter is done, so resume at the start of the next
  /// one rather than making the child re-read the scene they just finished.
  void takeABreak() {
    final next = currentPage.value + 1;
    if (next < pageCount) _progress.saveReaderPosition(storyId, next);
    chapterJustCompleted.value = null;
    Get.back();
  }

  /// The story has been read through — drop the resume point so the Home
  /// card offers a fresh read again, then move on to the quiz.
  void finishStory() {
    _progress.clearReaderPosition(storyId);
    onStoryFinished?.call();
  }

  @override
  void onInit() {
    super.onInit();
    _openedAt = DateTime.now();
    initialPage = Get.find<ProgressService>().readerPosition(storyId);
    currentPage.value = initialPage;

    // Turning narration off mid-read should silence playback immediately,
    // not just hide the button.
    _narrationWorker = ever<bool>(_settings.audioNarrationEnabled, (enabled) {
      if (!enabled) _audio.stop();
    });

    // Deferred to post-frame: onInit runs mid-build (as part of Get.put
    // inside StoryReaderScreen's constructor), and a badge unlock here would
    // try to show a dialog before the overlay exists yet.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<ProgressService>().recordStoryOpened();
      _maybeAutoplay();
    });
  }

  @override
  void onClose() {
    _narrationWorker?.dispose();
    _audio.stop();
    final opened = _openedAt;
    if (opened != null) {
      Get.find<ProgressService>()
          .addReadingTime(DateTime.now().difference(opened));
    }
    super.onClose();
  }

  void onPageChanged(int index) {
    currentPage.value = index;
    _progress.saveReaderPosition(storyId, index);
    _audio.stop();
    _maybeAutoplay();
  }

  void _maybeAutoplay() {
    final path = _currentAudioPath;
    if (path == null) return;
    if (!_settings.audioNarrationEnabled.value) return;
    if (!_settings.autoplayNarration.value) return;
    _audio.playAsset(path);
  }

  /// Play/pause narration for the current page. Narration assets don't ship
  /// yet, so a page with no audio says so plainly rather than offering a
  /// play button that silently does nothing.
  Future<void> toggleNarration() async {
    final path = _currentAudioPath;
    if (path == null) {
      Get.snackbar(
        'narration_unavailable_title'.tr,
        'narration_unavailable_message'.tr,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.maroon,
        colorText: Colors.white,
        margin: const EdgeInsets.all(14),
        borderRadius: 18,
        duration: const Duration(seconds: 2),
      );
      return;
    }
    if (_audio.currentAssetPath.value != path) {
      await _audio.playAsset(path);
    } else if (_audio.isPlaying.value) {
      await _audio.pause();
    } else {
      await _audio.resume();
    }
  }
}

class StoryReaderScreen extends StatelessWidget {
  StoryReaderScreen({super.key});

  final ReaderController controller = Get.put(ReaderController());
  final LanguageService languageService = Get.find<LanguageService>();

  void _goToQuiz() => Get.off(() => const QuizIntroScreen());

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      languageService.currentLocale.value;
      final story = bahubaliStory();
      final pageCount = story.pages.length;
      controller.pageAudioPaths =
          story.pages.map((p) => p.audioPath).toList(growable: false);
      controller.pageChapters =
          story.pages.map((p) => p.chapter).toList(growable: false);
      controller.chapterCount = story.chapters.length;
      controller.onStoryFinished = _goToQuiz;

      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          title: Text(
            story.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: LanguageToggleButton(),
            ),
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.cream, Color(0xFFF6E7D0)],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                        child: _BookStack(
                          story: story,
                          controller: controller,
                          pageCount: pageCount,
                        ),
                      ),
                    ),
                    Obx(
                      () => _PageIndicator(
                        story: story,
                        current: controller.currentPage.value,
                        total: pageCount,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
                // Sits above the book so a chapter break is a real pause the
                // child has to answer, not something they can flip past.
                Obx(() {
                  final chapter = controller.chapterJustCompleted.value;
                  if (chapter == null) return const SizedBox.shrink();
                  return Positioned.fill(
                    child: ChapterCompleteCard(
                      chapter: story.chapters.firstWhere(
                        (c) => c.number == chapter,
                        orElse: () =>
                            StoryChapter(number: chapter, title: ''),
                      ),
                      chapterCount: story.chapters.length,
                      isFinalChapter: chapter == story.chapters.length,
                      onContinue: controller.continueAfterChapter,
                      onTakeABreak: controller.takeABreak,
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// The book: a couple of offset "pages" peeking out behind for depth, the
/// live [PageFlipView], and the prev/next controls layered above so their
/// taps win the hit-test against the drag detector.
class _BookStack extends StatefulWidget {
  final Story story;
  final ReaderController controller;
  final int pageCount;

  const _BookStack({
    required this.story,
    required this.controller,
    required this.pageCount,
  });

  @override
  State<_BookStack> createState() => _BookStackState();
}

class _BookStackState extends State<_BookStack> {
  /// How many scenes either side of the current one to keep decoded.
  static const _precacheRadius = 2;

  final Set<int> _precached = {};
  Worker? _pageWorker;

  @override
  void initState() {
    super.initState();
    // Re-warm as the child moves through the book.
    _pageWorker = ever<int>(widget.controller.currentPage, (_) {
      if (mounted) _precacheWindow();
    });
  }

  @override
  void dispose() {
    _pageWorker?.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precacheWindow();
  }

  /// Warms the illustrations around the current scene so a page turn never
  /// waits on a decode. Deliberately a window rather than all 17 at once —
  /// full-size scene art decoded 17-deep would dominate the image cache.
  void _precacheWindow() {
    final pages = widget.story.pages;
    final current = widget.controller.currentPage.value;
    final from = (current - _precacheRadius).clamp(0, pages.length - 1);
    final to = (current + _precacheRadius).clamp(0, pages.length - 1);
    for (var i = from; i <= to; i++) {
      if (!_precached.add(i)) continue;
      precacheImage(
        StoryImage.providerFor(pages[i].imagePath),
        context,
        onError: (_, _) {}, // missing art falls back to the placeholder
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final controller = widget.controller;
    final pageCount = widget.pageCount;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(top: 12, left: 12, right: -6, bottom: -6,
            child: _pageEdgeLayer(0.45)),
        Positioned(top: 6, left: 6, right: -3, bottom: -3,
            child: _pageEdgeLayer(0.7)),
        Positioned.fill(
          child: PageFlipView(
            controller: controller.flipController,
            onPageChanged: controller.onPageChanged,
            onPastLastPage: controller.finishStory,
            initialPage: controller.initialPage,
            canFlipForwardFrom: controller.canFlipForwardFrom,
            onForwardBlocked: controller.onForwardBlocked,
            pages: story.pages
                .map<Widget>(
                  (StoryPage p) => _BookPageContent(
                    page: p,
                    audioButton: Obx(() {
                      final settings = Get.find<SettingsService>();
                      if (!settings.audioNarrationEnabled.value) {
                        return const SizedBox.shrink();
                      }
                      final audio = Get.find<AudioPlayerService>();
                      return _AudioButton(
                        isPlaying: audio.isPlaying.value &&
                            audio.currentAssetPath.value == p.audioPath,
                        hasAudio: p.audioPath != null,
                        onTap: controller.toggleNarration,
                      );
                    }),
                  ),
                )
                .toList(),
          ),
        ),
        Positioned(
          left: -6,
          bottom: 14,
          child: Obx(
            () => AnimatedOpacity(
              opacity: controller.currentPage.value > 0 ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: controller.currentPage.value == 0,
                child: _ArrowButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: controller.flipController.flipPrevious,
                  isPrimary: false,
                  semanticLabel: 'previous'.tr,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: -6,
          bottom: 14,
          child: Obx(() {
            final isLast = controller.currentPage.value == pageCount - 1;
            return _ArrowButton(
              // Always goes through flipNext so the chapter gate gets its
              // say — including on the final scene, where the last chapter's
              // card comes before the quiz.
              icon: isLast
                  ? Icons.auto_awesome_rounded
                  : Icons.chevron_right_rounded,
              onTap: controller.flipController.flipNext,
              isPrimary: true,
              semanticLabel: isLast ? 'take_quiz'.tr : 'next'.tr,
            );
          }),
        ),
      ],
    );
  }

  Widget _pageEdgeLayer(double opacity) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.creamCard.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.maroon.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
      );
}

/// One book page: illustration on top ~60%, then the scene title and body
/// text on a parchment-textured lower half, inside a decorative frame.
class _BookPageContent extends StatelessWidget {
  final StoryPage page;
  final Widget audioButton;

  const _BookPageContent({required this.page, required this.audioButton});

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.parchment,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.maroon.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      // Outer decorative frame: a warm rule inset from the page edge, the way
      // a storybook page is ruled.
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: AppColors.saffronDeep.withValues(alpha: 0.35),
              width: 1.4,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 11,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StoryImage(imagePath: page.imagePath),
                      Positioned(bottom: 10, right: 10, child: audioButton),
                    ],
                  ),
                ),
                _ChapterDivider(),
                // 11:9 rather than a strict 60/40 — at bedtime-story text size
                // the longest scene needs the extra room to fit without
                // scrolling.
                Expanded(
                  flex: 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const Positioned.fill(
                        child: ColoredBox(color: AppColors.parchment),
                      ),
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(painter: ParchmentPainter()),
                        ),
                      ),
                      Padding(
                        // Generous bottom inset so the body text never runs
                        // underneath the corner page arrows.
                        padding: const EdgeInsets.fromLTRB(22, 12, 22, 46),
                        // Obx, so changing Reader Text Size in Settings
                        // restyles the open page live. Reading textSize.value
                        // from a plain build() registers no subscription and
                        // the page never rebuilds.
                        child: Obx(() {
                          final size =
                              Get.find<SettingsService>().textSize.value;
                          // Kannada glyphs are taller and its translations run
                          // longer, so ease both down a step to keep a scene
                          // on one screen.
                          final k = AppFonts.isKannada(locale) ? 0.86 : 1.0;
                          return SingleChildScrollView(
                            child: Column(
                              children: [
                                Text(
                                  page.title,
                                  textAlign: TextAlign.center,
                                  style: AppFonts.display(
                                    locale,
                                    base: TextStyle(
                                      fontSize: size.titleSize * k,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.maroon,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                GlossaryText(
                                  text: page.text,
                                  textAlign: TextAlign.center,
                                  style: AppFonts.body(
                                    locale,
                                    base: TextStyle(
                                      fontSize: size.bodySize * k,
                                      height: 1.66,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Little ornamental rule between the illustration and the text.
class _ChapterDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 16,
      color: AppColors.parchment,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _rule(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LotusIcon(
              size: 11,
              color: AppColors.saffronDeep.withValues(alpha: 0.75),
            ),
          ),
          _rule(),
        ],
      ),
    );
  }

  Widget _rule() => Container(
        width: 46,
        height: 1.2,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.saffronDeep.withValues(alpha: 0.0),
              AppColors.saffronDeep.withValues(alpha: 0.55),
            ],
          ),
        ),
      );
}

/// Quiet dots + text, so it reads as status rather than a tappable control.
///
/// The dots cover the *current chapter* rather than all 17 scenes — a row of
/// seventeen is unreadable at this size, and a chapter is the unit a child is
/// actually working through. The line underneath gives the wider position.
class _PageIndicator extends StatelessWidget {
  final Story story;
  final int current; // 0-based
  final int total;

  const _PageIndicator({
    required this.story,
    required this.current,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final chapter = story.chapterAt(current);
    final indices = <int>[
      for (var i = 0; i < story.pages.length; i++)
        if (chapter == null || story.pages[i].chapter == chapter.number) i,
    ];

    final label = '${'page_label'.tr} ${current + 1} / $total';
    final chapterLabel = chapter == null
        ? label
        : '${'chapter_progress'.trParams({
              'n': '${chapter.number}',
              'total': '${story.chapters.length}',
            })}  ·  $label';

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final i in indices)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                height: 7,
                width: i == current ? 20 : 7,
                decoration: BoxDecoration(
                  color: i == current
                      ? AppColors.saffronDeep
                      : AppColors.maroon.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          chapterLabel,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.ink.withValues(alpha: 0.55),
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
        ),
      ],
    );
  }
}

/// Big, round, kid-friendly page arrow — 56dp, comfortably above the 48dp
/// minimum tap target.
class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;
  final String semanticLabel;

  const _ArrowButton({
    required this.icon,
    required this.onTap,
    required this.isPrimary,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    // Gradient + shadow live on a Container rather than Material.elevation,
    // so the fill and the drop shadow both render reliably.
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isPrimary ? null : Colors.white,
          gradient: isPrimary
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.brightOrange, AppColors.saffronDeep],
                )
              : null,
          border: isPrimary
              ? null
              : Border.all(
                  color: AppColors.saffron.withValues(alpha: 0.55),
                  width: 1.5,
                ),
          boxShadow: [
            BoxShadow(
              color: (isPrimary ? AppColors.saffronDeep : AppColors.maroon)
                  .withValues(alpha: isPrimary ? 0.45 : 0.22),
              blurRadius: isPrimary ? 14 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 56,
              child: Icon(
                icon,
                color: isPrimary ? Colors.white : AppColors.maroon,
                size: isPrimary ? 34 : 30,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AudioButton extends StatelessWidget {
  final bool isPlaying;

  /// False when this page has no narration asset. The button stays visible
  /// (so the Settings toggle has a visible effect) but reads as unavailable
  /// and explains itself on tap.
  final bool hasAudio;
  final VoidCallback onTap;

  const _AudioButton({
    required this.isPlaying,
    required this.hasAudio,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tint = hasAudio
        ? AppColors.saffronDeep
        : AppColors.ink.withValues(alpha: 0.35);

    return Semantics(
      button: true,
      label: hasAudio ? 'settings_audio_narration'.tr : 'narration_unavailable_title'.tr,
      child: Material(
        shape: const CircleBorder(),
        elevation: 4,
        child: Ink(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: hasAudio ? 0.94 : 0.75),
            border: Border.all(
              color: hasAudio
                  ? AppColors.saffron.withValues(alpha: 0.6)
                  : AppColors.ink.withValues(alpha: 0.18),
              width: 2,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 48,
              child: Icon(
                !hasAudio
                    ? Icons.volume_off_rounded
                    : (isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded),
                color: tint,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
