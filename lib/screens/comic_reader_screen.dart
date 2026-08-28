import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/sample_comic.dart';
import '../data/parshvanath_comic.dart';
import '../data/sample_stories.dart';
import '../models/comic_page.dart';
import '../models/story.dart';
import '../models/story_chapter.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chapter_complete_toast.dart';
import '../widgets/glass.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

/// Drives the Comic Reader the same way `ReaderController` drives the Story
/// Reader — chapter announcements, resume position, page-turn bookkeeping —
/// but reads and writes [ProgressService]'s comic-specific storage, so a
/// child can be mid-way through both readers at once without either losing
/// its place.
///
/// A "page" here is one full comic page (three panels of art in one image),
/// Each story receives its own page list and progress key, so the indicator
/// never mixes the two comic arcs.
class ComicController extends GetxController {
  final String storyId;

  ComicController(this.storyId);

  final PageFlipViewController flipController = PageFlipViewController();
  final RxInt currentPage = 0.obs;

  /// Chapter number of each comic page, indexed like the page list, and how
  /// many chapters there are.
  List<int> pageChapters = const [];
  int chapterCount = 0;

  /// Chapter number whose completion toast is currently showing, or null.
  /// Purely an announcement — nothing in the reading flow waits on it.
  final RxnInt chapterCompleteToast = RxnInt();

  /// Chapters already announced this session, so flipping back and forth
  /// across a boundary doesn't re-fire the same toast.
  final Set<int> _announcedChapters = {};

  Timer? _toastTimer;

  late final int initialPage;

  /// Set by the screen: where to go once the last page is read.
  VoidCallback? onComicFinished;

  DateTime? _openedAt;

  ProgressService get _progress => Get.find<ProgressService>();

  int get pageCount => pageChapters.length;

  /// Announces the chapter left behind once a page turn has already crossed
  /// into the next one, rather than gating the way in. Same rules as the
  /// Story Reader's own copy.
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

  void finishComic() {
    _toastTimer?.cancel();
    chapterCompleteToast.value = null;
    _progress.recordComicCompleted();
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
    _toastTimer?.cancel();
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
    _progress.saveComicPosition(storyId, index);
    _progress.recordComicPageTurned();
    _maybeAnnounceChapterComplete(previous, index);
  }
}

class ComicReaderScreen extends StatelessWidget {
  final String storyId;
  late final ComicController controller;

  final LanguageService languageService = Get.find<LanguageService>();

  ComicReaderScreen({super.key, Story? story, String? storyId})
    : storyId = story?.id ?? storyId ?? 'bahubali' {
    controller = Get.put(ComicController(this.storyId));
  }

  void _goToQuiz() => Get.off(() => QuizIntroScreen(storyId: storyId));

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      languageService.currentLocale.value;
      final story = storyForId(storyId);
      final pages = switch (storyId) {
        'shravanabelagola' => shravanabelagolaComicPages(),
        'parshvanath' => parshvanathComicPages(),
        _ => bahubaliStoryComicPages(),
      };
      controller.pageChapters = pages
          .map((p) => p.chapter)
          .toList(growable: false);
      controller.chapterCount = story.chapters.length;
      controller.onComicFinished = _goToQuiz;
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final currentPage = controller.currentPage.value.clamp(
        0,
        pages.isEmpty ? 0 : pages.length - 1,
      );
      StoryChapter? currentChapter;
      if (pages.isNotEmpty) {
        final chapterNumber = pages[currentPage].chapter;
        for (final chapter in story.chapters) {
          if (chapter.number == chapterNumber) {
            currentChapter = chapter;
            break;
          }
        }
      }

