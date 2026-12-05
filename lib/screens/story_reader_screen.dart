import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../data/sample_quiz.dart';
import '../data/padmavathi_hombucha_story.dart';
import '../data/namokara_mantra_mahime_story.dart';
import '../models/story.dart';
import '../models/story_page.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/decorations.dart';
import '../widgets/glossary_text.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/page_flip_view.dart';
import '../widgets/reader_page_wheel.dart';
import '../widgets/reader_completion.dart';
import '../widgets/reading_access_gate.dart';
import '../widgets/vertical_flow_view.dart';
import '../widgets/scene_decor.dart';
import '../widgets/story_image.dart';
import 'quiz_intro_screen.dart';

class ReaderController extends GetxController {
  final String storyId;
  ReaderController(this.storyId);
  late final ReaderStyle readerStyle;
  final VerticalFlowController verticalController = VerticalFlowController();
  final PageFlipViewController flipController = PageFlipViewController();
  final RxInt currentPage = 0.obs;
  int pageCount = 0;
  late final int initialPage;
  VoidCallback? onStoryFinished;
  late final String _profileId;
  late final bool Function()? _target;
  bool _finished = false;
  SettingsService get _settings => Get.find<SettingsService>();
  ProgressService get _progress => Get.find<ProgressService>();

  void finishStory() {
    if (isClosed || _finished || !_mayRead) return;
    _finished = true;
    _progress.finishStoryReading(storyId);
    onStoryFinished?.call();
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
    readerStyle = _settings.readerStyle.value;
    pageCount = storyForId(storyId).pages.length;
    initialPage = _progress.readerPosition(storyId).clamp(0, pageCount - 1);
    currentPage.value = initialPage;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isClosed && _mayRead) _progress.recordStoryOpened();
    });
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
    currentPage.value = index;
    _progress.saveReaderPosition(storyId, index);
  }

  void jumpToPage(int index) => onPageChanged(index);
}

class StoryReaderScreen extends StatelessWidget {
  final String storyId;
  late final ReaderController controller = Get.put(ReaderController(storyId));

  final LanguageService languageService = Get.find<LanguageService>();

  StoryReaderScreen({super.key, Story? story, String? storyId})
    : storyId = story?.id ?? storyId ?? 'bahubali';

  @override
  Widget build(BuildContext context) => ReadingAccessGate(
    storyId: storyId,
    kind: ReadingTimeKind.story,
    builder: _buildReader,
  );

