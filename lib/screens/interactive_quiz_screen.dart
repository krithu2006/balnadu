import '../widgets/floating_page_header.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/interactive_quiz_repository.dart';
import '../data/story_artwork_dimensions.dart';
import '../data/sample_stories.dart';
import '../data/search_taxonomy.dart';
import '../models/interactive_quiz.dart';
import '../models/story_progress.dart';
import '../services/language_service.dart';
import '../services/parent_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../utils/verified_haptic_operation.dart';
import '../widgets/comic_panel_view.dart';
import '../widgets/achievement_reveal.dart';
import '../widgets/glass.dart';
import '../widgets/language_toggle_button.dart';
import '../widgets/quiz_profile_changed.dart';
import '../widgets/reading_access_gate.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/story_image.dart';
import 'comic_reader_screen.dart';
import 'home_screen.dart';
import 'story_detail_screen.dart';

class InteractiveQuizScreen extends StatefulWidget {
  final String storyId;
  final QuizVariant variant;
  const InteractiveQuizScreen({
    super.key,
    required this.storyId,
    required this.variant,
  });
  @override
  State<InteractiveQuizScreen> createState() => _InteractiveQuizScreenState();
}

class _InteractiveQuizScreenState extends State<InteractiveQuizScreen> {
  late final InteractiveQuizSession session;
  final scroll = ScrollController();
  String? activeLeft;
  final profiles = Get.find<ProfileService>();
  late final String _profileId;
  late final bool Function()? _target;
  bool get _ownsRun =>
      profiles.activeProfileId.value == _profileId && (_target?.call() ?? true);
  VerifiedHapticOperation? _resultFeedback;
  @override
  void initState() {
    super.initState();
    _profileId = profiles.activeProfileId.value;
    _target = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
    session = InteractiveQuizSession(
      interactiveQuizForStory(widget.storyId, variant: widget.variant),
    );
  }

  @override
  void dispose() {
    _resultFeedback?.dispose();
    session.dispose();
    scroll.dispose();
    super.dispose();
  }