      return Scaffold(
        backgroundColor: isDark ? ComicInk.stage : AppColors.cream,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shadowColor: Colors.transparent,
          iconTheme: IconThemeData(
            color: isDark ? ComicInk.chrome : AppColors.ink,
          ),
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? ComicInk.chrome.withValues(alpha: .08)
                    : AppColors.creamCard.withValues(alpha: .92),
                border: Border.all(
                  color: isDark
                      ? ComicInk.chromeAccent.withValues(alpha: .24)
                      : AppColors.saffronDeep.withValues(alpha: .45),
                ),
              ),
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: Get.back,
                icon: const Icon(Icons.arrow_back_rounded, size: 21),
              ),
            ),
          ),
          toolbarHeight: 64,
          titleSpacing: 4,
          title: Row(
            children: [
              Icon(
                Icons.auto_stories_rounded,
                size: 19,
                color: isDark
                    ? ComicInk.chromeAccent.withValues(alpha: .95)
                    : AppColors.saffronText,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.baloo2(
                        color: isDark ? ComicInk.chrome : AppColors.ink,
                        fontSize: 16,
                        height: 1.05,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .1,
                      ),
                    ),
                    if (currentChapter != null &&
                        currentChapter.title.isNotEmpty) ...[
                      const SizedBox(height: 1),
                      Text(
                        currentChapter.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.baloo2(
                          color:
                              (isDark
                                      ? ComicInk.chromeAccent
                                      : AppColors.inkSoft)
                                  .withValues(alpha: .86),
                          fontSize: 11.5,
                          height: 1.05,
                          fontWeight: FontWeight.w600,
                          letterSpacing: .15,
                        ),
                      ),
                    ],
                  ],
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
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // Same glass recipe as every other app bar, but keeping
                  // the comic's own dark-stage tint: this bar sits over the
                  // night stage, not the app's cream page.
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const [
                            Color(0xD95C1F2C),
                            Color(0xD1321621),
                            Color(0xCF23171D),
                          ]
                        : [
                            Color.alphaBlend(
                              AppColors.glassSheen,
                              AppColors.glassFillStrong,
                            ),
                            AppColors.glassFillStrong,
                            AppColors.glassFillStrong,
                          ],
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark
                          ? const Color(0x38F4A259)
                          : AppColors.glassBorder,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        body: _ComicReaderBackdrop(
          child: _ComicReaderZoomStage(
            pages: pages,
            story: story,
            controller: controller,
          ),
        ),
      );
    });
  }
}

/// Owns the Comic Reader's accessibility zoom without leaking it into any
/// other screen. The [InteractiveViewer] wraps the complete rendered page,
/// so artwork, captions, and speech bubbles keep their exact relationship.
class _ComicReaderZoomStage extends StatefulWidget {
  final List<ComicPage> pages;
  final Story story;
  final ComicController controller;

  const _ComicReaderZoomStage({
    required this.pages,
    required this.story,
    required this.controller,
  });

  @override
  State<_ComicReaderZoomStage> createState() => _ComicReaderZoomStageState();
}

class _ComicReaderZoomStageState extends State<_ComicReaderZoomStage> {
  static const _zoomPreferenceKey = 'comic_reader_preferred_zoom_v1';
  static const _bubbleSize = 54.0;
  static const _minimumZoom = 1.25;
  static const _maximumZoom = 4.0;
  static const _zoomStep = .25;

  final TransformationController _transformation = TransformationController();
  Worker? _pageWorker;
  Offset? _bubblePosition;
  Size _viewportSize = Size.zero;
  Size _bookViewportSize = Size.zero;
  Rect _pageRectWithinBook = Rect.zero;
  bool _zoomEnabled = false;
  double _preferredZoom = 2.0;

  @override
  void initState() {
    super.initState();
    _loadPreferredZoom();
    _pageWorker = ever<int>(widget.controller.currentPage, (_) {
      if (!mounted) return;
      // A new page always starts in the familiar navigation mode. The saved
      // preferred scale is still waiting for the next magnifier tap.
      _exitZoom();
    });
  }

  @override
  void dispose() {
    _pageWorker?.dispose();
    _transformation.dispose();
    super.dispose();
  }

