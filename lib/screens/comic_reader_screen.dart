import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/sample_comic.dart';
import '../data/sample_stories.dart';
import '../models/comic_page.dart';
import '../models/story_chapter.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chapter_complete_card.dart';
import '../widgets/decorations.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

/// Drives the Comic Reader the same way [ReaderController] drives the Story
/// Reader — chapter gate, resume position, page-turn bookkeeping — but reads
/// and writes [ProgressService]'s comic-specific storage, so a child can be
/// mid-way through both readers at once without either losing its place.
///
/// A "page" here is one full comic page (three panels of art in one image),
/// so this counts to 14, not to the 17 scenes the Story Reader counts.
class ComicController extends GetxController {
  final PageFlipViewController flipController = PageFlipViewController();
  final RxInt currentPage = 0.obs;

  /// Chapter number of each comic page, indexed like the page list, and how
  /// many chapters there are.
  List<int> pageChapters = const [];
  int chapterCount = 0;

  final RxnInt chapterJustCompleted = RxnInt();
  final Set<int> _acknowledgedChapters = {};

  late final int initialPage;

  /// Set by the screen: what "Continue" does at the end of the last chapter.
  VoidCallback? onComicFinished;

  static const String storyId = 'bahubali_shravanabelagola';

  DateTime? _openedAt;

  ProgressService get _progress => Get.find<ProgressService>();

  int get pageCount => pageChapters.length;

  bool isChapterEnd(int index) {
    if (index < 0 || index >= pageChapters.length) return false;
    if (index == pageChapters.length - 1) return true;
    return pageChapters[index] != pageChapters[index + 1];
  }

  bool canFlipForwardFrom(int index) =>
      !isChapterEnd(index) ||
      _acknowledgedChapters.contains(pageChapters[index]);

  void onForwardBlocked(int index) {
    chapterJustCompleted.value = pageChapters[index];
  }

  void continueAfterChapter() {
    final chapter = chapterJustCompleted.value;
    if (chapter == null) return;
    _acknowledgedChapters.add(chapter);
    chapterJustCompleted.value = null;
    if (currentPage.value >= pageCount - 1) {
      finishComic();
    } else {
      flipController.flipNext();
    }
  }

  void takeABreak() {
    final next = currentPage.value + 1;
    if (next < pageCount) _progress.saveComicPosition(storyId, next);
    chapterJustCompleted.value = null;
    Get.back();
  }

  void finishComic() {
    _progress.clearComicPosition(storyId);
    onComicFinished?.call();
  }

  @override
  void onInit() {
    super.onInit();
    _openedAt = DateTime.now();
    initialPage = Get.find<ProgressService>().comicPosition(storyId);
    currentPage.value = initialPage;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.find<ProgressService>().recordStoryOpened();
    });
  }

  @override
  void onClose() {
    final opened = _openedAt;
    if (opened != null) {
      Get.find<ProgressService>().addReadingTime(
        DateTime.now().difference(opened),
      );
    }
    super.onClose();
  }

  void onPageChanged(int index) {
    currentPage.value = index;
    _progress.saveComicPosition(storyId, index);
  }
}

class ComicReaderScreen extends StatelessWidget {
  ComicReaderScreen({super.key});

  final ComicController controller = Get.put(ComicController());
  final LanguageService languageService = Get.find<LanguageService>();

  void _goToQuiz() => Get.off(() => const QuizIntroScreen());

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      languageService.currentLocale.value;
      final story = bahubaliStory();
      final pages = bahubaliComicPages();
      controller.pageChapters = pages
          .map((p) => p.chapter)
          .toList(growable: false);
      controller.chapterCount = story.chapters.length;
      controller.onComicFinished = _goToQuiz;