  void next() {
    final route = ModalRoute.of(context);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!_ownsRun ||
        route?.isCurrent != true ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        quietHoursBlockReading ||
        !session.submitted ||
        session.finished) {
      return;
    }
    final finishing = session.index == session.questions.length - 1;
    if (finishing) {
      _resultFeedback ??= VerifiedHapticOperation.capture(
        isCurrent: () => mounted && route?.isCurrent == true,
      );
      if (!session.question.isPreview) {
        Get.find<ProgressService>().recordQuizResult(
          storyId: widget.storyId,
          storyTitle: storyForId(widget.storyId).title,
          score: session.score,
          total: session.questions.length * 10,
          quizId: quizVariantId(widget.storyId, widget.variant),
          answers: session.answers,
        );
      }
      _resultFeedback?.confirmation();
    }
    setState(() {
      session.next();
      activeLeft = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) scroll.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    Get.find<LanguageService>().currentLocale.value;
    if (!_ownsRun) {
      return const QuizProfileChanged();
    }
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final questions = interactiveQuizForStory(
      widget.storyId,
      variant: widget.variant,
    );
    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('quiz_title'.tr)),
        body: Center(child: Text('iq_unavailable'.tr)),
      );
    }
    final q = questions[session.index];
    final body = _quizBody(q, questions, reduced);
    return Scaffold(
      body: q.isPreview
          ? GlassPageAtmosphere(
              lotusBorder: true,
              lotusPlacement: LotusPlacement.detail,
              child: body,
            )
          : body,
    );
  });

  Widget _quizBody(
    InteractiveQuiz q,
    List<InteractiveQuiz> questions,
    bool reduced,
  ) => SafeArea(
    child: FloatingPageOverlay(
      protectScrollUnder: q.isPreview,
      collapseOnScroll: true,
      header: FloatingPageHeader(
        title: q.isPreview ? 'iq_header'.tr : storyForId(widget.storyId).title,
        trailing: const LanguageToggleButton(circular: true),
      ),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: session.finished
                ? _results(questions)
                : FloatingPageScrollView(
                    underlapAtRest: q.isPreview,
                    controller: scroll,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      FloatingPageOverlay.bodyTopPadding,
                      16,
                      16,
                    ),
                    children: [
                      Text(
                        q.isPreview
                            ? storyForId(widget.storyId).title
                            : 'iq_${widget.variant.name}'.tr,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (q.isPreview) ...[
                        Text('iq_${widget.variant.name}'.tr),
                        Text('iq_content_review'.tr),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        'iq_progress'.trParams({
                          'current': '${session.index + 1}',
                          'total': '${questions.length}',
                        }),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: (session.index + 1) / questions.length,
                        minHeight: 4,
                      ),
                      const SizedBox(height: 20),
                      AnimatedSwitcher(
                        duration: reduced
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        child: Text(
                          q.question,
                          key: ValueKey(q.id),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (q.instruction.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(q.instruction),
                        ),
                      if (q.imagePath case final image?)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: q.fullScene
                              ? Semantics(
                                  image: true,
                                  label: q.sceneLabel ?? 'iq_full_scene'.tr,
                                  child: _QuizArtwork(
                                    path: image,
                                    maxHeight: 340,
                                  ),
                                )
                              : ComicPanelView(
                                  asset: image,
                                  semanticLabel: 'iq_scene'.tr,
                                  region: q.bottomPanel
                                      ? const Rect.fromLTRB(0, .495, 1, 1)
                                      : const Rect.fromLTRB(0, 0, 1, .475),
                                ),
                        ),
                      const SizedBox(height: 12),
                      ..._inputs(q),
                      if (q.hint.isNotEmpty)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            key: const ValueKey('quiz_hint'),
                            icon: const Icon(Icons.lightbulb_outline),
                            onPressed: () => setState(session.revealHint),
                            label: Text('iq_hint'.tr),
                          ),
                        ),
                      if (session.hintVisible) Text(q.hint),
                      const SizedBox(height: 12),
                      if (!session.submitted)
                        FilledButton(
                          key: const ValueKey('quiz_submit'),
                          onPressed: session.canSubmit
                              ? () => setState(session.submit)
                              : null,
                          child: Text(switch (q.type) {
                            QuizQuestionType.ordering => 'iq_order'.tr,
                            QuizQuestionType.matching => 'iq_matches'.tr,
                            QuizQuestionType.multiSelect => 'iq_confirm'.tr,
                            _ => 'iq_submit'.tr,
                          }),
                        )
                      else ...[
                        _answerFeedback(q),
                        FilledButton(
                          key: const ValueKey('quiz_next'),
                          onPressed: next,
                          child: Text('next'.tr),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    ),
  );

  Widget _answerFeedback(InteractiveQuiz question) {
    final correct = question.accepts(session.answer);
    return Semantics(
      liveRegion: true,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(18),
        fill: correct ? AppColors.softGreenTint : AppColors.glassFillStrong,
        border: Border.all(
          color: correct ? AppColors.softGreenDeep : AppColors.glassBorder,
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AchievementReveal(
              duration: const Duration(milliseconds: 240),
              child: Icon(
                correct ? Icons.check_circle_outline : Icons.info_outline,
                color: correct ? AppColors.softGreenDeep : AppColors.inkSoft,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              correct ? question.correctFeedback : question.incorrectFeedback,
            ),
            if (!correct) ...[
              const SizedBox(height: 12),
              Text(
                'iq_correct'.tr,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(answerText(question, question.solution)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(
    String id,
    String text,
    bool selected,
    VoidCallback? onTap, {
    Widget? trailing,
    String? artwork,
    bool? correct,
  }) {
    final colors = Theme.of(context).colorScheme;
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final radius = BorderRadius.circular(18);
    final selectedFill = correct == true
        ? AppColors.softGreenTint
        : colors.primaryContainer;
    final selectedRim = correct == true
        ? AppColors.softGreenDeep
        : colors.primary;
    return Semantics(
      selected: selected,
      button: true,
      value: correct == null
          ? null
          : (correct ? 'quiz_correct' : 'quiz_wrong').tr,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: SpringPressFeedback.builder(
          enabled: onTap != null,
          builder: (context, states) => TweenAnimationBuilder<double>(
            tween: Tween(end: selected || correct == true ? 1 : 0),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 190),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => GlassSurface(
              borderRadius: radius,
              fill: Color.lerp(
                session.question.isPreview
                    ? colors.surfaceContainerLow.withValues(alpha: .80)
                    : colors.surfaceContainerLow,
                selectedFill,
                value,
              ),
              border: Border.all(
                color: Color.lerp(colors.outlineVariant, selectedRim, value)!,
              ),
              boxShadow: const [],
              child: child!,
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                key: ValueKey('answer_$id'),
                statesController: states,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                title: artwork == null
                    ? Text(text)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _QuizArtwork(path: artwork, maxHeight: 148),
                          const SizedBox(height: 8),
                          Text(text),
                        ],
                      ),
                onTap: onTap,
                trailing:
                    trailing ??
                    (correct == null
                        ? Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 22,
                          )
                        : Icon(
                            correct
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            size: 22,
                            color: correct ? AppColors.softGreenDeep : null,
                          )),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _inputs(InteractiveQuiz q) {
    if (q.type == QuizQuestionType.ordering) {
      return [
        Text((q.isPreview ? 'iq_order_hold_help' : 'iq_order_help').tr),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: session.answer.ids.length,
          onReorderItem: (oldIndex, newIndex) =>
              setState(() => session.reorder(oldIndex, newIndex)),
          itemBuilder: (context, index) {
            final id = session.answer.ids[index];
            return Card(
              key: ValueKey(id),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    if (q.itemArtwork[id] case final artwork?)
                      _QuizArtwork(path: artwork, maxHeight: 132),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('${index + 1}. ${q.items[id]}'),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        IconButton(
                          key: ValueKey('up_$id'),
                          tooltip: 'iq_up'.tr,
                          onPressed: session.submitted || index == 0
                              ? null
                              : () => setState(
                                  () => session.reorder(index, index - 1),
                                ),
                          icon: const Icon(Icons.arrow_upward),
                        ),
                        IconButton(
                          key: ValueKey('down_$id'),
                          tooltip: 'iq_down'.tr,
                          onPressed:
                              session.submitted ||
                                  index == session.answer.ids.length - 1
                              ? null
                              : () => setState(
                                  () => session.reorder(index, index + 1),
                                ),
                          icon: const Icon(Icons.arrow_downward),
                        ),
                        if (q.isPreview)
                          ReorderableDelayedDragStartListener(
                            index: index,
                            enabled: !session.submitted,
                            child: _reorderHandle,
                          )
                        else
                          ReorderableDragStartListener(
                            index: index,
                            enabled: !session.submitted,
                            child: _reorderHandle,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ];
    }
    if (q.type == QuizQuestionType.matching) {
      return [
        Text('iq_match_help'.tr),
        for (final id in session.itemOrder)
          _card(
            id,
            _matchLabel(q, id),
            activeLeft == id,
            session.submitted ? null : () => setState(() => activeLeft = id),
            trailing: session.answer.pairs.containsKey(id)
                ? const Icon(Icons.link)
                : const Icon(Icons.touch_app_outlined),
          ),
        const Divider(height: 24),
        for (final id in session.rightItemOrder)
          _card(
            'right_$id',
            q.rightItems[id]!,
            session.answer.pairs.containsValue(id),
            session.submitted || activeLeft == null
                ? null
                : () => setState(() {
                    session.match(activeLeft!, id);
                    activeLeft = null;
                  }),
            trailing: const Icon(Icons.link),
          ),
      ];
    }
    return [
      for (final id in session.itemOrder)
        _card(
          id,
          q.items[id]!,
          session.answer.ids.contains(id),
          session.submitted ? null : () => setState(() => session.choose(id)),
          artwork: q.itemArtwork[id],
          correct:
              session.submitted &&
                  (session.answer.ids.contains(id) || q.correctIds.contains(id))
              ? q.correctIds.contains(id)
              : null,
          trailing: !session.submitted && q.type == QuizQuestionType.multiSelect
              ? Icon(
                  session.answer.ids.contains(id)
                      ? Icons.check_box
                      : Icons.check_box_outline_blank,
                )
              : null,
        ),
    ];
  }

  static const _reorderHandle = ExcludeSemantics(
    child: SizedBox(width: 48, height: 48, child: Icon(Icons.drag_handle)),
  );

  String _matchLabel(InteractiveQuiz question, String left) {
    final label = question.items[left]!;
    final right = question.rightItems[session.answer.pairs[left]];
    if (right == null) return label;
    final partner = question.isPreview
        ? 'iq_matched_with'.trParams({'item': right})
        : '↔ $right';
    return '$label\n$partner';
  }

  Widget _results(List<InteractiveQuiz> questions) {
    final preview = questions.first.isPreview;
    final progress = Get.find<ProgressService>();
    final record = progress.all.firstWhereOrNull(
      (r) => r.storyId == widget.storyId,
    );
    final story = storyForId(widget.storyId);
    final virtues = [
      for (final tag in virtueTags)
        if (story.virtues.contains(tag.id)) tag.labelKey.tr,
    ];
    return FloatingPageScrollView(
      underlapAtRest: preview,
      padding: EdgeInsets.fromLTRB(
        20,
        FloatingPageOverlay.bodyTopPadding,
        20,
        20,
      ),
      children: [
        Text(
          'iq_${widget.variant.name}'.tr,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 20),
        AchievementReveal(
          duration: const Duration(milliseconds: 420),
          child: Text(
            '${session.score ~/ 10} / ${questions.length}',
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
        Text('${session.score} / ${questions.length * 10}'),
        Semantics(
          label: '${starsForScore(session.score, questions.length * 10)} / 3',
          child: Row(
            children: [
              for (var i = 0; i < 3; i++)
                Icon(
                  i < starsForScore(session.score, questions.length * 10)
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: Theme.of(context).colorScheme.primary,
                  size: 36,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          preview
              ? 'iq_keep_learning'.tr
              : session.score >= 80
              ? 'iq_encouragement'.tr
              : 'iq_keep_learning'.tr,
        ),
        const SizedBox(height: 12),
        if (virtues.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              virtues.join(' • '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        if (preview)
          TextButton(
            onPressed: () => Get.to(
              () => QuizReviewScreen(
                storyId: widget.storyId,
                variant: widget.variant,
                answers: Map.unmodifiable(session.answers),
              ),
            ),
            child: Text('iq_review'.tr),
          )
        else
          Text(
            'iq_points'.trParams({
              'points': '${record?.score ?? session.score}',
            }),
          ),
        if (!preview)
          for (final variant in QuizVariant.values)
            if (record?.quizVariants[quizVariantId(widget.storyId, variant)]
                case final result?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('iq_${variant.name}'.tr),
                    Text(
                      'iq_latest_best'.trParams({
                        'latest': '${result.latestScore}',
                        'best': '${result.bestScore}',
                      }),
                    ),
                    TextButton(
                      onPressed: () => Get.to(
                        () => QuizReviewScreen(
                          storyId: widget.storyId,
                          variant: variant,
                          answers: result.answers,
                        ),
                      ),
                      child: Text('iq_review'.tr),
                    ),
                  ],
                ),
              ),
        FilledButton(
          onPressed: () {
            _resultFeedback?.dispose();
            _resultFeedback = null;
            setState(() {
              activeLeft = null;
              session.restart();
            });
          },
          child: Text('iq_retry'.tr),
        ),
        OutlinedButton(
          onPressed: () => Get.off(
            () => widget.variant == QuizVariant.comic
                ? ComicReaderScreen(storyId: widget.storyId)
                : BahubaliDetailScreen(
                    storyOverride: storyForId(widget.storyId),
                  ),
          ),
          child: Text('iq_back_${widget.variant.name}'.tr),
        ),
        TextButton(
          onPressed: () => Get.offAll(() => HomeScreen()),
          child: Text('back_to_home'.tr),
        ),
      ],
    );
  }
}

class _QuizArtwork extends StatelessWidget {
  const _QuizArtwork({required this.path, required this.maxHeight});

  final String path;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final ratio = storyArtworkAspectRatio(path) ?? 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.clamp(0.0, maxHeight * ratio);
        return Center(
          child: SizedBox(
            width: width,
            height: width / ratio,
            child: StoryImage(
              imagePath: path,
              borderRadius: BorderRadius.circular(12),
              fit: BoxFit.contain,
              cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(1, 1600),
            ),
          ),
        );
      },
    );
  }
}

String answerText(InteractiveQuiz q, QuizAnswer answer) {
  if (q.type == QuizQuestionType.matching) {
    return answer.pairs.entries
        .map(
          (p) => q.isPreview
              ? '${q.items[p.key]} · ${q.rightItems[p.value]}'
              : '${q.items[p.key]} → ${q.rightItems[p.value]}',
        )
        .join('\n');
  }
  return answer.ids
      .asMap()
      .entries
      .map(
        (e) =>
            '${q.type == QuizQuestionType.ordering ? '${e.key + 1}. ' : ''}${q.items[e.value]}',
      )
      .join('\n');
}

/// Read-only by construction: no progress service or scoring writes.
class QuizReviewScreen extends StatefulWidget {
  final String storyId;
  final QuizVariant variant;
  final Map<String, QuizAnswer> answers;
  const QuizReviewScreen({
    super.key,
    required this.storyId,
    required this.variant,
    required this.answers,
  });
  @override
  State<QuizReviewScreen> createState() => _QuizReviewScreenState();
}

class _QuizReviewScreenState extends State<QuizReviewScreen> {
  final _profiles = Get.find<ProfileService>();
  late final String _profileId;
  late final bool Function()? _target;

  @override
  void initState() {
    super.initState();
    _profileId = _profiles.activeProfileId.value;
    _target = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    Get.find<LanguageService>().currentLocale.value;
    if (_profiles.activeProfileId.value != _profileId ||
        _target?.call() == false) {
      return const QuizProfileChanged();
    }
    final storyId = widget.storyId;
    final variant = widget.variant;
    final answers = widget.answers;
    final questions = interactiveQuizForStory(storyId, variant: variant);
    return Scaffold(
      body: SafeArea(
        child: FloatingPageOverlay(
          header: FloatingPageHeader(
            title: 'iq_review'.tr,
            trailing: const LanguageToggleButton(circular: true),
          ),
          collapseOnScroll: true,
          child: FloatingPageScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              FloatingPageOverlay.bodyTopPadding,
              16,
              16,
            ),
            children: [
              Text('${storyForId(storyId).title} · ${'iq_${variant.name}'.tr}'),
              for (final q in questions)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          q.question,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'iq_yours'.tr,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(answerText(q, answers[q.id] ?? QuizAnswer())),
                        const SizedBox(height: 12),
                        Text(
                          'iq_correct'.tr,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(answerText(q, q.solution)),
                        const SizedBox(height: 12),
                        Text(
                          q.accepts(answers[q.id] ?? QuizAnswer())
                              ? q.correctFeedback
                              : q.incorrectFeedback,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  });
}