  Widget _buildReader(BuildContext context) {
    Theme.of(
      context,
    ); // Refresh reader chrome without recreating its controller.
    return Obx(() {
      languageService.currentLocale.value;
      final story = storyForId(storyId);
      final pageCount = story.pages.length;
      controller.pageCount = pageCount;
      controller.onStoryFinished ??= () => showReaderCompletion(
        context,
        story: storyForId(storyId),
        hasQuiz: quizForStory(storyId).isNotEmpty,
        openQuiz: () => Get.off(() => QuizIntroScreen(storyId: storyId)),
      );

      final mood = story.pages[controller.currentPage.value].mood;
      final scene = SceneTheme.of(mood);

      return Scaffold(
        backgroundColor: AppColors.cream,
        // No AppBar. The back affordance, the title and the language toggle
        // float independently over the atmosphere, each on its own pane of
        // glass, so the reader opens on a storybook page rather than on a
        // rectangular bar of chrome.
        body: _ReaderAtmosphere(
          mood: mood,
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: Padding(
                        // Top inset clears the floating chrome above.
                        padding: const EdgeInsets.fromLTRB(18, 76, 18, 8),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 820),
                            child: _BookStack(
                              story: story,
                              controller: controller,
                              pageCount: pageCount,
                              scene: scene,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
                // Floating chrome. Laid out in a Stack rather than a Row so
                // the title centres on the *screen* and stays centred no
                // matter how wide the language pill grows in Kannada.
                Positioned(
                  top: 8,
                  left: 14,
                  right: 14,
                  child: FloatingPageHeader(
                    title: storyReaderDisplayTitle(story),
                    titleStyle: story.id == padmavathiHombuchaId
                        ? AppFonts.display(
                            Get.locale,
                            base: TextStyle(
                              color: AppColors.ink,
                              fontSize: 20,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                            ),
                          )
                        : null,
                    balanceStoryTitle: true,
                    fitTitle: story.shortTitle != null,
                    preferSingleLine: story.shortTitle != null,
                    titleKey: const ValueKey('story_reader_header_title'),
                    trailing: const LanguageToggleButton(circular: true),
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

/// Reader chrome uses the same localized label as the story cards.
String storyReaderDisplayTitle(Story story) => story.displayTitle;

/// One glass reading surface and a separate navigation rail. Controls stay
/// outside the swipe target and never cover prose or illustrations.
class _BookStack extends StatefulWidget {
  final Story story;
  final ReaderController controller;
  final int pageCount;
  final SceneTheme scene;

  const _BookStack({
    required this.story,
    required this.controller,
    required this.pageCount,
    required this.scene,
  });

  @override
  State<_BookStack> createState() => _BookStackState();
}

class _BookStackState extends State<_BookStack> {
  /// How many scenes either side of the current one to keep decoded.
  static const _precacheRadius = 2;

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

  /// Warms only nearby illustrations to keep page turns smooth without
  /// decoding an entire story into the image cache.
  void _precacheWindow() {
    final pages = widget.story.pages;
    final current = widget.controller.currentPage.value;
    final from = (current - _precacheRadius).clamp(0, pages.length - 1);
    final to = (current + _precacheRadius).clamp(0, pages.length - 1);
    // Resolve every window, including on return after ImageCache eviction.
    // The cache itself deduplicates pending and retained decodes. Prioritize
    // the destination before its neighbours, as the comic reader does.
    final indices = <int>[
      current,
      for (var i = from; i <= to; i++)
        if (i != current) i,
    ];
    for (final i in indices) {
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
    final scene = widget.scene;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navBand = ReaderPageWheel.footerExtent(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          bottom: navBand,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              // A whisper of the scene's accent around the card's rim, so
              // the page itself shifts colour with the story and not just
              // the background behind it.
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow.withValues(alpha: isDark ? .12 : .06),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: GlassSurface(
              blurSigma: 0,
              borderRadius: BorderRadius.circular(30),
              fill: Color.alphaBlend(
                scene.accent.withValues(alpha: isDark ? .10 : .07),
                AppColors.creamCard.withValues(alpha: .88),
              ),
              border: Border.all(
                color: scene.accent.withValues(alpha: isDark ? .22 : .18),
                width: 1.4,
              ),
              boxShadow: const [],
              child: controller.readerStyle == ReaderStyle.verticalFlow
                  ? VerticalFlowView(
                      controller: controller.verticalController,
                      currentPage: controller.currentPage.value,
                      itemCount: pageCount,
                      pageLabel: (index) => 'comic_page_progress'.trParams({
                        'n': '${index + 1}',
                        'total': '$pageCount',
                      }),
                      onPageChanged: controller.onPageChanged,
                      onPastLastPage: controller.finishStory,
                      itemBuilder: (_, index) => _BookPageSurface(
                        page: story.pages[index],
                        pageIndex: index,
                        showScrollIndicator:
                            story.id == padmavathiHombuchaId ||
                            story.id == namokaraMantraMahimeId,
                      ),
                    )
                  : PageFlipView(
                      paperColor: AppColors.creamCard,
                      controller: controller.flipController,
                      onPageChanged: controller.onPageChanged,
                      onPastLastPage: controller.finishStory,
                      initialPage: controller.initialPage,
                      currentPage: controller.currentPage.value,
                      pages: story.pages
                          .asMap()
                          .entries
                          .map<Widget>(
                            (entry) => _BookPageSurface(
                              page: entry.value,
                              pageIndex: entry.key,
                              showScrollIndicator:
                                  story.id == padmavathiHombuchaId ||
                                  story.id == namokaraMantraMahimeId,
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
        ),
        // Page navigation is the primary control on this screen: big, warm
        // and gradient-filled, deliberately unlike the small neutral glass
        // back button floating at the top-left.
        Positioned(
          left: 0,
          right: 0,
          bottom: 6,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(
                () => IgnorePointer(
                  ignoring: controller.currentPage.value == 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: controller.currentPage.value == 0 ? .25 : 1,
                    child: ReaderArrowButton(
                      icon: Icons.chevron_left_rounded,
                      isPrimary: false,
                      semanticLabel: 'previous'.tr,
                      onTap: controller.readerStyle == ReaderStyle.verticalFlow
                          ? controller.verticalController.previous
                          : controller.flipController.flipPrevious,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Obx(
                  () => Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                    child: ReaderPageWheel(
                      currentPage: controller.currentPage.value,
                      pageCount: pageCount,
                      onSelected: controller.jumpToPage,
                    ),
                  ),
                ),
              ),
              Obx(
                () => ReaderArrowButton(
                  icon: controller.currentPage.value == pageCount - 1
                      ? Icons.auto_awesome_rounded
                      : Icons.chevron_right_rounded,
                  isPrimary: true,
                  semanticLabel: controller.currentPage.value == pageCount - 1
                      ? (quizForStory(controller.storyId).isEmpty
                            ? 'finish'.tr
                            : 'take_quiz'.tr)
                      : 'next'.tr,
                  onTap: controller.readerStyle == ReaderStyle.verticalFlow
                      ? controller.verticalController.next
                      : controller.flipController.flipNext,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReaderAtmosphere extends StatelessWidget {
  final SceneMood mood;
  final Widget child;
  const _ReaderAtmosphere({required this.mood, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Same resolver the reading card uses, so the wash behind the page and
    // the page itself are always the same colour story.
    final accent = SceneTheme.of(mood).accent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(.8, -.8),
          radius: 1.45,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: dark ? .20 : .10),
              AppColors.cream,
            ),
            AppColors.cream,
            Color.alphaBlend(
              SceneTheme.calmTeal.withValues(alpha: dark ? .16 : .06),
              AppColors.cream,
            ),
          ],
          stops: const [0, .58, 1],
        ),
      ),
      child: child,
    );
  }
}

/// One reading surface shared by all stories and layouts.
/// Each page owns its opaque paper and decoration so the whole sheet curls.
/// Reader chrome remains outside the captured surface.
class _BookPageSurface extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;
  final bool showScrollIndicator;
  const _BookPageSurface({
    required this.page,
    required this.pageIndex,
    required this.showScrollIndicator,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scene = SceneTheme.of(page.mood);
    return ColoredBox(
      color: Color.alphaBlend(
        scene.accent.withValues(alpha: isDark ? .10 : .07),
        AppColors.creamCard,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: StoryCardDecorPainter(
                accent: scene.accent,
                isDark: isDark,
              ),
            ),
          ),
          _BookPageContent(
            page: page,
            pageIndex: pageIndex,
            showScrollIndicator: showScrollIndicator,
          ),
        ],
      ),
    );
  }
}

class _BookPageContent extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;
  final bool showScrollIndicator;
  const _BookPageContent({
    required this.page,
    required this.pageIndex,
    required this.showScrollIndicator,
  });

  @override
  Widget build(BuildContext context) {
    final illustrated =
        page.layoutType != StoryPageLayout.textOnly &&
        page.imagePath.isNotEmpty;
    if (!illustrated) {
      return _ProseText(
        page: page,
        pageIndex: pageIndex,
        showScrollIndicator: showScrollIndicator,
        centerWhenShort: true,
      );
    }
    final ratio = page.imageAspectRatio;
    if (ratio != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final cover = page.layoutType == StoryPageLayout.cover;
          final coverHeight = constraints.maxHeight * .52;
          return _ProseText(
            page: page,
            pageIndex: pageIndex,
            showScrollIndicator: showScrollIndicator,
            illustration: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: cover ? coverHeight * ratio : 580,
              ),
              child: AspectRatio(
                aspectRatio: ratio,
                child: StoryImage(
                  imagePath: page.imagePath,
                  fit: BoxFit.contain,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          );
        },
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final art = _ReaderIllustration(imagePath: page.imagePath);
        final prose = _ProseText(page: page, pageIndex: pageIndex);
        final cover = page.layoutType == StoryPageLayout.cover;
        final aspectRatio = switch (page.imagePath) {
          'assets/stories/parshvanath/story/page_09.jpg' => 1448 / 1086,
          _ => cover ? 2 / 3 : 16 / 9,
        };
        final heightFraction = cover ? .62 : .54;
        // Keep artwork above a scrollable prose area on short viewports.
        final imageWidth = math.min(
          (constraints.maxWidth - 20).clamp(0.0, double.infinity),
          (constraints.maxHeight * heightFraction * aspectRatio).clamp(
            0.0,
            double.infinity,
          ),
        );
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
              child: Center(
                child: SizedBox(
                  width: imageWidth,
                  height: imageWidth / aspectRatio,
                  child: art,
                ),
              ),
            ),
            Expanded(child: prose),
          ],
        );
      },
    );
  }
}

class _ReaderIllustration extends StatelessWidget {
  final String imagePath;
  const _ReaderIllustration({required this.imagePath});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      key: const ValueKey('story_illustration_frame'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.gold.withValues(alpha: .96),
            AppColors.saffronDeep.withValues(alpha: .92),
            AppColors.goldDeep.withValues(alpha: .98),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: isDark ? .12 : .06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(1.4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: AppColors.creamCard.withValues(alpha: .72),
              width: .8,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              // Two older illustrations are closer to 4:3. Contain keeps
              // their full composition inside the shared landscape frame.
              child: StoryImage(imagePath: imagePath, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

/// The reading face for story prose.
///
/// Young readers get rounded Baloo 2 rather than the app's Nunito body — it
/// is the display face already used for headings, and at prose size it reads
/// as a storybook rather than a document. Two deliberate exceptions:
///
///  * Hindi and Kannada keep [AppFonts.body], whose Devanagari and Kannada
///    coverage is the known-good one; and
///  * the dyslexia-friendly setting still wins outright, since Atkinson
///    Hyperlegible is chosen for legibility, not for charm.
TextStyle _proseStyle(
  Locale? locale, {
  required bool dyslexic,
  required double fontSize,
  required double height,
}) {
  final base = TextStyle(
    fontSize: fontSize,
    height: height,
    // Baloo runs light at prose weight; w500 gives it the ink of a printed
    // children's book without tipping into bold.
    fontWeight: FontWeight.w500,
    color: AppColors.ink,
  );
  final isEnglish = locale == null || locale.languageCode == 'en';
  if (isEnglish && !dyslexic) return AppFonts.display(locale, base: base);
  return AppFonts.body(locale, dyslexic: dyslexic, base: base);
}

class _ProseText extends StatelessWidget {
  final StoryPage page;
  final int pageIndex;
  final bool centerWhenShort;
  final Widget? illustration;
  final bool showScrollIndicator;

  const _ProseText({
    required this.page,
    required this.pageIndex,
    this.centerWhenShort = false,
    this.illustration,
    this.showScrollIndicator = false,
  });

  @override
  Widget build(BuildContext context) {
    final locale = Get.locale;
    return Padding(
      // Navigation sits outside the card, leaving balanced reading margins.
      // Tighter than it looks: prose is now set two points larger in Baloo,
      // which is a wide face, so the old 28/24 margins pushed even a short
      // opening page into scrolling on a 390pt phone. The decorative washes
      // give the page its air now, so the text can have the room back.
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Obx(() {
        final settings = Get.find<SettingsService>();
        final size = settings.textSize.value;
        final k = AppFonts.isKannada(locale) ? .86 : 1.0;
        final scene = SceneTheme.of(page.mood);
        final scrollController = VerticalFlowProseController();
        return LayoutBuilder(
          builder: (context, constraints) {
            final scrollView = SingleChildScrollView(
              key: ValueKey('living_story_scroll_surface_$pageIndex'),
              controller: scrollController,
              physics: VerticalFlowProseController.physicsOf(context),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: centerWhenShort ? constraints.maxHeight : 0,
                ),
                child: Align(
                  alignment: centerWhenShort
                      ? Alignment.center
                      : Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 580),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (illustration != null) ...[
                          illustration!,
                          const SizedBox(height: 16),
                        ],
                        if (page.layoutType == StoryPageLayout.cover)
                          Text(
                            page.title,
                            textAlign: TextAlign.center,
                            style: AppFonts.display(
                              locale,
                              base: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(color: AppColors.ink),
                            ),
                          )
                        else if (illustration == null)
                          SceneMotif(kind: scene.motif, accent: scene.accent),
                        if (illustration == null ||
                            page.layoutType == StoryPageLayout.cover)
                          const SizedBox(height: 12),
                        GlossaryText(
                          text: page.text,
                          textAlign: TextAlign.start,
                          style: _proseStyle(
                            locale,
                            dyslexic: settings.dyslexiaFriendlyFont.value,
                            fontSize: size.storyBodySize * k,
                            height:
                                settings.lineSpacing.value.heightMultiplier +
                                .15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            if (!showScrollIndicator) return scrollView;
            return RawScrollbar(
              controller: scrollController,
              thumbVisibility: true,
              thickness: 4,
              radius: const Radius.circular(3),
              thumbColor: AppColors.inkSoft.withValues(alpha: .7),
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(
                    context,
                  ).copyWith(scrollbars: false),
                  child: scrollView,
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
