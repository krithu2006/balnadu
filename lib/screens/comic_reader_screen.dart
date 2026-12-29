import '../models/interactive_quiz.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/comic_catalog.dart';
import '../data/padmavathi_hombucha_story.dart';
import '../data/parshvanath_translations.dart';
import '../data/sample_stories.dart';
import '../data/sample_quiz.dart';
import '../models/comic_page.dart';
import '../models/story.dart';
import '../services/language_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chapter_complete_toast.dart';
import '../widgets/glass.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/comic_text_magnifier.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/reading_style_selector.dart';
import '../widgets/reading_options_sheet.dart';
import 'story_detail_screen.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/reader_page_wheel.dart';
import '../widgets/reader_completion.dart';
import '../widgets/reading_access_gate.dart';
import '../widgets/vertical_flow_view.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

export '../data/comic_catalog.dart' show comicPagesForStory;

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

  // Snapshot on opening: changing Settings never swaps an active gesture.
  late final ReaderStyle readerStyle;
  final VerticalFlowController verticalController = VerticalFlowController();
  final PageFlipViewController flipController = PageFlipViewController();
  final RxInt currentPage = 0.obs;
  // Also guards the existing header from secondary-pointer activation.
  bool textMagnifierActive = false;

  /// Chapter number of each comic page, indexed like the page list, and how
  /// many chapters there are.
  List<int> pageChapters = [];
  int chapterCount = 0;

  /// Chapter number whose completion toast is currently showing, or null.
  /// Purely an announcement — nothing in the reading flow waits on it.
  final RxnInt chapterCompleteToast = RxnInt();

  /// Chapters already behind the saved resume point or announced this session.
  /// Reopening and scrubbing back across them must not replay celebrations.
  final Set<int> _announcedChapters = {};

  Timer? _toastTimer;

  late final int initialPage;

  /// Set by the screen: where to go once the last page is read.
  VoidCallback? onComicFinished;
  late final String _profileId;
  late final bool Function()? _target;
  bool _finished = false;
  Future<void>? _completionBadges;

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
    if (isClosed || _finished || !_mayRead) return;
    _finished = true;
    _toastTimer?.cancel();
    chapterCompleteToast.value = null;
    _progress.clearComicPosition(storyId);
    _completionBadges = _progress.recordComicCompleted(storyId: storyId);
    onComicFinished?.call();
  }

  bool get _ownsProgress =>
      Get.isRegistered<ProfileService>() &&
      Get.find<ProfileService>().activeProfileId.value == _profileId &&
      (_target?.call() ?? true);

  bool get _mayRead =>
      _ownsProgress && !quietHoursBlockReading && !reachedDailyReadingLimit;

  @override
  void onInit() {
    super.onInit();
    _profileId = Get.find<ProfileService>().activeProfileId.value;
    _target = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
    readerStyle = Get.isRegistered<SettingsService>()
        ? Get.find<SettingsService>().readerStyle.value
        : ReaderStyle.pageFlip;
    pageChapters = comicPagesForStory(
      storyId,
    ).map((p) => p.chapter).toList(growable: false);
    initialPage = Get.find<ProgressService>()
        .comicPosition(storyId)
        .clamp(0, pageCount - 1);
    currentPage.value = initialPage;
    for (var i = 0; i < initialPage; i++) {
      if (pageChapters[i] != pageChapters[i + 1]) {
        _announcedChapters.add(pageChapters[i]);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed && _mayRead) {
        _progress.recordStoryOpened(storyId: storyId, comic: true);
      }
    });
  }

  @override
  void onClose() {
    _toastTimer?.cancel();
    super.onClose();
  }

  void onPageChanged(int index) {
    if (isClosed ||
        _finished ||
        !_mayRead ||
        index < 0 ||
        index >= pageCount ||
        index == currentPage.value) {
      return;
    }
    final previous = currentPage.value;
    currentPage.value = index;
    _progress.saveComicPosition(storyId, index);
    _progress.recordComicPageTurned();
    _maybeAnnounceChapterComplete(previous, index);
  }

  /// External page selection uses the engines' existing currentPage inputs.
  /// Their update hooks settle directly, while the zoom worker resets the lens.
  void jumpToPage(int index) {
    onPageChanged(index);
  }
}

/// Localized title for a completed comic chapter.
///
/// Bahubali and Shravanabelagola share their prose chapter catalog. The
/// rebuilt Parshvanath prose is deliberately chapter-free, while its comic
/// still has seven numbered chapters, so those titles live in the comic's
/// localized data instead of mutating the prose structure.
String comicChapterTitleFor(Story story, int chapterNumber) {
  for (final chapter in story.chapters) {
    if (chapter.number == chapterNumber) return chapter.title;
  }

  // The prose rewrite left these Story objects chapterless — the prose now
  // reads straight through — but the *comics* are still cut into chapters,
  // and their completion toast still needs a name. Without this fallback the
  // Bahubali and Shravanabelagola comics announce a finished chapter with a
  // blank title. The localized keys have carried these titles all along.
  if (story.id == 'parshvanath') {
    final strings = parshvanathTextFor(Get.locale?.languageCode ?? 'en');
    return strings['parsh_comic_chapter${chapterNumber}_title'] ?? '';
  }

  final key = switch (story.id) {
    'bahubali' => 'chapter${chapterNumber}_title',
    'shravanabelagola' => 'shravanabelagola_chapter${chapterNumber}_title',
    _ => null,
  };
  if (key == null) return '';
  // An unknown key comes back from `.tr` as the key itself; a chapter that
  // genuinely has no title should stay empty rather than show 'chapter9_title'.
  final title = key.tr;
  return title == key ? '' : title;
}

class ComicReaderScreen extends StatelessWidget {
  final String storyId;
  late final ComicController controller = Get.put(ComicController(storyId));

  final LanguageService languageService = Get.find<LanguageService>();

