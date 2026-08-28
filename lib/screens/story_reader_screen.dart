import 'dart:async';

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
import '../widgets/glass.dart';
import '../widgets/chapter_complete_toast.dart';
import '../widgets/decorations.dart';
import '../widgets/glossary_text.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

class ReaderController extends GetxController {
  final String storyId;

  ReaderController(this.storyId);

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

  /// Chapter number whose completion toast is currently showing, or null.
  /// Purely an announcement — nothing in the reading flow waits on it.
  final RxnInt chapterCompleteToast = RxnInt();

  /// Chapters already announced this session, so flipping back and forth
  /// across a boundary doesn't re-fire the same toast.
  final Set<int> _announcedChapters = {};

  Timer? _toastTimer;

  /// Scene the reader opens on — the furthest one previously reached.
  late final int initialPage;

  /// Set by the screen: where to go once the last scene is read.
  VoidCallback? onStoryFinished;

  DateTime? _openedAt;
  Worker? _narrationWorker;

  AudioPlayerService get _audio => Get.find<AudioPlayerService>();
  SettingsService get _settings => Get.find<SettingsService>();
  ProgressService get _progress => Get.find<ProgressService>();

  String? get _currentAudioPath => currentPage.value < pageAudioPaths.length
      ? pageAudioPaths[currentPage.value]
      : null;

  int get pageCount => pageChapters.length;

  /// Announces the chapter left behind when a page turn crosses a chapter
  /// boundary. Called after the turn, so the toast rides in over the first
  /// scene of the *next* chapter rather than gating the way into it.
  ///
  /// Deliberately compares the chapter either side of the move rather than
  /// assuming a single-page step, and stays quiet when the reader is going
  /// backwards to re-read.
  void _maybeAnnounceChapterComplete(int from, int to) {
    if (to <= from) return;
    if (from < 0 || to >= pageChapters.length) return;
    final completed = pageChapters[from];
    if (completed == pageChapters[to]) return;
    if (!_announcedChapters.add(completed)) return;

    chapterCompleteToast.value = completed;
    _toastTimer?.cancel();
    _toastTimer = Timer(ChapterCompleteToast.visibleDuration, () {
      chapterCompleteToast.value = null;
    });
  }

  /// The story has been read through — drop the resume point so the Home
  /// card offers a fresh read again, then move on to the final quiz. The
  /// last chapter deliberately gets no completion toast: the quiz is the
  /// transition, and a toast would flash past on the way out.
  void finishStory() {
    _toastTimer?.cancel();
    chapterCompleteToast.value = null;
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
    _toastTimer?.cancel();
    _narrationWorker?.dispose();
    _audio.stop();
    final opened = _openedAt;
    if (opened != null) {
      Get.find<ProgressService>().addReadingTime(
        DateTime.now().difference(opened),
        storyId: storyId,
      );
    }
    super.onClose();
  }