  Future<void> _loadPreferredZoom() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getDouble(_zoomPreferenceKey);
    if (!mounted || saved == null) return;
    setState(() {
      _preferredZoom = saved.clamp(_minimumZoom, _maximumZoom);
    });
  }

  Future<void> _savePreferredZoom() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(_zoomPreferenceKey, _preferredZoom);
  }

  void _toggleZoom() {
    if (_zoomEnabled) {
      _exitZoom();
      return;
    }
    setState(() => _zoomEnabled = true);
    _applyScale(_preferredZoom);
  }

  void _exitZoom() {
    _transformation.value = Matrix4.identity();
    if (_zoomEnabled) setState(() => _zoomEnabled = false);
  }

  void _changeZoom(double delta) {
    final next = (_preferredZoom + delta).clamp(_minimumZoom, _maximumZoom);
    if (next == _preferredZoom) return;
    setState(() => _preferredZoom = next);
    _applyScale(next);
    _savePreferredZoom();
  }

  void _applyScale(double scale) {
    final size = _bookViewportSize == Size.zero
        ? _viewportSize
        : _bookViewportSize;
    final centre = Offset(size.width / 2, size.height / 2);
    _transformation.value = Matrix4.identity()
      ..translateByDouble(centre.dx, centre.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-centre.dx, -centre.dy, 0, 1);
  }

  Offset _defaultBubblePosition(Size size) =>
      Offset(size.width - _bubbleSize - 12, 12);

  bool _zoomControlsNeedOwnStrip(Size stageSize) {
    const controlsSize = Size(195, 46);
    const gap = 8.0;
    if (_pageRectWithinBook == Rect.zero) return true;
    final bookWidth = (stageSize.width - 28).clamp(0.0, 720.0);
    final pageRect = _pageRectWithinBook.shift(
      Offset((stageSize.width - bookWidth) / 2, 10),
    );
    final hasRoomAbove = pageRect.top >= controlsSize.height + gap;
    final hasRoomOnRight =
        stageSize.width - pageRect.right >= controlsSize.width + gap;
    return !hasRoomAbove && !hasRoomOnRight;
  }

  /// Keeps the zoom pill in genuine stage space rather than laying it over
  /// the artwork. Portrait phone layouts normally have room above the page;
  /// wider layouts place it in the open margin to the page's right.
  Offset _zoomControlsPosition(Size stageSize) {
    const controlsSize = Size(195, 46);
    const gap = 8.0;
    final bookWidth = (stageSize.width - 28).clamp(0.0, 720.0);
    final pageRect = _pageRectWithinBook.shift(
      Offset((stageSize.width - bookWidth) / 2, 10),
    );

    if (pageRect != Rect.zero && pageRect.top >= controlsSize.height + gap) {
      return Offset(
        ((stageSize.width - controlsSize.width) / 2).clamp(
          gap,
          stageSize.width - controlsSize.width - gap,
        ),
        gap,
      );
    }

    if (pageRect != Rect.zero &&
        stageSize.width - pageRect.right >= controlsSize.width + gap) {
      return Offset(pageRect.right + gap, pageRect.top);
    }

    // Extremely short/narrow viewports have no side margin. Keep the pill
    // immediately below the app bar; the compact footprint is intentional.
    return Offset(
      ((stageSize.width - controlsSize.width) / 2).clamp(
        gap,
        stageSize.width - controlsSize.width - gap,
      ),
      gap,
    );
  }

  Offset _clampBubble(Offset position, Size size) => Offset(
    position.dx.clamp(8.0, size.width - _bubbleSize - 8.0),
    position.dy.clamp(8.0, size.height - _bubbleSize - 8.0),
  );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          _viewportSize = size;
          final bubble = _clampBubble(
            _bubblePosition ?? _defaultBubblePosition(size),
            size,
          );
          final zoomControls = _zoomControlsPosition(size);
          final reserveZoomStrip =
              _zoomEnabled && _zoomControlsNeedOwnStrip(size);

          return Stack(
            children: [
              Column(
                children: [
                  if (reserveZoomStrip) const SizedBox(height: 54),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 720),
                          child: _ComicBookStack(
                            pages: widget.pages,
                            controller: widget.controller,
                            zoomEnabled: _zoomEnabled,
                            transformationController: _transformation,
                            onViewportChanged: (size) {
                              _bookViewportSize = size;
                            },
                            onPageRectChanged: (rect) {
                              _pageRectWithinBook = rect;
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  Obx(
                    () => _ComicPageIndicator(
                      pages: widget.pages,
                      current: widget.controller.currentPage.value,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
              if (reserveZoomStrip)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 54,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFF35141D)
                            : AppColors.creamWarm,
                        border: Border(
                          bottom: BorderSide(
                            color: AppColors.glassBorder,
                            width: .7,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // Non-blocking chapter announcement; the page has already
              // turned into the next chapter by the time it shows.
              Positioned(
                top: 8,
                left: 18,
                right: 18,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Obx(() {
                    final chapter =
                        widget.controller.chapterCompleteToast.value;
                    return ChapterCompleteToast(
                      chapterTitle: chapter == null
                          ? null
                          : widget.story.chapters
                                .firstWhere(
                                  (c) => c.number == chapter,
                                  orElse: () =>
                                      StoryChapter(number: chapter, title: ''),
                                )
                                .title,
                    );
                  }),
                ),
              ),
              if (_zoomEnabled)
                Positioned(
                  left: zoomControls.dx,
                  top: zoomControls.dy,
                  child: _ComicZoomControls(
                    zoom: _preferredZoom,
                    onZoomOut: () => _changeZoom(-_zoomStep),
                    onZoomIn: () => _changeZoom(_zoomStep),
                    onClose: _exitZoom,
                  ),
                ),
              Positioned(
                left: bubble.dx,
                top: bubble.dy,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (details) {
                    setState(() {
                      _bubblePosition = _clampBubble(
                        bubble + details.delta,
                        size,
                      );
                    });
                  },
                  child: _ComicMagnifierButton(
                    active: _zoomEnabled,
                    onTap: _toggleZoom,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ComicMagnifierButton extends StatelessWidget {
  final bool active;
  final VoidCallback onTap;

  const _ComicMagnifierButton({required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? ComicInk.chromeAccent : AppColors.saffronDeep;

    return Semantics(
      key: const ValueKey('comic_magnifier_button'),
      button: true,
      toggled: active,
      label: active ? 'comic_zoom_close'.tr : 'comic_zoom_open'.tr,
      child: Tooltip(
        message: active ? 'comic_zoom_close'.tr : 'comic_zoom_open'.tr,
        child: GlassSurface.overlay(
          borderRadius: BorderRadius.circular(27),
          fill: AppColors.glassFill,
          border: Border.all(
            color: active
                ? accent.withValues(alpha: .55)
                : AppColors.glassBorder,
            width: active ? 1.4 : 1,
          ),
          child: SizedBox.square(
            dimension: _ComicReaderZoomStageState._bubbleSize,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Icon(
                  active ? Icons.zoom_out_map_rounded : Icons.zoom_in_rounded,
                  color: active
                      ? accent
                      : (isDark ? ComicInk.chrome : AppColors.maroonDeep),
                  size: 27,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ComicZoomControls extends StatelessWidget {
  final double zoom;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomIn;
  final VoidCallback onClose;

  const _ComicZoomControls({
    required this.zoom,
    required this.onZoomOut,
    required this.onZoomIn,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark ? Colors.white : Colors.black;

    return Container(
      key: const ValueKey('comic_zoom_controls'),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: foreground.withValues(alpha: .42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ZoomControlButton(
            key: const ValueKey('comic_zoom_out'),
            tooltip: 'comic_zoom_out'.tr,
            icon: Icons.remove_rounded,
            onTap: onZoomOut,
            color: foreground,
          ),
          SizedBox(
            width: 58,
            child: Text(
              '${(zoom * 100).round()}%',
              textAlign: TextAlign.center,
              style: GoogleFonts.baloo2(
                color: foreground,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _ZoomControlButton(
            key: const ValueKey('comic_zoom_in'),
            tooltip: 'comic_zoom_in'.tr,
            icon: Icons.add_rounded,
            onTap: onZoomIn,
            color: foreground,
          ),
          Container(
            height: 24,
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            color: foreground.withValues(alpha: .20),
          ),
          _ZoomControlButton(
            key: const ValueKey('comic_zoom_close'),
            tooltip: 'comic_zoom_close'.tr,
            icon: Icons.close_rounded,
            onTap: onClose,
            color: foreground,
          ),
        ],
      ),
    );
  }
}

class _ZoomControlButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _ZoomControlButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      onPressed: onTap,
      icon: Icon(icon, color: color, size: 22),
    );
  }
}

/// A warm, cinematic stage around the artwork. It deliberately lives behind
/// the reader layout, so it cannot affect page geometry or overlay placement.
class _ComicReaderBackdrop extends StatelessWidget {
  final Widget child;

  const _ComicReaderBackdrop({required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [
                      Color(0xFF431522),
                      Color(0xFF2A131B),
                      Color(0xFF13231D),
                      Color(0xFF0D0A0D),
                    ]
                  : [
                      AppColors.creamWarm,
                      AppColors.cream,
                      AppColors.creamTint,
                      AppColors.parchment,
                    ],
              stops: [0, .36, .72, 1],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: FractionallySizedBox(
              widthFactor: .78,
              heightFactor: .92,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: .72,
                    colors: isDark
                        ? const [
                            Color(0x36F4A259),
                            Color(0x16E87F3C),
                            Color(0x00000000),
                          ]
                        : [
                            AppColors.saffron.withValues(alpha: .22),
                            AppColors.gold.withValues(alpha: .09),
                            AppColors.saffron.withValues(alpha: 0),
                          ],
                    stops: [0, .48, 1],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: -140,
          bottom: -190,
          width: 420,
          height: 420,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: isDark
                      ? const [Color(0x2B2E7D3A), Color(0x002E7D3A)]
                      : [
                          AppColors.saffron.withValues(alpha: .14),
                          AppColors.saffron.withValues(alpha: 0),
                        ],
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 1.05,
                  colors: isDark
                      ? const [
                          Color(0x00000000),
                          Color(0x12000000),
                          Color(0x82000000),
                        ]
                      : [
                          AppColors.cream.withValues(alpha: 0),
                          AppColors.maroon.withValues(alpha: .035),
                          AppColors.maroon.withValues(alpha: .14),
                        ],
                  stops: [0, .58, 1],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// The comic "book": the live [PageFlipView] full of pages, plus prev/next
/// controls layered above so their taps win the hit-test against the drag
/// detector — same structure as the Story Reader's book stack.
class _ComicBookStack extends StatefulWidget {
  final List<ComicPage> pages;
  final ComicController controller;
  final bool zoomEnabled;
  final TransformationController transformationController;
  final ValueChanged<Size> onViewportChanged;
  final ValueChanged<Rect> onPageRectChanged;

  const _ComicBookStack({
    required this.pages,
    required this.controller,
    required this.zoomEnabled,
    required this.transformationController,
    required this.onViewportChanged,
    required this.onPageRectChanged,
  });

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
          child: LayoutBuilder(
            builder: (context, constraints) {
              widget.onViewportChanged(constraints.biggest);
              final pageAspect =
                  pages[controller.currentPage.value].aspectRatio;
              final pageWidth = constraints.maxWidth.clamp(
                0.0,
                constraints.maxHeight * pageAspect,
              );
              final pageSize = Size(pageWidth, pageWidth / pageAspect);
              widget.onPageRectChanged(
                Alignment.center.inscribe(
                  pageSize,
                  Offset.zero & constraints.biggest,
                ),
              );
              return InteractiveViewer(
                transformationController: widget.transformationController,
                panEnabled: widget.zoomEnabled,
                // Deliberately controlled by the accessible +/- buttons so
                // the shown percentage and persisted preference stay exact.
                scaleEnabled: false,
                minScale: 1,
                maxScale: _ComicReaderZoomStageState._maximumZoom,
                // Keep the page reachable while panning; users can move to
                // every edge, but cannot fling the whole comic off-screen.
                boundaryMargin: EdgeInsets.zero,
                clipBehavior: Clip.none,
                child: PageFlipView(
                  controller: controller.flipController,
                  onPageChanged: controller.onPageChanged,
                  onPastLastPage: controller.finishComic,
                  initialPage: controller.initialPage,
                  gesturesEnabled: !widget.zoomEnabled,
                  pages: pages
                      .map<Widget>(
                        (page) =>
                            _ComicPageView(page: page, decodeWidth: width),
                      )
                      .toList(),
                ),
              );
            },
          ),
        ),
        Positioned(
          left: -6,
          // Match the forward control below the artwork so both navigation
          // buttons sit on the same baseline outside the bottom panel.
          bottom: -20,
          child: Obx(
            () => AnimatedOpacity(
              opacity: controller.currentPage.value > 0 ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: controller.currentPage.value == 0,
                child: _ComicNavButton(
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
          // Keep the forward control below the artwork so it does not sit on
          // top of the bottom comic panel.  The stack allows this small
          // overflow into the indicator's surrounding space.
          bottom: -20,
          child: Obx(() {
            final isLast = controller.currentPage.value == pageCount - 1;
            return _ComicNavButton(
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

/// Reader-only navigation control with a soft press response. The 58dp hit
/// target is generous for young readers while retaining the existing corner
/// positions and tap behavior.
class _ComicNavButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;
  final String semanticLabel;

  const _ComicNavButton({
    required this.icon,
    required this.onTap,
    required this.isPrimary,
    required this.semanticLabel,
  });

  @override
  State<_ComicNavButton> createState() => _ComicNavButtonState();
}

class _ComicNavButtonState extends State<_ComicNavButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.isPrimary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: AnimatedScale(
        scale: _pressed ? .91 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: primary
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? const [Color(0xFFFFB052), Color(0xFFFF7C35)]
                        : [AppColors.saffron, AppColors.primaryFill],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: isDark
                        ? [
                            ComicInk.navFace.withValues(alpha: .96),
                            ComicInk.navFaceDeep.withValues(alpha: .92),
                          ]
                        : [
                            AppColors.creamCard.withValues(alpha: .98),
                            AppColors.parchmentDeep.withValues(alpha: .94),
                          ],
                  ),
            border: Border.all(
              color: primary
                  ? (isDark ? ComicInk.chromeGold : AppColors.gold).withValues(
                      alpha: .72,
                    )
                  : (isDark ? ComicInk.chromeAccent : AppColors.saffronDeep)
                        .withValues(alpha: .72),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (primary
                            ? (isDark
                                  ? ComicInk.chromeAccentDeep
                                  : AppColors.saffronDeep)
                            : (isDark ? Colors.black : AppColors.shadow))
                        .withValues(alpha: _pressed ? .18 : .42),
                blurRadius: _pressed ? 8 : 18,
                spreadRadius: _pressed ? 0 : 1,
                offset: Offset(0, _pressed ? 2 : 7),
              ),
              if (primary && !_pressed)
                BoxShadow(
                  color: (isDark ? ComicInk.chromeGold : AppColors.gold)
                      .withValues(alpha: .20),
                  blurRadius: 28,
                  spreadRadius: 3,
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              splashColor: Colors.white.withValues(alpha: .22),
              highlightColor: Colors.white.withValues(alpha: .10),
              onHighlightChanged: _setPressed,
              onTap: widget.onTap,
              child: SizedBox.square(
                dimension: 58,
                child: Icon(
                  widget.icon,
                  size: primary ? 34 : 31,
                  color: primary
                      ? Colors.white
                      : (isDark ? ComicInk.navIcon : AppColors.maroon),
                  shadows: primary
                      ? const [
                          Shadow(
                            color: Color(0x55000000),
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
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
                color: ComicInk.chromeAccent.withValues(alpha: .18),
                blurRadius: 42,
                spreadRadius: 2,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.62),
                blurRadius: 28,
                spreadRadius: 1,
                offset: const Offset(0, 12),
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
                if (page.layout != ComicPageLayout.titleCard)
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
    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
      if (wasSynchronouslyLoaded) return child;
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: frame == null
            ? const _ComicPageLoading(key: ValueKey('comic-loading'))
            : KeyedSubtree(key: const ValueKey('comic-art'), child: child),
      );
    },
    errorBuilder: (_, _, _) => const _PlaceholderComicPage(),
  );
}

/// A parchment-toned loading surface that avoids a blank flash while a large
/// page is decoded. No story content or page geometry changes while it shows.
class _ComicPageLoading extends StatelessWidget {
  const _ComicPageLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF3B2026), Color(0xFF23161A)]
              : [AppColors.parchment, AppColors.creamTint],
        ),
      ),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          decoration: BoxDecoration(
            color: isDark
                ? ComicInk.chrome.withValues(alpha: .08)
                : AppColors.creamCard.withValues(alpha: .84),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: (isDark ? ComicInk.chromeAccent : AppColors.saffronDeep)
                  .withValues(alpha: .34),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_stories_rounded,
                size: 30,
                color: (isDark ? ComicInk.chromeAccent : AppColors.saffronText)
                    .withValues(alpha: .92),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 92,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    minHeight: 4,
                    backgroundColor: isDark
                        ? const Color(0x30FFF8EE)
                        : AppColors.saffron.withValues(alpha: .22),
                    color: isDark
                        ? ComicInk.chromeAccentDeep
                        : AppColors.saffronDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stand-in page art: three stacked panels with black gutters, exactly the
/// layout the generated pages use. Deliberately plain — it exists to make the
/// panel boundaries visible, and disappears the moment a real page ships.
class _PlaceholderComicPage extends StatelessWidget {
  const _PlaceholderComicPage();

  static const _panelTints = [
    [ComicInk.placeholderA, ComicInk.placeholderB],
    [ComicInk.placeholderB, ComicInk.placeholderC],
    [ComicInk.placeholderD, ComicInk.placeholderE],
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
    PanelAnchor.topCenterLeft => const Alignment(-.32, -1),
    PanelAnchor.topCenterRight => const Alignment(.32, -1),
    PanelAnchor.topRight => Alignment.topRight,
    PanelAnchor.bottomLeft => Alignment.bottomLeft,
    PanelAnchor.bottomCenter => Alignment.bottomCenter,
    PanelAnchor.bottomCenterRight => const Alignment(.70, 1),
    PanelAnchor.bottomRight => Alignment.bottomRight,
    PanelAnchor.midLeft => const Alignment(-1, -.3),
    PanelAnchor.midRight => const Alignment(1, -.3),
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

/// A compact, solid narration box in a classic printed-comic style.
/// Alignment, constraints, padding and text metrics stay unchanged.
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
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 7 * scale,
          vertical: 4 * scale,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black, width: 1),
        ),
        child: Text(
          text,
          style: AppFonts.quote(
            Get.locale,
            base: TextStyle(
              fontSize: 10 * scale,
              height: 1.16,
              fontWeight: FontWeight.w600,
              color: Colors.black,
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
    return CustomPaint(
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
              style: AppFonts.display(
                Get.locale,
                base: TextStyle(
                  fontSize: 7 * scale,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .2,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              bubble.line,
              style: Get.locale?.languageCode == 'en'
                  ? GoogleFonts.bangers(
                      fontSize: 11 * scale,
                      height: 1,
                      color: Colors.black,
                      letterSpacing: .15,
                    )
                  : AppFonts.display(
                      Get.locale,
                      base: TextStyle(
                        fontSize: 10 * scale,
                        height: 1.08,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                        letterSpacing: .05,
                      ),
                    ),
            ),
          ],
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
    // Paint the shadow first so the bubble feels lifted without changing its
    // geometry or the tuned anchor position.
    canvas.drawShadow(
      silhouette,
      Colors.black.withValues(alpha: .24),
      2.5 * scale,
      false,
    );
    canvas.drawPath(silhouette, Paint()..color = Colors.white);
    canvas.drawPath(
      silhouette,
      Paint()
        ..color = Colors.black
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

/// Warm storybook marker for the current chapter and page. It retains the
/// compact footprint of the original indicator, so the comic page keeps the
/// same available space.
class _ComicPageIndicator extends StatelessWidget {
  final List<ComicPage> pages;
  final int current; // 0-based

  const _ComicPageIndicator({required this.pages, required this.current});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark ? Colors.white : Colors.black;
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

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        margin: const EdgeInsets.symmetric(horizontal: 56),
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        decoration: BoxDecoration(
          color: isDark
              ? ComicInk.chrome.withValues(alpha: .075)
              : AppColors.creamCard.withValues(alpha: .18),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: (isDark ? ComicInk.chromeAccent : AppColors.saffronDeep)
                .withValues(alpha: isDark ? .24 : .48),
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : AppColors.shadow).withValues(
                alpha: isDark ? .18 : .16,
              ),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final i in indices)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    height: 5,
                    width: i == current ? 20 : 5,
                    decoration: BoxDecoration(
                      gradient: i == current
                          ? LinearGradient(
                              colors: isDark
                                  ? const [
                                      ComicInk.chromeGold,
                                      ComicInk.chromeAccentDeep,
                                    ]
                                  : [AppColors.gold, AppColors.saffronDeep],
                            )
                          : null,
                      color: i == current
                          ? null
                          : (isDark ? ComicInk.chrome : AppColors.ink)
                                .withValues(alpha: isDark ? .26 : .16),
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: i == current
                          ? [
                              BoxShadow(
                                color:
                                    (isDark
                                            ? ComicInk.chromeAccent
                                            : AppColors.saffronDeep)
                                        .withValues(alpha: .34),
                                blurRadius: 7,
                              ),
                            ]
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 18,
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0x00F4A259), Color(0xBFF4A259)]
                          : [
                              AppColors.saffron.withValues(alpha: 0),
                              AppColors.saffronDeep.withValues(alpha: .72),
                            ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.menu_book_rounded, size: 12, color: foreground),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.baloo2(
                      color: foreground,
                      fontSize: 11,
                      height: 1,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .25,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 18,
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xBFF4A259), Color(0x00F4A259)]
                          : [
                              AppColors.saffronDeep.withValues(alpha: .72),
                              AppColors.saffron.withValues(alpha: 0),
                            ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