  ComicReaderScreen({super.key, Story? story, String? storyId})
    : storyId = story?.id ?? storyId ?? 'bahubali';

  Future<void> _showReadingOptions(BuildContext context) async {
    if (controller.textMagnifierActive) return;
    final action = await showReadingOptionsSheet<_ComicReadingAction>(
      context,
      builder: (_) => _ComicReadingOptions(controller: controller),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case _ComicReadingAction.language:
        await showLanguageSheet(context);
      case _ComicReadingAction.style:
        final selected = await showReadingStyleSelector(
          context,
          readerOptions: true,
        );
        if (!context.mounted ||
            selected == null ||
            selected == controller.readerStyle) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'comic_style_on_reopen'.trParams({
                'style': 'reader_style_${selected.name}'.tr,
              }),
            ),
          ),
        );
      case _ComicReadingAction.jump:
        final selected = await showReadingOptionsSheet<int>(
          context,
          builder: (_) => _ComicPagePicker(controller: controller),
        );
        if (context.mounted && selected != null) {
          controller.jumpToPage(selected);
        }
      case _ComicReadingAction.details:
        Get.to(() => BahubaliDetailScreen(storyOverride: storyForId(storyId)));
    }
  }

  @override
  Widget build(BuildContext context) => ReadingAccessGate(
    storyId: storyId,
    kind: ReadingTimeKind.comic,
    builder: _buildReader,
  );

  Widget _buildReader(BuildContext context) {
    return Obx(() {
      languageService.currentLocale.value;
      // Keep the existing page-driven rebuild for frame geometry and curl state.
      controller.currentPage.value;
      final story = storyForId(storyId);
      final pages = comicPagesForStory(storyId);
      controller.pageChapters = pages
          .map((p) => p.chapter)
          .toList(growable: false);
      controller.chapterCount = story.chapters.length;
      controller.onComicFinished ??= () async {
        // Let the progress service finish its existing badge presentation.
        final badges = controller._completionBadges;
        if (badges != null) await badges;
        if (!context.mounted || controller.isClosed || !controller._mayRead) {
          return;
        }
        await showReaderCompletion(
          context,
          story: storyForId(storyId),
          comic: true,
          hasQuiz: quizForStory(storyId, variant: QuizVariant.comic).isNotEmpty,
          openQuiz: () => Get.off(
            () => QuizIntroScreen(storyId: storyId, variant: QuizVariant.comic),
          ),
        );
      };
      final roomyChrome = ReaderPageWheel.usesCompactChrome(context);
      final header = FloatingPageHeader(
        key: const ValueKey('comic_floating_header'),
        title: story.displayTitle,
        balanceStoryTitle: true,
        fitTitle: story.shortTitle != null,
        preferSingleLine: story.shortTitle != null,
        readerTitleBelowControls: roomyChrome,
        storyTitleMaxHeight: 70,
        titleKey: const ValueKey('comic_header_title'),
        backKey: const ValueKey('comic_header_back'),
        onBack: () {
          if (!controller.textMagnifierActive) {
            Navigator.of(context).maybePop();
          }
        },
        titleStyle: AppFonts.display(
          Get.locale,
          base: TextStyle(
            color: AppColors.ink,
            fontSize: story.id == padmavathiHombuchaId ? 18 : 22,
            height: 1.1,
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing: RoundGlassBackButton(
          buttonKey: const ValueKey('comic_header_more'),
          size: 50,
          clearMaterial: true,
          liquidMaterial: true,
          optical: true,
          icon: Icons.more_vert_rounded,
          semanticLabel: MaterialLocalizations.of(context).moreButtonTooltip,
          onTap: () => _showReadingOptions(context),
        ),
      );
      final comic = _ComicReaderZoomStage(
        pages: pages,
        story: story,
        controller: controller,
      );
      return _ComicReaderBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: roomyChrome
                ? Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
                        child: header,
                      ),
                      Expanded(child: comic),
                    ],
                  )
                : FloatingPageOverlay(
                    protectScrollUnder: false,
                    header: header,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 56),
                      child: comic,
                    ),
                  ),
          ),
        ),
      );
    });
  }
}

enum _ComicReadingAction { language, style, jump, details }

class _ComicReadingOptions extends StatefulWidget {
  const _ComicReadingOptions({required this.controller});
  final ComicController controller;

  @override
  State<_ComicReadingOptions> createState() => _ComicReadingOptionsState();
}

class _ComicReadingOptionsState extends State<_ComicReadingOptions> {
  bool _choosing = false;

  @override
  Widget build(BuildContext context) => Obx(() {
    final controller = widget.controller;
    final language = Get.find<LanguageService>();
    final locale = language.currentLocale.value;
    final languageLocked =
        Get.isRegistered<ParentService>() &&
        Get.find<ParentService>().languageLocked.value;
    final style = Get.find<SettingsService>().readerStyle.value;
    final page = controller.currentPage.value;
    final title = storyForId(controller.storyId).displayTitle;
    Widget separator() =>
        Divider(height: 1, color: AppColors.inkSoft.withValues(alpha: .12));
    void select(_ComicReadingAction action) {
      if (_choosing) return;
      _choosing = true;
      Navigator.pop(context, action);
    }

    return ReadingOptionsSheet(
      sheetKey: const ValueKey('comic_more_menu'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Text(
              'comic_reading_options'.tr,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          _ComicOptionRow(
            key: const ValueKey('comic_options_language'),
            icon: Icons.language_rounded,
            title: 'settings_language'.tr,
            subtitle: LanguageService.labels[locale.languageCode]!,
            enabled: !languageLocked,
            onTap: languageLocked
                ? null
                : () => select(_ComicReadingAction.language),
          ),
          separator(),
          _ComicOptionRow(
            key: const ValueKey('comic_options_style'),
            icon: readerStyleIcon(style),
            title: 'settings_reader_style'.tr,
            subtitle: 'reader_style_${style.name}'.tr,
            onTap: () => select(_ComicReadingAction.style),
          ),
          separator(),
          _ComicOptionRow(
            key: const ValueKey('comic_options_jump'),
            icon: Icons.grid_view_rounded,
            title: 'comic_jump_to_page'.tr,
            subtitle: 'comic_page_progress'.trParams({
              'n': '${page + 1}',
              'total': '${controller.pageCount}',
            }),
            onTap: () => select(_ComicReadingAction.jump),
          ),
          separator(),
          _ComicOptionRow(
            key: const ValueKey('comic_options_details'),
            icon: Icons.info_outline_rounded,
            title: 'comic_story_details'.tr,
            subtitle: title,
            onTap: () => select(_ComicReadingAction.details),
          ),
        ],
      ),
    );
  });
}