  void onPageChanged(int index) {
    final previous = currentPage.value;
    currentPage.value = index;
    _progress.saveReaderPosition(storyId, index);
    _audio.stop();
    _maybeAutoplay();
    _maybeAnnounceChapterComplete(previous, index);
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
        backgroundColor: AppColors.maroonSurface,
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
  final String storyId;
  late final ReaderController controller;

  final LanguageService languageService = Get.find<LanguageService>();

  StoryReaderScreen({super.key, Story? story, String? storyId})
    : storyId = story?.id ?? storyId ?? 'bahubali' {
    controller = Get.put(ReaderController(this.storyId));
  }

  void _goToQuiz() => Get.off(() => QuizIntroScreen(storyId: storyId));

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      languageService.currentLocale.value;
      final story = storyForId(storyId);
      final pageCount = story.pages.length;
      controller.pageAudioPaths = story.pages
          .map((p) => p.audioPath)
          .toList(growable: false);
      controller.pageChapters = story.pages
          .map((p) => p.chapter)
          .toList(growable: false);
      controller.chapterCount = story.chapters.length;
      controller.onStoryFinished = _goToQuiz;

      return Scaffold(
        backgroundColor: AppColors.cream,
        appBar: glassAppBar(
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
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.cream, AppColors.parchmentDeep],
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
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: _BookStack(
                              story: story,
                              controller: controller,
                              pageCount: pageCount,
                            ),
                          ),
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
                // Rides above the book without blocking it: the page has
                // already turned into the next chapter by the time this
                // shows, and it dismisses itself.
                Positioned(
                  top: 8,
                  left: 18,
                  right: 18,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Obx(() {
                      final chapter = controller.chapterCompleteToast.value;
                      return ChapterCompleteToast(
                        chapterTitle: chapter == null
                            ? null
                            : story.chapters
                                  .firstWhere(
                                    (c) => c.number == chapter,
                                    orElse: () => StoryChapter(
                                      number: chapter,
                                      title: '',
                                    ),
                                  )
                                  .title,
                      );
                    }),
                  ),
                ),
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
      if (pages[i].layoutType == StoryPageLayout.textOnly) continue;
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
        Positioned(
          top: 12,
          left: 12,
          right: -6,
          bottom: -6,
          child: _pageEdgeLayer(0.45),
        ),
        Positioned(
          top: 6,
          left: 6,
          right: -3,
          bottom: -3,
          child: _pageEdgeLayer(0.7),
        ),
        Positioned.fill(
          child: PageFlipView(
            controller: controller.flipController,
            onPageChanged: controller.onPageChanged,
            onPastLastPage: controller.finishStory,
            initialPage: controller.initialPage,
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
                        isPlaying:
                            audio.isPlaying.value &&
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
                child: ReaderArrowButton(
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
            return ReaderArrowButton(
              // Always goes through flipNext, including on the final scene,
              // where it falls through to onPastLastPage and the quiz.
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
          color: AppColors.shadow.withValues(
            alpha: AppColors.isDark ? 0.32 : 0.1,
          ),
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
            color: AppColors.shadow.withValues(
              alpha: AppColors.isDark ? 0.6 : 0.2,
            ),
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
            child: switch (page.layoutType) {
              StoryPageLayout.illustrated => _IllustratedBookPage(
                page: page,
                audioButton: audioButton,
              ),
              StoryPageLayout.textOnly => _TextOnlyBookPage(
                page: page,
                audioButton: audioButton,
              ),
              StoryPageLayout.legacy => Column(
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
                        Positioned.fill(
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
                            final settings = Get.find<SettingsService>();
                            final size = settings.textSize.value;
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
                                      dyslexic:
                                          settings.dyslexiaFriendlyFont.value,
                                      base: TextStyle(
                                        fontSize: size.bodySize * k,
                                        height: settings
                                            .lineSpacing
                                            .value
                                            .heightMultiplier,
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
            },
          ),
        ),
      ),
    );
  }
}

/// Text-forward page with a deliberately smaller illustration. Wide readers
/// place the inset art beside the prose; narrow readers stack it above the
/// prose so neither the image nor the type becomes cramped.
class _IllustratedBookPage extends StatelessWidget {
  final StoryPage page;
  final Widget audioButton;

  const _IllustratedBookPage({required this.page, required this.audioButton});

  @override
  Widget build(BuildContext context) {
    return _ParchmentPageBackground(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 520) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 4,
                  child: _InsetIllustration(
                    imagePath: page.imagePath,
                    audioButton: audioButton,
                  ),
                ),
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmetric(vertical: 28),
                  color: AppColors.saffronDeep.withValues(alpha: .28),
                ),
                Expanded(flex: 6, child: _ProseText(page: page)),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 4,
                child: _InsetIllustration(
                  imagePath: page.imagePath,
                  audioButton: audioButton,
                ),
              ),
              _ChapterDivider(),
              Expanded(flex: 7, child: _ProseText(page: page)),
            ],
          );
        },
      ),
    );
  }
}

/// Image-free prose page. The existing lotus divider becomes the opening
/// motif and the text receives the complete reading surface.
class _TextOnlyBookPage extends StatelessWidget {
  final StoryPage page;
  final Widget audioButton;

  const _TextOnlyBookPage({required this.page, required this.audioButton});

  @override
  Widget build(BuildContext context) {
    return _ParchmentPageBackground(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: Column(
              children: [
                _ChapterDivider(),
                const SizedBox(height: 8),
                Expanded(child: _ProseText(page: page)),
              ],
            ),
          ),
          Positioned(top: 12, right: 12, child: audioButton),
        ],
      ),
    );
  }
}

class _InsetIllustration extends StatelessWidget {
  final String imagePath;
  final Widget audioButton;

  const _InsetIllustration({
    required this.imagePath,
    required this.audioButton,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.saffronDeep.withValues(alpha: .34),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(
                alpha: AppColors.isDark ? .34 : .12,
              ),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            fit: StackFit.expand,
            children: [
              StoryImage(imagePath: imagePath),
              Positioned(bottom: 8, right: 8, child: audioButton),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParchmentPageBackground extends StatelessWidget {
  final Widget child;

  const _ParchmentPageBackground({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: AppColors.parchment),
        const IgnorePointer(child: CustomPaint(painter: ParchmentPainter())),
        child,
      ],
    );
  }
}

class _ProseText extends StatelessWidget {
  final StoryPage page;

  const _ProseText({required this.page});

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;
    return Padding(
      // The bottom inset keeps prose clear of the page-turn arrows.
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 48),
      child: Obx(() {
        final settings = Get.find<SettingsService>();
        final size = settings.textSize.value;
        final k = AppFonts.isKannada(locale) ? .86 : 1.0;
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
              const SizedBox(height: 12),
              GlossaryText(
                text: page.text,
                textAlign: TextAlign.start,
                style: AppFonts.body(
                  locale,
                  dyslexic: settings.dyslexiaFriendlyFont.value,
                  base: TextStyle(
                    fontSize: size.bodySize * k,
                    height: settings.lineSpacing.value.heightMultiplier,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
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
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppColors.inkSoft,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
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
      label: hasAudio
          ? 'settings_audio_narration'.tr
          : 'narration_unavailable_title'.tr,
      child: Material(
        shape: const CircleBorder(),
        elevation: 4,
        child: Ink(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.creamCard.withValues(
              alpha: hasAudio ? 0.94 : 0.75,
            ),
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
