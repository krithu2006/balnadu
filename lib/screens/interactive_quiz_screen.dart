import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/interactive_quiz_repository.dart';
import '../data/sample_stories.dart';
import '../data/search_taxonomy.dart';
import '../models/interactive_quiz.dart';
import '../models/quiz_variant_progress.dart';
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
import '../widgets/quiz_profile_changed.dart';
import '../widgets/reading_access_gate.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/quiz_journey.dart';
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
  final scroll = ScrollController(keepScrollOffset: false);
  final feedbackAnchor = GlobalKey();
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
      if (!session.question.isPreview && !phase09cQuizReview) {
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
    final stage = session.finished
        ? QuizStage.result
        : session.submitted
        ? QuizStage.feedback
        : switch (q.type) {
            QuizQuestionType.matching => QuizStage.matching,
            QuizQuestionType.ordering => QuizStage.ordering,
            QuizQuestionType.comicScene => QuizStage.picture,
            _ =>
              q.itemArtwork.isNotEmpty ? QuizStage.picture : QuizStage.choice,
          };
    return Scaffold(
      body: QuizJourneyBackdrop(
        stage: stage,
        child: QuizJourneyFrame(
          title: 'iq_header'.tr,
          action: session.finished ? _readerReturn() : _questionAction(q),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: session.finished
                  ? _results(questions)
                  : _quizBody(q, questions, reduced),
            ),
          ),
        ),
      ),
    );
  });

  Widget _readerReturn() => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(16, 5, 16, 10),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 610),
        child: SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Get.off(
              () => widget.variant == QuizVariant.comic
                  ? ComicReaderScreen(storyId: widget.storyId)
                  : BahubaliDetailScreen(
                      storyOverride: storyForId(widget.storyId),
                    ),
            ),
            child: Text(
              'iq_back_${widget.variant.name}'.tr,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _questionAction(InteractiveQuiz question) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 5, 16, 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 610),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: ValueKey(session.submitted ? 'quiz_next' : 'quiz_submit'),
              onPressed: session.submitted
                  ? next
                  : session.canSubmit
                  ? _submit
                  : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 49),
                textStyle: theme.textTheme.labelLarge,
              ),
              child: Text(
                (session.submitted
                        ? 'iq_continue'
                        : switch (question.type) {
                            QuizQuestionType.ordering => 'iq_order',
                            QuizQuestionType.matching => 'iq_matches',
                            QuizQuestionType.multiSelect => 'iq_confirm',
                            _ => 'iq_submit',
                          })
                    .tr,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_ownsRun ||
        ModalRoute.of(context)?.isCurrent != true ||
        quietHoursBlockReading ||
        session.submitted ||
        !session.canSubmit) {
      return;
    }
    setState(session.submit);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !session.submitted ||
          session.finished ||
          !scroll.hasClients) {
        return;
      }
      final reduced =
          MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.accessibleNavigationOf(context);
      final anchor = feedbackAnchor.currentContext;
      if (anchor != null) {
        Scrollable.ensureVisible(
          anchor,
          alignment: .75,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        scroll.jumpTo(scroll.position.maxScrollExtent);
      }
    });
  }

  Widget _quizBody(
    InteractiveQuiz q,
    List<InteractiveQuiz> questions,
    bool reduced,
  ) => SingleChildScrollView(
    controller: scroll,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          storyForId(widget.storyId).title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          'iq_${widget.variant.name}'.tr,
          style: Theme.of(context).textTheme.labelMedium,
        ),
        if (q.isPreview || phase09cQuizReview)
          Text('iq_practice'.tr, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 10),
        QuizJourneyProgress(
          current: session.index + 1,
          total: questions.length,
          completed: session.answers.length,
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.topStart,
            children: [...previous, ?current],
          ),
          child: Align(
            key: ValueKey(q.id),
            alignment: AlignmentDirectional.centerStart,
            child: _questionPanel(q),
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
                    child: QuizArtwork(path: image, maxHeight: 340),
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
        if (session.submitted)
          AchievementReveal(
            key: feedbackAnchor,
            duration: const Duration(milliseconds: 240),
            child: _answerFeedback(q),
          ),
      ],
    ),
  );

  Widget _questionPanel(InteractiveQuiz question) {
    final colors = Theme.of(context).colorScheme;
    return GlassSurface(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 15),
      fill: Color.alphaBlend(
        colors.tertiary.withValues(alpha: .09),
        colors.surface,
      ).withValues(alpha: .69),
      border: Border.all(color: colors.tertiary.withValues(alpha: .32)),
      boxShadow: const [],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _activity(question).tr,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: AppColors.saffronText),
          ),
          const SizedBox(height: 5),
          quizTitle(context, question.question),
        ],
      ),
    );
  }

  Widget _answerFeedback(InteractiveQuiz question) {
    final correct = question.accepts(session.answer);
    final colors = Theme.of(context).colorScheme;
    final tint = correct ? colors.tertiary : colors.primary;
    return Semantics(
      liveRegion: true,
      child: GlassSurface(
        borderRadius: BorderRadius.circular(18),
        fill: Color.alphaBlend(
          tint.withValues(alpha: .09),
          colors.surface,
        ).withValues(alpha: .91),
        border: Border.all(color: tint.withValues(alpha: .42)),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (correct)
                  const QuizLotusMedallion(size: 38)
                else
                  Icon(Icons.auto_stories_outlined, color: tint),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    (correct ? 'quiz_correct' : 'iq_learn_feedback').tr,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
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
    double artHeight = 116,
    String? pictureCaption,
    bool? correct,
    bool featured = false,
    bool centered = false,
    String? marker,
    IconData? choiceIcon,
  }) {
    final colors = Theme.of(context).colorScheme;
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final radius = BorderRadius.circular(featured ? 23 : 18);
    final answerStyle = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700);
    final selectedFill = correct == true
        ? Color.alphaBlend(
            colors.tertiary.withValues(alpha: .16),
            colors.surface,
          )
        : colors.primaryContainer.withValues(alpha: .86);
    final selectedRim = correct == true ? colors.tertiary : colors.primary;
    final indicator =
        trailing ??
        Icon(
          switch (correct) {
            true => Icons.check_circle_rounded,
            false => Icons.info_outline,
            null =>
              selected ? Icons.check_circle_outline : Icons.circle_outlined,
          },
          color: selected || correct != null ? selectedRim : colors.outline,
          size: 22,
        );
    return Semantics(
      selected: selected,
      button: true,
      label: pictureCaption == null ? null : text,
      value: correct == null
          ? null
          : (correct ? 'quiz_correct' : 'quiz_wrong').tr,
      child: Padding(
        key: ValueKey('answer_$id'),
        padding: const EdgeInsets.only(bottom: 8),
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
                Color.alphaBlend(
                  colors.primary.withValues(alpha: featured ? .065 : 0),
                  colors.surface,
                ).withValues(alpha: featured ? .59 : .68),
                selectedFill,
                value,
              ),
              border: Border.all(
                color: Color.lerp(
                  colors.outlineVariant.withValues(alpha: .75),
                  selectedRim,
                  value,
                )!,
                width: 1 + value * .6,
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: .055 + value * .035),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
              child: child!,
            ),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                statesController: states,
                onTap: onTap,
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: centered
                        ? 104
                        : featured
                        ? 66
                        : 52,
                  ),
                  alignment: Alignment.center,
                  padding: EdgeInsets.all(featured ? 13 : 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (artwork != null) ...[
                        SizedBox(
                          height: artHeight,
                          child: QuizArtwork(
                            path: artwork,
                            maxHeight: artHeight,
                          ),
                        ),
                        const SizedBox(height: 7),
                      ],
                      if (centered) ...[
                        if (choiceIcon != null)
                          _optionToken(icon: choiceIcon, size: 36),
                        const SizedBox(height: 6),
                        Text(
                          text,
                          style: answerStyle,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 5),
                        SizedBox(
                          height: 22,
                          child: selected || correct != null
                              ? ExcludeSemantics(child: indicator)
                              : null,
                        ),
                      ] else
                        Row(
                          children: [
                            if (marker != null) ...[
                              _optionToken(letter: marker, size: 33),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Text(
                                pictureCaption ?? text,
                                style: featured ? answerStyle : null,
                              ),
                            ),
                            const SizedBox(width: 7),
                            if (!featured ||
                                trailing != null ||
                                selected ||
                                correct != null)
                              ExcludeSemantics(child: indicator)
                            else
                              const SizedBox(width: 22),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionToken({String? letter, IconData? icon, required double size}) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.tertiary.withValues(alpha: .14),
          border: Border.all(color: colors.tertiary.withValues(alpha: .32)),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: size, minHeight: size),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: icon != null
                  ? Icon(icon, size: 22, color: colors.onSurface)
                  : Text(
                      letter!,
                      style: Theme.of(context).textTheme.labelLarge,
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
          proxyDecorator: (child, _, _) => Material(
            type: MaterialType.transparency,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(17),
                boxShadow: AppColors.glassShadow,
              ),
              child: child,
            ),
          ),
          itemCount: session.answer.ids.length,
          onReorderItem: (oldIndex, newIndex) =>
              setState(() => session.reorder(oldIndex, newIndex)),
          itemBuilder: (context, index) {
            final id = session.answer.ids[index];
            final colors = Theme.of(context).colorScheme;
            final artwork = q.itemArtwork[id];
            return Padding(
              key: ValueKey(id),
              padding: const EdgeInsets.only(bottom: 7),
              child: GlassSurface(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                fill: colors.surface.withValues(alpha: .74),
                borderRadius: BorderRadius.circular(17),
                boxShadow: const [],
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (artwork != null)
                          SizedBox(
                            width: MediaQuery.sizeOf(context).width < 350
                                ? 88
                                : 112,
                            child: QuizArtwork(path: artwork, maxHeight: 79),
                          ),
                        if (artwork != null) const SizedBox(width: 10),
                        Expanded(child: Text('${index + 1}. ${q.items[id]}')),
                      ],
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
      final left = [
        for (final id in session.itemOrder)
          _card(
            id,
            _matchLabel(q, id),
            activeLeft == id || session.answer.pairs.containsKey(id),
            session.submitted ? null : () => setState(() => activeLeft = id),
            artwork: q.itemArtwork[id],
            artHeight: 74,
            trailing: Icon(
              activeLeft == id
                  ? Icons.radio_button_checked
                  : session.answer.pairs.containsKey(id)
                  ? Icons.link
                  : Icons.touch_app_outlined,
              size: 19,
            ),
          ),
      ];
      final right = [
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
            trailing: Icon(
              session.answer.pairs.containsValue(id)
                  ? Icons.link
                  : Icons.circle_outlined,
              size: 19,
            ),
          ),
      ];
      return [
        Text('iq_match_help'.tr),
        const SizedBox(height: 9),
        LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            if (constraints.maxWidth < 320 || scale > 1.3) {
              return Column(
                children: [...left, const Divider(height: 20), ...right],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Column(children: left)),
                const SizedBox(width: 10),
                Expanded(child: Column(children: right)),
              ],
            );
          },
        ),
      ];
    }
    final statement = q.type == QuizQuestionType.trueFalse;
    final textOnly = q.itemArtwork.isEmpty;
    final options = [
      for (final (index, id) in session.itemOrder.indexed)
        _card(
          id,
          q.items[id]!,
          session.answer.ids.contains(id),
          session.submitted ? null : () => setState(() => session.choose(id)),
          artwork: q.itemArtwork[id],
          featured: textOnly,
          centered: statement,
          marker: textOnly && !statement && session.itemOrder.length <= 4
              ? 'ABCD'[index]
              : null,
          choiceIcon: statement
              ? (id == 'true' ? Icons.check_rounded : Icons.close_rounded)
              : null,
          pictureCaption: q.itemArtwork[id] == null
              ? null
              : 'iq_picture_number'.trParams({
                  'number': '${session.itemOrder.indexOf(id) + 1}',
                }),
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
    if (q.itemArtwork.isEmpty && q.type != QuizQuestionType.trueFalse) {
      return options;
    }
    return [
      LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          if (constraints.maxWidth < 285 || scale > 1.3) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: options,
            );
          }
          if (statement) {
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: options.first),
                  const SizedBox(width: 10),
                  Expanded(child: options.last),
                ],
              ),
            );
          }
          final cardWidth = (constraints.maxWidth - 10) / 2;
          return Wrap(
            spacing: 10,
            children: [
              for (final option in options)
                SizedBox(width: cardWidth, child: option),
            ],
          );
        },
      ),
    ];
  }

  String _activity(InteractiveQuiz question) => switch (question.type) {
    QuizQuestionType.matching => 'iq_activity_match',
    QuizQuestionType.ordering => 'iq_activity_order',
    QuizQuestionType.trueFalse => 'iq_activity_true',
    QuizQuestionType.multiSelect => 'iq_activity_multi',
    QuizQuestionType.comicScene => 'iq_activity_scene',
    QuizQuestionType.value => 'iq_activity_value',
    _ =>
      question.itemArtwork.isEmpty
          ? 'iq_activity_choice'
          : 'iq_activity_picture',
  };

  static const _reorderHandle = ExcludeSemantics(
    child: SizedBox(width: 48, height: 48, child: Icon(Icons.drag_handle)),
  );

  String _matchLabel(InteractiveQuiz question, String left) {
    final label = question.items[left]!;
    final right = question.rightItems[session.answer.pairs[left]];
    if (right == null) return label;
    final partner = 'iq_matched_with'.trParams({'item': right});
    return '$label\n$partner';
  }

  Widget _results(List<InteractiveQuiz> questions) {
    final preview = questions.first.isPreview || phase09cQuizReview;
    final progress = Get.find<ProgressService>();
    final record = progress.all.firstWhereOrNull(
      (r) => r.storyId == widget.storyId,
    );
    final story = storyForId(widget.storyId);
    final virtues = [
      for (final tag in virtueTags)
        if (story.virtues.contains(tag.id)) tag.labelKey.tr,
    ];
    final total = questions.length * 10;
    final percentage = quizResultPercentage(session.score, total);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassSurface.chrome(
            borderRadius: BorderRadius.circular(26),
            fill: Theme.of(context).colorScheme.surface.withValues(alpha: .66),
            padding: const EdgeInsets.all(13),
            child: Column(
              children: [
                Stack(
                  alignment: AlignmentDirectional.bottomCenter,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 23),
                      child: QuizArtwork(
                        path: story.coverImagePath,
                        maxHeight: 132,
                      ),
                    ),
                    const QuizLotusMedallion(size: 62),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'iq_journey_complete'.tr,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                Text(story.title, textAlign: TextAlign.center),
                const SizedBox(height: 10),
                Text(
                  '$percentage%',
                  key: const ValueKey('quiz_educational_percentage'),
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                Semantics(
                  label: 'iq_correct_count'.trParams({
                    'correct': '${session.score ~/ 10}',
                    'total': '${questions.length}',
                  }),
                  excludeSemantics: true,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    children: [
                      Text('iq_answered_correctly'.tr),
                      Text('${session.score ~/ 10} / ${questions.length}'),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                MergeSemantics(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    children: [
                      Text('iq_raw_points'.tr),
                      Text('${session.score} / $total'),
                    ],
                  ),
                ),
                if (preview) Text('iq_practice'.tr),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            label: '${starsForScore(session.score, questions.length * 10)} / 3',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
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
          if (virtues.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final virtue in virtues)
                  GlassSurface(
                    borderRadius: BorderRadius.circular(30),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    boxShadow: const [],
                    child: Text(
                      virtue,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 10),
          if (preview)
            FilledButton.icon(
              onPressed: () => Get.to(
                () => QuizReviewScreen(
                  storyId: widget.storyId,
                  variant: widget.variant,
                  answers: Map.unmodifiable(session.answers),
                ),
              ),
              icon: const Icon(Icons.auto_stories_outlined),
              label: Text('iq_review'.tr),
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
                        (result.total == 100
                                ? 'iq_latest_best'
                                : 'iq_latest_best_total')
                            .trParams({
                              'latest': '${result.latestScore}',
                              'best': '${result.bestScore}',
                              'total': '${result.total}',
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
          OutlinedButton(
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
          TextButton(
            onPressed: () => Get.offAll(() => HomeScreen()),
            child: Text('back_to_home'.tr),
          ),
        ],
      ),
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
      body: QuizJourneyBackdrop(
        stage: QuizStage.review,
        child: QuizJourneyFrame(
          title: 'iq_review'.tr,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    '${storyForId(storyId).title} · ${'iq_${variant.name}'.tr}',
                  ),
                  for (final q in questions)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: GlassSurface(
                        padding: const EdgeInsets.all(15),
                        fill: Theme.of(
                          context,
                        ).colorScheme.surface.withValues(alpha: .69),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(answerText(q, answers[q.id] ?? QuizAnswer())),
                            const SizedBox(height: 12),
                            Text(
                              'iq_correct'.tr,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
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
        ),
      ),
    );
  });
}