      return Scaffold(
        backgroundColor: AppColors.ink,
        appBar: AppBar(
          backgroundColor: AppColors.ink,
          iconTheme: const IconThemeData(color: Colors.white),
          title: Text(
            story.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 12),
              child: LanguageToggleButton(),
            ),
          ],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: _ComicBookStack(
                        pages: pages,
                        controller: controller,
                      ),
                    ),
                  ),
                  Obx(
                    () => _ComicPageIndicator(
                      pages: pages,
                      chapters: story.chapters,
                      current: controller.currentPage.value,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
              Obx(() {
                final chapter = controller.chapterJustCompleted.value;
                if (chapter == null) return const SizedBox.shrink();
                return Positioned.fill(
                  child: ChapterCompleteCard(
                    chapter: story.chapters.firstWhere(
                      (c) => c.number == chapter,
                      orElse: () => StoryChapter(number: chapter, title: ''),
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
      );
    });
  }
}

/// The comic "book": the live [PageFlipView] full of pages, plus prev/next
/// controls layered above so their taps win the hit-test against the drag
/// detector — same structure as the Story Reader's book stack.
class _ComicBookStack extends StatefulWidget {
  final List<ComicPage> pages;
  final ComicController controller;

  const _ComicBookStack({required this.pages, required this.controller});

  @override
  State<_ComicBookStack> createState() => _ComicBookStackState();
}

class _ComicBookStackState extends State<_ComicBookStack> {
  /// One page either side, not two. A comic page is a single large image
  /// carrying three panels, so each one costs several times what a Story
  /// Reader scene does — warming five of them at once is a lot of decoded
  /// bitmap for a page turn that only ever needs the neighbour.
  static const _precacheRadius = 1;

  final Set<int> _precached = {};
  Worker? _pageWorker;

  /// Width, in raw pixels, to decode page art at.
  ///
  /// The source pages are 1024x1536; drawn on a phone the page is only a few
  /// hundred logical pixels wide. Decoding at full size would hold roughly
  /// 6MB of bitmap per page for no visible gain, so both the precache and the
  /// on-screen [Image.asset] decode to the size actually drawn.
  /// `allowUpscaling: false` (the default under the hood) means this never
  /// enlarges art that is already smaller than the target.
  int get _decodeWidth {
    final media = MediaQuery.of(context);
    return (media.size.width * media.devicePixelRatio).round().clamp(1, 4096);
  }

  @override
  void initState() {
    super.initState();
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

  void _precacheWindow() {
    final pages = widget.pages;
    final current = widget.controller.currentPage.value;
    final from = (current - _precacheRadius).clamp(0, pages.length - 1);
    final to = (current + _precacheRadius).clamp(0, pages.length - 1);
    final width = _decodeWidth;
    for (var i = from; i <= to; i++) {
      if (!_precached.add(i)) continue;
      precacheImage(
        // Must match how _ComicPageArt resolves the same file, or the warmed
        // entry sits in the cache unused and the page decodes a second time.
        ResizeImage(
          StoryImage.providerFor(pages[i].imagePath),
          width: width,
          allowUpscaling: false,
        ),
        context,
        onError: (_, _) {}, // missing art falls back to the panel placeholder
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.pages;
    final controller = widget.controller;
    final pageCount = pages.length;
    final width = _decodeWidth;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: PageFlipView(
            controller: controller.flipController,
            onPageChanged: controller.onPageChanged,
            onPastLastPage: controller.finishComic,
            initialPage: controller.initialPage,
            canFlipForwardFrom: controller.canFlipForwardFrom,
            onForwardBlocked: controller.onForwardBlocked,
            pages: pages
                .map<Widget>(
                  (page) => _ComicPageView(page: page, decodeWidth: width),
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
}

/// One full comic page: the three-panel artwork, with each panel's captions
/// and speech bubbles laid over the matching third of it.
///
/// The art is pinned to [comicPageAspectRatio] and *centred*, never cropped.
/// That is the whole trick behind the overlays lining up: because the box is
/// exactly the image's shape, a third of the box is a third of the image, so
/// the middle panel's caption really does sit on the middle panel. Letting
/// `BoxFit.cover` crop the art here would slide every overlay onto the wrong
/// panel.
class _ComicPageView extends StatelessWidget {
  final ComicPage page;

  /// Raw-pixel width to decode the page art at — see `_decodeWidth`.
  final int decodeWidth;

  const _ComicPageView({required this.page, required this.decodeWidth});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: page.aspectRatio,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.black, width: 4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _ComicPageArt(
                  imagePath: page.imagePath,
                  decodeWidth: decodeWidth,
                ),
                if (page.layout == ComicPageLayout.threePanels)
                  Column(
                    children: [
                      for (final panel in page.panels)
                        Expanded(child: _PanelZone(panel: panel)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The page artwork, falling back to a three-panel placeholder while the real
/// `comic_page_N.png` files haven't been dropped in yet — so caption and
/// bubble placement can be checked against the panel boundaries right away.
class _ComicPageArt extends StatelessWidget {
  final String imagePath;
  final int decodeWidth;

  const _ComicPageArt({required this.imagePath, required this.decodeWidth});

  @override
  Widget build(BuildContext context) => Image.asset(
    imagePath,
    fit: BoxFit.contain,
    // Decode to the size actually drawn rather than the file's full
    // resolution; see `_decodeWidth` on the book stack.
    cacheWidth: decodeWidth,
    errorBuilder: (_, _, _) => const _PlaceholderComicPage(),
  );
}

/// Stand-in page art: three stacked panels with black gutters, exactly the
/// layout the generated pages use. Deliberately plain — it exists to make the
/// panel boundaries visible, and disappears the moment a real page ships.
class _PlaceholderComicPage extends StatelessWidget {
  const _PlaceholderComicPage();

  static const _panelTints = [
    [AppColors.saffron, AppColors.maroon],
    [AppColors.maroon, AppColors.ink],
    [AppColors.saffronDeep, AppColors.maroonDeep],
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Column(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 5),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _panelTints[i],
                  ),
                ),
                child: Center(
                  child: Text(
                    'PANEL ${i + 1}',
                    style: GoogleFonts.bangers(
                      fontSize: 24,
                      letterSpacing: 2,
                      color: Colors.white.withValues(alpha: 0.30),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The text overlaid on one panel of the page.
///
/// Every child is positioned relative to *this* zone, so an anchor of
/// `topLeft` means the top-left of this panel, not of the page. Widths are
/// fractions of the zone rather than fixed pixels because a panel is only a
/// third of a page tall and roughly twice as wide as it is tall — fixed sizes
/// that look right on a phone swamp the panel on a tablet.
class _PanelZone extends StatelessWidget {
  final ComicPanel panel;

  const _PanelZone({required this.panel});

  /// Keeps overlays clear of the black gutters drawn into the artwork.
  static const _inset = 7.0;

  @override
  Widget build(BuildContext context) {
    if (panel.captions.isEmpty && panel.speechBubbles.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        // Keep lettering in compact edge bands. The visual centre of each
        // panel is intentionally reserved for faces and the main action.
        final scale = (width / _referenceWidth).clamp(0.80, 1.45);
        final hasBoth =
            panel.captions.isNotEmpty && panel.speechBubbles.isNotEmpty;
        final maxOverlayHeight = height * (hasBoth ? .25 : .30);
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final bubble in panel.speechBubbles)
              _anchored(
                bubble.position,
                maxWidth: width * bubble.maxWidthFactor,
                maxHeight: maxOverlayHeight,
                child: _ComicBubble(
                  bubble: bubble,
                  scale: scale * bubble.textScale,
                ),
              ),
            if (panel.captions.isNotEmpty)
              _anchored(
                panel.captionAnchor,
                maxWidth: width * panel.captionWidthFactor,
                maxHeight: maxOverlayHeight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final caption in panel.captions)
                      _CaptionBox(
                        text: caption,
                        scale: scale * panel.captionTextScale,
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  /// Panel width the type sizes below were chosen against — a comic page on a
  /// typical phone, where the page is as wide as the screen allows.
  static const _referenceWidth = 360.0;

  static Alignment _alignment(PanelAnchor anchor) => switch (anchor) {
    PanelAnchor.topLeft => Alignment.topLeft,
    PanelAnchor.topCenter => Alignment.topCenter,
    PanelAnchor.topCenterRight => const Alignment(.32, -1),
    PanelAnchor.topRight => Alignment.topRight,
    PanelAnchor.bottomLeft => Alignment.bottomLeft,
    PanelAnchor.bottomCenter => Alignment.bottomCenter,
    PanelAnchor.bottomCenterRight => const Alignment(.70, 1),
    PanelAnchor.bottomRight => Alignment.bottomRight,
  };

  Widget _anchored(
    PanelAnchor anchor, {
    required double maxWidth,
    required double maxHeight,
    required Widget child,
  }) {
    final alignment = _alignment(anchor);
    return Positioned.fill(
      child: Padding(
        padding: const EdgeInsets.all(_inset),
        child: Align(
          alignment: alignment,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth,
              maxHeight: maxHeight,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: alignment,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A classic rectangular narration box: parchment fill, ink border, drop
/// shadow, readable serif type. Sized down from a full-bleed panel's caption —
/// there is only a third of a page to play with here.
class _CaptionBox extends StatelessWidget {
  final String text;
  final double scale;

  const _CaptionBox({required this.text, required this.scale});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 3 * scale),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 5 * scale,
            offset: Offset(1 * scale, 2 * scale),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 7 * scale,
              vertical: 4 * scale,
            ),
            decoration: BoxDecoration(
              color: AppColors.parchment.withValues(alpha: .82),
              border: Border.all(
                color: Colors.black.withValues(alpha: .36),
                width: 1,
              ),
            ),
            child: Text(
              text,
              style: GoogleFonts.lora(
                fontSize: 10 * scale,
                height: 1.16,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: AppColors.ink,
                shadows: [
                  Shadow(
                    color: Colors.white.withValues(alpha: .65),
                    blurRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A real comic speech bubble: rounded body with a pointed tail, pinned to one
/// corner of its panel zone with the tail aimed back into the panel — toward
/// where the speaker is drawn.
class _ComicBubble extends StatelessWidget {
  final SpeechBubble bubble;
  final double scale;

  const _ComicBubble({required this.bubble, required this.scale});

  bool get _tailOnBottom =>
      bubble.tail == BubbleTail.bottomLeft ||
      bubble.tail == BubbleTail.bottomRight;

  bool get _tailOnRight =>
      bubble.tail == BubbleTail.topRight ||
      bubble.tail == BubbleTail.bottomRight;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(13 * scale),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
        child: CustomPaint(
          painter: _BubbleShapePainter(
            tailOnRight: _tailOnRight,
            tailOnBottom: _tailOnBottom,
            scale: scale,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              8 * scale,
              (_tailOnBottom ? 5 : 11) * scale,
              8 * scale,
              (_tailOnBottom ? 11 : 5) * scale,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bubble.character.toUpperCase(),
                  style: GoogleFonts.baloo2(
                    fontSize: 7 * scale,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .2,
                    color: AppColors.maroon,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  bubble.line,
                  style: GoogleFonts.bangers(
                    fontSize: 11 * scale,
                    height: 1,
                    color: AppColors.ink,
                    letterSpacing: .15,
                    shadows: [
                      Shadow(
                        color: Colors.white.withValues(alpha: .65),
                        blurRadius: 1,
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

/// Draws the bubble's rounded body fused with a small pointed tail as one
/// silhouette, so there's no seam where the two shapes meet.
class _BubbleShapePainter extends CustomPainter {
  /// Which side (of the bubble's *inner* edge, toward the panel's centre)
  /// the tail points from.
  final bool tailOnRight;
  final bool tailOnBottom;

  /// Matches the lettering's scale so the tail keeps its proportions.
  final double scale;

  _BubbleShapePainter({
    required this.tailOnRight,
    required this.tailOnBottom,
    required this.scale,
  });

  static const _tailSpan = 15.0;
  static const _tailDrop = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final drop = _tailDrop * scale;
    final bodyTop = tailOnBottom ? 0.0 : drop;
    final bodyBottom = tailOnBottom ? size.height - drop : size.height;
    final bodyRect = Rect.fromLTRB(0, bodyTop, size.width, bodyBottom);
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(bodyRect, Radius.circular(13 * scale)),
      );

    // Tail sits on the inner third of the bubble, pointing further inward.
    final span = _tailSpan * scale;
    final baseX = tailOnRight ? size.width * 0.60 : size.width * 0.14;
    final tipX = tailOnRight ? size.width * 0.90 : size.width * -0.12;
    final tail = Path();
    if (tailOnBottom) {
      tail.moveTo(baseX, bodyRect.bottom - 1);
      tail.lineTo(baseX + span, bodyRect.bottom - 1);
      tail.lineTo(tipX, size.height);
    } else {
      tail.moveTo(baseX, bodyRect.top + 1);
      tail.lineTo(baseX + span, bodyRect.top + 1);
      tail.lineTo(tipX, 0);
    }
    tail.close();

    final silhouette = Path.combine(PathOperation.union, body, tail);
    canvas.drawPath(
      silhouette,
      Paint()..color = Colors.white.withValues(alpha: .82),
    );
    canvas.drawPath(
      silhouette,
      Paint()
        ..color = AppColors.ink.withValues(alpha: .48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );
  }

  @override
  bool shouldRepaint(covariant _BubbleShapePainter oldDelegate) =>
      oldDelegate.tailOnRight != tailOnRight ||
      oldDelegate.tailOnBottom != tailOnBottom ||
      oldDelegate.scale != scale;
}

/// Quiet dots + "Page N of 14" status line, styled like the Story Reader's
/// page indicator but counting comic pages.
class _ComicPageIndicator extends StatelessWidget {
  final List<ComicPage> pages;
  final List<StoryChapter> chapters;
  final int current; // 0-based

  const _ComicPageIndicator({
    required this.pages,
    required this.chapters,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    final total = pages.length;
    final chapterNumber = current >= 0 && current < total
        ? pages[current].chapter
        : null;
    // Dots cover the current chapter only — a row of fourteen is unreadable
    // at this size, and a chapter is the unit a child works through.
    final indices = <int>[
      for (var i = 0; i < total; i++)
        if (chapterNumber == null || pages[i].chapter == chapterNumber) i,
    ];

    final label = 'comic_page_progress'.trParams({
      'n': '${current + 1}',
      'total': '$total',
    });
    final chapterLabel = chapterNumber == null
        ? label
        : '${'chapter_progress'.trParams({'n': '$chapterNumber', 'total': '${chapters.length}'})}  ·  $label';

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
                      : Colors.white.withValues(alpha: 0.25),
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
            color: Colors.white.withValues(alpha: 0.75),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}