class _ComicOptionRow extends StatelessWidget {
  const _ComicOptionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.enabled = true,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$title, $subtitle',
    button: true,
    enabled: enabled,
    excludeSemantics: true,
    child: SpringPressFeedback(
      enabled: enabled && onTap != null,
      child: ListTile(
        enabled: enabled,
        minTileHeight: 68,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        leading: Icon(icon, color: AppColors.ink),
        title: Text(title, style: TextStyle(color: AppColors.ink)),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: AppColors.ink.withValues(alpha: .94)),
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: AppColors.ink),
        onTap: onTap,
      ),
    ),
  );
}

class _ComicPagePicker extends StatefulWidget {
  const _ComicPagePicker({required this.controller});
  final ComicController controller;

  @override
  State<_ComicPagePicker> createState() => _ComicPagePickerState();
}

class _ComicPagePickerState extends State<_ComicPagePicker> {
  bool _choosing = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final current = controller.currentPage.value;
    return ReadingOptionsSheet(
      sheetKey: const ValueKey('comic_page_picker'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'comic_jump_to_page'.tr,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'comic_current_page'.trParams({
              'n': '${current + 1}',
              'total': '${controller.pageCount}',
            }),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < controller.pageCount; index++)
                Semantics(
                  label:
                      (index == current
                              ? 'comic_current_page_label'
                              : 'comic_go_to_page')
                          .trParams({'n': '${index + 1}'}),
                  button: true,
                  selected: index == current,
                  excludeSemantics: true,
                  child: Material(
                    color: index == current
                        ? AppColors.saffronDeep.withValues(alpha: .20)
                        : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color:
                            (index == current
                                    ? AppColors.saffronDeep
                                    : AppColors.inkSoft)
                                .withValues(
                                  alpha: index == current ? .65 : .16,
                                ),
                      ),
                    ),
                    child: InkWell(
                      key: ValueKey('comic_jump_page_${index + 1}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        if (_choosing) return;
                        _choosing = true;
                        Navigator.pop(context, index);
                      },
                      child: SizedBox(
                        width: 56,
                        height: 48,
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: index == current
                                  ? AppColors.saffronDeep
                                  : AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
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

class _ComicReaderZoomStageState extends State<_ComicReaderZoomStage>
    with WidgetsBindingObserver {
  static const _maximumZoom = 4.0;
  final TransformationController _transformation = TransformationController();
  Worker? _pageWorker;
  bool _artZoomed = false;
  bool _zoomEnabled = false;
  bool _magnifying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _transformation.addListener(_onTransform);
    _pageWorker = ever<int>(widget.controller.currentPage, (_) {
      if (mounted) _exitZoom();
    });
  }

  void _onTransform() {
    final zoomed = _transformation.value.getMaxScaleOnAxis() > 1.01;
    if (mounted && zoomed != _artZoomed) setState(() => _artZoomed = zoomed);
  }

  void _toggleZoom() {
    if (_magnifying) return;
    if (_zoomEnabled || _artZoomed) {
      _exitZoom();
    } else {
      setState(() => _zoomEnabled = true);
    }
  }

  void _exitZoom() {
    _transformation.value = Matrix4.identity();
    if (mounted && _zoomEnabled) setState(() => _zoomEnabled = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _exitZoom();
  }

  @override
  void dispose() {
    _pageWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.textMagnifierActive = false;
    _transformation.removeListener(_onTransform);
    _transformation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ComicTextMagnifier(
      artworkZoomEnabled: _zoomEnabled || _artZoomed,
      onToggleArtworkZoom: _toggleZoom,
      locale: Get.locale,
      pageId: widget
          .pages[widget.controller.currentPage.value.clamp(
            0,
            widget.pages.length - 1,
          )]
          .imagePath,
      onActiveChanged: (active) {
        widget.controller.textMagnifierActive = active;
        if (mounted) setState(() => _magnifying = active);
      },
      child: Stack(
        children: [
          Column(
            children: [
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
                        zoomEnabled: _zoomEnabled || _artZoomed,
                        magnifying: _magnifying,
                        transformationController: _transformation,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
          Positioned(
            top: 8,
            left: 18,
            right: 18,
            child: Align(
              alignment: Alignment.topCenter,
              child: Obx(() {
                final chapter = widget.controller.chapterCompleteToast.value;
                return ChapterCompleteToast(
                  chapterTitle: chapter == null
                      ? null
                      : comicChapterTitleFor(widget.story, chapter),
                );
              }),
            ),
          ),
        ],
      ),
    ),
  );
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
                  ? [
                      UiPigments.comicStageTop,
                      UiPigments.comicStageMiddle,
                      UiPigments.comicStageGreen,
                      UiPigments.comicStageBottom,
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
                        ? [
                            UiPigments.comicHalo,
                            UiPigments.comicHaloEdge,
                            UiPigments.clear,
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
                      ? [UiPigments.comicLeafWash, UiPigments.comicLeafClear]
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
                      ? [
                          UiPigments.clear,
                          UiPigments.lightShadow,
                          UiPigments.deepShadow,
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
  final bool magnifying;
  final TransformationController transformationController;

  const _ComicBookStack({
    required this.pages,
    required this.controller,
    required this.zoomEnabled,
    required this.magnifying,
    required this.transformationController,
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
    // Resolve the destination first. The ImageCache already deduplicates work;
    // a permanent "visited" set incorrectly skips pages evicted from that cache.
    for (final i in [
      current,
      for (var i = from; i <= to; i++)
        if (i != current) i,
    ]) {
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
    final staticCover = controller.storyId == 'shravanabelagola';
    final realPage = controller.currentPage.value.clamp(0, pageCount - 1);
    final showStaticCover = staticCover && realPage == 0;
    final curlPages = staticCover ? pages.skip(1).toList() : pages;
    final curlPage = staticCover ? realPage - 1 : realPage;
    final canTurn =
        !widget.zoomEnabled &&
        !widget.magnifying &&
        widget.transformationController.value == Matrix4.identity();

    void previousPage() {
      if (!canTurn) return;
      if (controller.readerStyle == ReaderStyle.verticalFlow) {
        if (canTurn) controller.verticalController.previous();
        return;
      }
      if (staticCover && realPage == 1) {
        if (canTurn) controller.onPageChanged(0);
        return;
      }
      controller.flipController.flipPrevious();
    }

    void nextPage() {
      if (!canTurn) return;
      if (controller.readerStyle == ReaderStyle.verticalFlow) {
        if (canTurn) controller.verticalController.next();
        return;
      }
      if (showStaticCover) {
        if (canTurn) controller.onPageChanged(1);
        return;
      }
      controller.flipController.flipNext();
    }

    return ReaderPageLayout(
      page: ComicMagnifierViewingArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final page = pages[realPage];
            final stroke = _comicStroke(page);
            final ratio = _printRatio(page);
            // Reuse existing letterbox space. A narrow page can dock beside the
            // handle. Only reserve the missing space on a full-width page.
            final freeY =
                constraints.maxHeight -
                2 * stroke -
                (constraints.maxWidth - 2 * stroke) / ratio;
            final freeX =
                constraints.maxWidth -
                2 * stroke -
                (constraints.maxHeight - 2 * stroke) * ratio;
            final first = page.panels.firstOrNull;
            // Avoid shifting pages whose lettering is entirely in the lower
            // portion of the opening panel, preserving their magnifier pockets.
            final lowerOnly =
                !page.integratedLettering &&
                first != null &&
                first.captionAnchor.name.startsWith('bottom') &&
                first.speechBubbles.every(
                  (bubble) => bubble.position.name.startsWith('bottom'),
                );
            final clearance = freeX >= 100 || lowerOnly
                ? 0.0
                : (112 - freeY).clamp(0.0, 56.0);
            return InteractiveViewer(
              transformationController: widget.transformationController,
              panEnabled: widget.zoomEnabled && !widget.magnifying,
              scaleEnabled: widget.zoomEnabled && !widget.magnifying,
              minScale: 1,
              maxScale: _ComicReaderZoomStageState._maximumZoom,
              // Keep the page reachable while panning; users can move to
              // every edge, but cannot fling the whole comic off-screen.
              boundaryMargin: EdgeInsets.zero,
              clipBehavior: Clip.none,
              // Reserve the outside stroke before fitting the page, never inside it.
              child: Padding(
                // Keep the resting 48 dp magnifier off corner captions.
                padding:
                    EdgeInsets.only(top: clearance) +
                    EdgeInsets.all(_comicStroke(pages[realPage])),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: _printRatio(pages[realPage]),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        // The authored frame supplies the settled edge.
                        // Manuscript depth is painted only during a turn.
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Keep the outline below both captured page surfaces
                          // and the curling sheet. Its geometry is unchanged.
                          DecoratedBox(
                            key: const ValueKey('comic_page_frame'),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                14 - _comicStroke(pages[realPage]),
                              ),
                              border: Border.all(
                                color: Colors.black,
                                strokeAlign: BorderSide.strokeAlignOutside,
                                width: _comicStroke(pages[realPage]),
                              ),
                            ),
                          ),
                          if (controller.readerStyle ==
                              ReaderStyle.verticalFlow)
                            VerticalFlowView(
                              controller: controller.verticalController,
                              currentPage: realPage,
                              itemCount: pageCount,
                              pageLabel: (index) =>
                                  'comic_page_progress'.trParams({
                                    'n': '${index + 1}',
                                    'total': '$pageCount',
                                  }),
                              turnsEnabled: canTurn,
                              onPageChanged: controller.onPageChanged,
                              onPastLastPage: controller.finishComic,
                              itemBuilder: (_, index) => ComicPageView(
                                page: pages[index],
                                decodeWidth: width,
                              ),
                            )
                          else if (showStaticCover)
                            ComicPageView(
                              key: const ValueKey('shravan_static_cover'),
                              page: pages.first,
                              decodeWidth: width,
                            )
                          else
                            PageFlipView(
                              comicSheet: true,
                              paperColor: const Color(0xFFF5F1E8),
                              turnsEnabled: canTurn,
                              controller: controller.flipController,
                              currentPage: curlPage,
                              onPageChanged: (index) =>
                                  controller.onPageChanged(
                                    staticCover ? index + 1 : index,
                                  ),
                              onPastLastPage: controller.finishComic,
                              initialPage: curlPage,
                              gesturesEnabled: canTurn,
                              pages: curlPages
                                  .map<Widget>(
                                    (page) => ComicPageView(
                                      page: page,
                                      decodeWidth: width,
                                    ),
                                  )
                                  .toList(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      controls: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(
            () => AnimatedOpacity(
              opacity: controller.currentPage.value > 0 ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: controller.currentPage.value == 0,
                child: _ComicNavButton(
                  icon: Icons.chevron_left_rounded,
                  onTap: previousPage,
                  isPrimary: false,
                  semanticLabel: 'previous'.tr,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 5, 6, 0),
              child: ReaderPageWheel(
                key: const ValueKey('comic_page_number_pill'),
                captionKey: const ValueKey('comic_page_number'),
                currentPage: realPage,
                pageCount: pageCount,
                enabled: !widget.magnifying,
                onSelected: controller.jumpToPage,
              ),
            ),
          ),
          Obx(() {
            final isLast = controller.currentPage.value == pageCount - 1;
            return _ComicNavButton(
              icon: isLast
                  ? Icons.auto_awesome_rounded
                  : Icons.chevron_right_rounded,
              onTap: nextPage,
              isPrimary: true,
              semanticLabel: isLast
                  ? (quizForStory(
                          controller.storyId,
                          variant: QuizVariant.comic,
                        ).isEmpty
                        ? 'finish'.tr
                        : 'take_quiz'.tr)
                  : 'next'.tr,
            );
          }),
        ],
      ),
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
                        ? [
                            UiPigments.comicButtonTop,
                            UiPigments.comicButtonBottom,
                          ]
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
                        .withValues(
                          alpha: isDark
                              ? (_pressed ? .05 : .09)
                              : (_pressed ? .04 : .09),
                        ),
                blurRadius: isDark ? (_pressed ? 4 : 8) : (_pressed ? 8 : 18),
                spreadRadius: isDark ? 0 : (_pressed ? 0 : 1),
                offset: Offset(0, _pressed ? 2 : (isDark ? 4 : 7)),
              ),
              if (primary && !_pressed)
                BoxShadow(
                  color: (isDark ? ComicInk.chromeGold : AppColors.gold)
                      .withValues(alpha: isDark ? .025 : .05),
                  blurRadius: isDark ? 6 : 28,
                  spreadRadius: isDark ? 0 : 3,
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
                      ? (isDark ? AppColors.onGold : Colors.white)
                      : (isDark ? ComicInk.navIcon : AppColors.maroon),
                  shadows: primary
                      ? [
                          Shadow(
                            color: UiPigments.iconShadow,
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

// Stroke grows outward so the inner canvas retains the authored aspect ratio.
// Measured white paper outside the printed panel, in source pixels.
// One extra texel on measured edges prevents filtered white bleed at low DPR.
// Unlisted pages retain the entire source and their original aspect ratio.
const _paper = {
  'assets/stories/bahubali/comic/page_02.jpeg': (
    width: 1024,
    height: 1536,
    left: 3,
    top: 2,
    right: 2,
    bottom: 1,
  ),
  'assets/stories/bahubali/comic/page_04.jpeg': (
    width: 1024,
    height: 1536,
    left: 5,
    top: 5,
    right: 5,
    bottom: 3,
  ),
  'assets/stories/bahubali/comic/page_07.jpeg': (
    width: 1024,
    height: 1536,
    left: 4,
    top: 5,
    right: 4,
    bottom: 5,
  ),
  'assets/stories/bahubali/comic/page_13.jpeg': (
    width: 1024,
    height: 1536,
    left: 9,
    top: 8,
    right: 11,
    bottom: 5,
  ),
  'assets/stories/bahubali/comic/page_14.jpeg': (
    width: 1024,
    height: 1536,
    left: 4,
    top: 4,
    right: 4,
    bottom: 4,
  ),
  'assets/stories/danthikumara/comic/02.jpg': (
    width: 1086,
    height: 1448,
    left: 12,
    top: 9,
    right: 10,
    bottom: 11,
  ),
  'assets/stories/danthikumara/comic/03.jpg': (
    width: 1199,
    height: 1312,
    left: 7,
    top: 7,
    right: 7,
    bottom: 10,
  ),
  'assets/stories/danthikumara/comic/04.jpg': (
    width: 1024,
    height: 1536,
    left: 12,
    top: 13,
    right: 11,
    bottom: 16,
  ),
  'assets/stories/danthikumara/comic/05.jpg': (
    width: 1086,
    height: 1448,
    left: 8,
    top: 7,
    right: 8,
    bottom: 7,
  ),
  'assets/stories/maharakshasa_vidyadhara/comic/04.jpg': (
    width: 1025,
    height: 1534,
    left: 5,
    top: 5,
    right: 5,
    bottom: 7,
  ),
  'assets/stories/maharakshasa_vidyadhara/comic/05.jpg': (
    width: 1024,
    height: 1535,
    left: 8,
    top: 7,
    right: 7,
    bottom: 8,
  ),
  'assets/stories/namokara_mantra_mahime/comic/page_01.png': (
    width: 1024,
    height: 1536,
    left: 13,
    top: 12,
    right: 12,
    bottom: 11,
  ),
  'assets/stories/namokara_mantra_mahime/comic/page_05.png': (
    width: 1024,
    height: 1536,
    left: 7,
    top: 7,
    right: 6,
    bottom: 7,
  ),
  'assets/stories/namokara_mantra_mahime/comic/page_07.jpg': (
    width: 1024,
    height: 1536,
    left: 8,
    top: 7,
    right: 7,
    bottom: 9,
  ),
  'assets/stories/namokara_mantra_mahime/comic_cover.jpg': (
    width: 720,
    height: 1080,
    left: 0,
    top: 4,
    right: 0,
    bottom: 0,
  ),
};
typedef _Paper = ({
  int width,
  int height,
  int left,
  int top,
  int right,
  int bottom,
});
int _edge(int pixels) => pixels == 0 ? 0 : pixels + 1;
int _printedWidth(_Paper p) => p.width - _edge(p.left) - _edge(p.right);
int _printedHeight(_Paper p) => p.height - _edge(p.top) - _edge(p.bottom);
double _printRatio(ComicPage page) {
  final p = _paper[page.imagePath];
  // Hairline trim must not resize the turn engine between otherwise
  // identical pages. Center the extra sampling allowance in the art only.
  if (p == null ||
      (p.left <= 3 && p.right <= 3 && p.top <= 3 && p.bottom <= 3)) {
    return page.aspectRatio;
  }
  return _printedWidth(p) / _printedHeight(p);
}

Widget _printArea(String path, Widget art) {
  final p = _paper[path];
  if (p == null) return art;
  return ClipRect(
    child: LayoutBuilder(
      builder: (context, box) {
        final sx = box.maxWidth / _printedWidth(p);
        final sy = box.maxHeight / _printedHeight(p);
        final scale = sx > sy ? sx : sy;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left:
                  (box.maxWidth - _printedWidth(p) * scale) / 2 -
                  _edge(p.left) * scale,
              top:
                  (box.maxHeight - _printedHeight(p) * scale) / 2 -
                  _edge(p.top) * scale,
              width: p.width * scale,
              height: p.height * scale,
              child: art,
            ),
          ],
        );
      },
    ),
  );
}

double _comicStroke(ComicPage page) => page.integratedLettering ? 1 : 4;

/// The production page surface, also used by placement regression tests.
/// Artwork keeps its source proportions. Authored panel heights align overlays
/// to painted dividers; every caption floats inside its painted panel.
class ComicPageView extends StatelessWidget {
  final ComicPage page;

  /// Raw-pixel width to decode the page art at — see `_decodeWidth`.
  final int decodeWidth;

  const ComicPageView({
    super.key,
    required this.page,
    required this.decodeWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: _printRatio(page),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14 - _comicStroke(page)),
          child: ColoredBox(
            color: Colors.black,
            child: _ComicPageArt(
              imagePath: page.imagePath,
              decodeWidth: decodeWidth,
              overlayBuilder: (context) =>
                  page.layout == ComicPageLayout.titleCard
                  ? _ComicCoverTitle(title: page.title, subtitle: page.subtitle)
                  : Column(
                      children: [
                        for (final (panelIndex, panel) in page.panels.indexed)
                          Expanded(
                            flex: panel.heightWeight,
                            child: ComicMagnifierPanel(
                              pageId: page.imagePath,
                              panel: panel,
                              child: _PanelZone(
                                pageId: page.imagePath,
                                panelIndex: panelIndex,
                                panel: panel,
                                integratedLettering: page.integratedLettering,
                                // Share Chanakya's existing comic lettering style.
                                chanakyaStyle:
                                    page.imagePath.contains(
                                      '/chanakya_muni/',
                                    ) ||
                                    page.imagePath.contains('/vidyucchora/'),
                              ),
                            ),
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

class _ComicCoverTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _ComicCoverTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    if (title.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xE5241C16), Color(0xFF241C16)],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: const Color(0xFFFFE7AA),
                fontWeight: FontWeight.w800,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFFFF2E1),
                  height: 1.25,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Artwork and lettering share one decoded-frame boundary. Until that frame
/// exists, no caption or magnifier target can float over the loading surface.
class _ComicPageArt extends StatelessWidget {
  final String imagePath;
  final int decodeWidth;
  final WidgetBuilder overlayBuilder;

  const _ComicPageArt({
    required this.imagePath,
    required this.decodeWidth,
    required this.overlayBuilder,
  });

  @override
  Widget build(BuildContext context) => Image.asset(
    imagePath,
    key: ValueKey(imagePath),
    fit: BoxFit.contain,
    // Decode to the size actually drawn rather than the file's full
    // resolution; see `_decodeWidth` on the book stack.
    cacheWidth: decodeWidth,
    frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
      if (!wasSynchronouslyLoaded && frame == null) {
        return const _ComicPageLoading(key: ValueKey('comic-loading'));
      }
      return Stack(
        key: const ValueKey('comic-art-ready'),
        fit: StackFit.expand,
        children: [_printArea(imagePath, child), overlayBuilder(context)],
      );
    },
    errorBuilder: (_, _, _) => const _ComicPageUnavailable(),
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
              ? [UiPigments.comicPanelTop, UiPigments.comicPanelBottom]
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
                        ? UiPigments.comicPanelHighlight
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

/// A real asset failure is visibly different from a decode still in progress.
class _ComicPageUnavailable extends StatelessWidget {
  const _ComicPageUnavailable();
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      key: const ValueKey('comic-art-unavailable'),
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.broken_image_outlined, size: 36),
              const SizedBox(height: 12),
              Text('comic_art_unavailable'.tr, textAlign: TextAlign.center),
            ],
          ),
        ),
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
  final String pageId;
  final int panelIndex;
  final ComicPanel panel;
  final bool chanakyaStyle;
  final bool integratedLettering;

  const _PanelZone({
    required this.pageId,
    required this.panelIndex,
    required this.panel,
    this.chanakyaStyle = false,
    this.integratedLettering = false,
  });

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
        final scale = (width / _referenceWidth).clamp(
          integratedLettering ? .90 : .80,
          1.45,
        );
        final hasBoth =
            panel.captions.isNotEmpty && panel.speechBubbles.isNotEmpty;
        final maxOverlayHeight =
            height *
            (chanakyaStyle ? (hasBoth ? .36 : .34) : (hasBoth ? .25 : .30));
        Widget captionTarget(
          int index,
          String text, {
          bool fitPocket = false,
        }) => ComicMagnifierTarget(
          pageId: pageId,
          id: '$pageId:$panelIndex:caption:$index',
          text: text,
          kind: ComicTextKind.caption,
          child: _CaptionBox(
            text: text,
            scale: scale * panel.captionTextScale,
            chanakyaStyle: chanakyaStyle || integratedLettering,
            integratedLettering: integratedLettering,
            fitPocket: fitPocket,
          ),
        );
        Widget positionedCaption(int index, String text) {
          final zone = panel.captionZones[index];
          // Wide, two-panel art can reach underneath the floating lens
          // control. Leave its corner clear in authored top-row pockets.
          final maxRight =
              panelIndex == 0 &&
                  zone.top < .03 &&
                  zone.left < .892 &&
                  width >= 375
              ? .892
              : 1.0;
          final pocketWidth = zone.width.clamp(0.0, maxRight - zone.left);
          return Positioned(
            left: width * zone.left,
            top: height * zone.top,
            width: width * pocketWidth,
            height: height * zone.height,
            child: Align(
              alignment: Alignment.topLeft,
              child: captionTarget(index, text, fitPocket: true),
            ),
          );
        }

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final (bubbleIndex, bubble) in panel.speechBubbles.indexed)
              _anchored(
                bubble.position,
                safeZone: bubble.safeZone,
                panelSize: Size(width, height),
                maxWidth: width * bubble.maxWidthFactor,
                maxHeight: maxOverlayHeight,
                child: ComicMagnifierTarget(
                  pageId: pageId,
                  id: '$pageId:$panelIndex:dialogue:$bubbleIndex',
                  text: bubble.line,
                  speaker: bubble.character,
                  kind: ComicTextKind.dialogue,
                  child: _ComicBubble(
                    bubble: bubble,
                    scale: scale * bubble.textScale,
                    chanakyaStyle: chanakyaStyle || integratedLettering,
                    integratedLettering: integratedLettering,
                  ),
                ),
              ),
            if (panel.captionZones.isNotEmpty)
              for (final (index, caption) in panel.captions.indexed)
                positionedCaption(index, caption)
            else if (panel.captions.isNotEmpty)
              _anchored(
                panel.captionAnchor,
                contentDrivenWidth: true,
                safeZone: panel.captionSafeZone,
                panelSize: Size(width, height),
                maxWidth: width * panel.captionWidthFactor,
                maxHeight: maxOverlayHeight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (captionIndex, caption)
                        in panel.captions.indexed)
                      captionTarget(captionIndex, caption),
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
    bool contentDrivenWidth = false,
    ComicOverlayZone? safeZone,
    Size? panelSize,
  }) {
    if (safeZone != null && panelSize != null) {
      final pocketWidth = panelSize.width * safeZone.width;
      return Positioned(
        left: panelSize.width * safeZone.left,
        top: panelSize.height * safeZone.top,
        width: pocketWidth,
        height: panelSize.height * safeZone.height,
        child: Align(
          alignment: Alignment.topLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: contentDrivenWidth
                ? ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: maxWidth < pocketWidth ? maxWidth : pocketWidth,
                    ),
                    child: child,
                  )
                : SizedBox(width: pocketWidth, child: child),
          ),
        ),
      );
    }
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

/// A compact narration box that keeps the artwork visible through its paper.
/// The same styling is used for every narration overlay.
class _CaptionBox extends StatelessWidget {
  final String text;
  final double scale;
  final bool chanakyaStyle;
  final bool integratedLettering;
  final bool fitPocket;

  const _CaptionBox({
    required this.text,
    required this.scale,
    this.chanakyaStyle = false,
    this.integratedLettering = false,
    this.fitPocket = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!fitPocket) return _box(scale);
    return LayoutBuilder(
      builder: (context, bounds) {
        final defaults = DefaultTextStyle.of(context);
        TextStyle resolved(double value) =>
            defaults.style.merge(_style(value)).copyWith(inherit: false);
        // Rewrap at the final size so a longer line uses the entire pocket
        // instead of shrinking its original, taller line breaks as an image.
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          locale: Localizations.localeOf(context),
          textScaler: MediaQuery.textScalerOf(context),
          textHeightBehavior: defaults.textHeightBehavior,
        );
        bool fits(double candidate) {
          painter.text = TextSpan(text: text, style: resolved(candidate));
          final width = (bounds.maxWidth - 12.5 * candidate).clamp(
            1.0,
            bounds.maxWidth,
          );
          painter.layout(maxWidth: width);
          return painter.height + 7.5 * candidate + .75 <= bounds.maxHeight;
        }

        var best = scale;
        if (!fits(scale)) {
          var upper = scale;
          best = 0;
          while (upper - best > .005) {
            final middle = (upper + best) / 2;
            if (fits(middle)) {
              best = middle;
            } else {
              upper = middle;
            }
          }
        }
        painter.dispose();
        return _box(best, style: resolved(best));
      },
    );
  }

  TextStyle _style(double scale) => chanakyaStyle
      ? AppFonts.body(
          Get.locale,
          base: TextStyle(
            fontSize: (integratedLettering ? 13 : 12) * scale,
            height: fitPocket ? 1.11 : 1.16,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF241A14),
          ),
        )
      : AppFonts.quote(
          Get.locale,
          base: TextStyle(
            fontSize: 10 * scale,
            height: 1.18,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        );

  Widget _box(double scale, {TextStyle? style}) {
    return Container(
      margin: EdgeInsets.only(bottom: fitPocket ? 0 : 3 * scale),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5 * scale),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: chanakyaStyle ? .16 : .18),
            blurRadius: (chanakyaStyle ? 3 : 4) * scale,
            offset: Offset(0, 1.5 * scale),
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: (fitPocket ? 5 : (chanakyaStyle ? 7 : 6)) * scale,
          vertical: (fitPocket ? 2.5 : (chanakyaStyle ? 4.5 : 3.5)) * scale,
        ),
        decoration: BoxDecoration(
          color: chanakyaStyle
              ? const Color(0xFFFFF8E9).withValues(alpha: .95)
              : Colors.white.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(5 * scale),
          border: Border.all(
            color: chanakyaStyle
                ? const Color(0xFF33251C).withValues(alpha: .78)
                : Colors.black.withValues(alpha: .78),
            width: chanakyaStyle ? 1.25 * scale : 1,
          ),
        ),
        child: Text(text, style: style ?? _style(scale)),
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
  final bool chanakyaStyle;
  final bool integratedLettering;

  const _ComicBubble({
    required this.bubble,
    required this.scale,
    this.chanakyaStyle = false,
    this.integratedLettering = false,
  });

  bool get _tailOnBottom =>
      bubble.tail == BubbleTail.bottomLeft ||
      bubble.tail == BubbleTail.bottomRight;

  bool get _tailOnRight =>
      bubble.tail == BubbleTail.topRight ||
      bubble.tail == BubbleTail.bottomRight;

  bool get _isThought => bubble.kind == BubbleKind.thought;

  bool get _lateralTail =>
      bubble.tail == BubbleTail.leftUp || bubble.tail == BubbleTail.leftDown;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BubbleShapePainter(
        tailOnRight: _tailOnRight,
        tailOnBottom: _tailOnBottom,
        scale: scale,
        thought: _isThought,
        lateralTail: _lateralTail,
        tailRises: bubble.tail == BubbleTail.leftUp,
        tailTipFraction: bubble.tailTipFraction,
        chanakyaStyle: chanakyaStyle,
        tailLength: integratedLettering ? 13 : 8,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          (chanakyaStyle ? (_lateralTail ? (_isThought ? 26 : 18) : 10) : 8) *
              scale,
          (_lateralTail ? 6 : (_tailOnBottom ? 6 : (_isThought ? 17 : 11))) *
              scale,
          (chanakyaStyle ? 10 : 8) * scale,
          (_lateralTail
                  ? 6
                  : (_tailOnBottom
                        ? (_isThought ? 17 : (integratedLettering ? 16 : 11))
                        : 6)) *
              scale,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_isThought && !integratedLettering) ...[
              Text(
                bubble.character.toUpperCase(),
                style: AppFonts.display(
                  Get.locale,
                  base: TextStyle(
                    fontSize: (chanakyaStyle ? 8 : 7) * scale,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .2,
                    color: chanakyaStyle
                        ? const Color(0xFF463223)
                        : Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              bubble.line,
              textAlign: integratedLettering ? TextAlign.center : null,
              style: chanakyaStyle
                  ? (integratedLettering ? AppFonts.body : AppFonts.display)(
                      Get.locale,
                      base: TextStyle(
                        fontSize: (integratedLettering ? 14 : 11.5) * scale,
                        height: 1.12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF241A14),
                      ),
                    )
                  : Get.locale?.languageCode == 'en'
                  ? TextStyle(
                      fontFamily: 'Bangers',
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
  final bool thought;
  final bool lateralTail;
  final bool tailRises;
  final double? tailTipFraction;
  final double tailLength;
  final bool chanakyaStyle;

  _BubbleShapePainter({
    required this.tailOnRight,
    required this.tailOnBottom,
    required this.scale,
    this.thought = false,
    this.lateralTail = false,
    this.tailRises = false,
    this.tailTipFraction,
    this.tailLength = 8,
    this.chanakyaStyle = false,
  });

  static const _tailSpan = 15.0;

  @override
  void paint(Canvas canvas, Size size) {
    final drop = (thought ? 16.0 : tailLength) * scale;
    final bodyTop = lateralTail || tailOnBottom ? 0.0 : drop;
    final bodyBottom = !lateralTail && tailOnBottom
        ? size.height - drop
        : size.height;
    final bodyRect = Rect.fromLTRB(
      lateralTail ? drop : 0,
      bodyTop,
      size.width,
      bodyBottom,
    );
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          bodyRect,
          Radius.circular((thought ? 19 : 13) * scale),
        ),
      );

    final fill = Paint()
      ..color = chanakyaStyle ? const Color(0xFFFFFAEF) : Colors.white;
    final outline = Paint()
      ..color = chanakyaStyle ? const Color(0xFF33251C) : Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = (chanakyaStyle ? 1.35 : 1.2) * scale;
    if (thought) {
      canvas.drawShadow(
        body,
        Colors.black.withValues(alpha: .18),
        2 * scale,
        false,
      );
      canvas.drawPath(body, fill);
      canvas.drawPath(body, outline);
      final side = tailOnRight ? 1.0 : -1.0;
      final startX = size.width * (tailOnRight ? .76 : .24);
      final edgeY = tailOnBottom ? bodyRect.bottom : bodyRect.top;
      final direction = tailOnBottom ? 1.0 : -1.0;
      for (final (step, radius) in [(0, 4.2), (1, 2.4)]) {
        final center = lateralTail
            ? Offset(
                bodyRect.left - (5 + step * 8) * scale,
                size.height * .5 + (tailRises ? -1 : 1) * step * 6 * scale,
              )
            : Offset(
                startX + side * step * 9 * scale,
                edgeY + direction * (5 + step * 8) * scale,
              );
        canvas.drawCircle(center, radius * scale, fill);
        canvas.drawCircle(center, radius * scale, outline);
      }
      return;
    }

    // Tail sits on the inner third of the bubble, pointing further inward.
    final span = _tailSpan * scale;
    final baseX = tailOnRight ? size.width * 0.60 : size.width * 0.14;
    final tipX = tailTipFraction != null
        ? size.width * tailTipFraction!
        : chanakyaStyle
        ? size.width * (tailOnRight ? .90 : .07)
        : tailOnRight
        ? size.width * .90
        : size.width * -.12;
    final tail = Path();
    if (lateralTail) {
      final baseY = size.height * .52;
      tail.moveTo(bodyRect.left + 1, baseY - span / 2);
      tail.lineTo(bodyRect.left + 1, baseY + span / 2);
      tail.lineTo(0, baseY + (tailRises ? -drop : drop));
    } else if (tailOnBottom) {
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
    canvas.drawPath(silhouette, fill);
    canvas.drawPath(silhouette, outline);
  }

  @override
  bool shouldRepaint(covariant _BubbleShapePainter oldDelegate) =>
      oldDelegate.tailOnRight != tailOnRight ||
      oldDelegate.tailOnBottom != tailOnBottom ||
      oldDelegate.scale != scale ||
      oldDelegate.thought != thought ||
      oldDelegate.lateralTail != lateralTail ||
      oldDelegate.tailRises != tailRises ||
      oldDelegate.tailTipFraction != tailTipFraction ||
      oldDelegate.tailLength != tailLength ||
      oldDelegate.chanakyaStyle != chanakyaStyle;
}
