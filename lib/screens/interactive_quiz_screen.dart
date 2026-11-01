import '../widgets/floating_page_header.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../data/interactive_quiz_repository.dart';
import '../data/sample_stories.dart';
import '../models/interactive_quiz.dart';
import '../models/story_progress.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../utils/verified_haptic_operation.dart';
import '../widgets/comic_panel_view.dart';
import '../widgets/language_toggle_button.dart';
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
  bool saved = false;
  VerifiedHapticOperation? _resultFeedback;
  @override
  void initState() {
    super.initState();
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
    if (session.submitted &&
        !session.finished &&
        session.index == session.questions.length - 1) {
      final route = ModalRoute.of(context);
      _resultFeedback ??= VerifiedHapticOperation.capture(
        isCurrent: () => mounted && route?.isCurrent == true,
      );
    }
    var resultAccepted = false;
    setState(() {
      session.next();
      activeLeft = null;
      if (session.finished && !saved) {
        saved = true;
        Get.find<ProgressService>().recordQuizResult(
          storyId: widget.storyId,
          storyTitle: storyForId(widget.storyId).title,
          score: session.score,
          total: session.questions.length * 10,
          quizId: quizVariantId(widget.storyId, widget.variant),
          answers: session.answers,
        );
        resultAccepted = true;
      }
    });
    if (resultAccepted) _resultFeedback?.confirmation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) scroll.jumpTo(0);
    });
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    Get.find<LanguageService>().currentLocale.value;
    final questions = interactiveQuizForStory(
      widget.storyId,
      variant: widget.variant,
    );
    final q = questions[session.index];
    return Scaffold(
      body: SafeArea(
        child: FloatingPageOverlay(
          protectScrollUnder: false,
          collapseOnScroll: true,
          header: FloatingPageHeader(
            title: storyForId(widget.storyId).title,
            trailing: const LanguageToggleButton(circular: true),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: session.finished
                    ? _results(questions)
                    : FloatingPageScrollView(
                        controller: scroll,
                        padding: EdgeInsets.fromLTRB(
                          16,
                          FloatingPageOverlay.bodyTopPadding,
                          16,
                          16,
                        ),
                        children: [
                          Text(
                            'iq_${widget.variant.name}'.tr,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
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
                            duration: const Duration(milliseconds: 180),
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
                          if (q.imagePath != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: ComicPanelView(
                                asset: q.imagePath!,
                                semanticLabel: 'iq_scene'.tr,
                                region: q.bottomPanel
                                    ? const Rect.fromLTRB(0, .495, 1, 1)
                                    : const Rect.fromLTRB(0, 0, 1, .475),
                              ),
                            ),
                          const SizedBox(height: 12),
                          ..._inputs(q),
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
                            TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 180),
                              tween: Tween(begin: 0, end: 1),
                              builder: (context, value, child) =>
                                  Opacity(opacity: value, child: child),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        q.accepts(session.answer)
                                            ? Icons.check_circle_outline
                                            : Icons.info_outline,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        q.accepts(session.answer)
                                            ? q.correctFeedback
                                            : q.incorrectFeedback,
                                      ),
                                      if (!q.accepts(session.answer)) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          'iq_correct'.tr,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(answerText(q, q.solution)),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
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
      ),
    );
  });

  Widget _card(
    String id,
    String text,
    bool selected,
    VoidCallback? onTap, {
    Widget? trailing,
    bool? correct,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: selected
                ? colors.primaryContainer.withValues(alpha: .65)
                : colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: ValueKey('answer_$id'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              title: Text(text),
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
                              : Icons.remove_circle_outline,
                          size: 22,
                        )),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _inputs(InteractiveQuiz q) {
    if (q.type == QuizQuestionType.ordering) {
      return [
        Text('iq_order_help'.tr),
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
                        ReorderableDragStartListener(
                          index: index,
                          enabled: !session.submitted,
                          child: const SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(Icons.drag_handle),
                          ),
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
        for (final item in q.items.entries)
          _card(
            item.key,
            '${item.value}${session.answer.pairs[item.key] == null ? '' : '\n↔ ${q.rightItems[session.answer.pairs[item.key]]}'}',
            activeLeft == item.key,
            session.submitted
                ? null
                : () => setState(() => activeLeft = item.key),
            trailing: session.answer.pairs.containsKey(item.key)
                ? const Icon(Icons.link)
                : const Icon(Icons.touch_app_outlined),
          ),
        const Divider(height: 24),
        for (final item in q.rightItems.entries)
          _card(
            'right_${item.key}',
            item.value,
            session.answer.pairs.containsValue(item.key),
            session.submitted || activeLeft == null
                ? null
                : () => setState(() {
                    session.match(activeLeft!, item.key);
                    activeLeft = null;
                  }),
            trailing: const Icon(Icons.link),
          ),
      ];
    }
    return [
      for (final item in q.items.entries)
        _card(
          item.key,
          item.value,
          session.answer.ids.contains(item.key),
          session.submitted
              ? null
              : () => setState(() => session.choose(item.key)),
          correct:
              session.submitted &&
                  (session.answer.ids.contains(item.key) ||
                      q.correctIds.contains(item.key))
              ? q.correctIds.contains(item.key)
              : null,
          trailing: !session.submitted && q.type == QuizQuestionType.multiSelect
              ? Icon(
                  session.answer.ids.contains(item.key)
                      ? Icons.check_box
                      : Icons.check_box_outline_blank,
                )
              : null,
        ),
    ];
  }

  Widget _results(List<InteractiveQuiz> questions) {
    final progress = Get.find<ProgressService>();
    final record = progress.all.firstWhere((r) => r.storyId == widget.storyId);
    return FloatingPageScrollView(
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
        Text(
          '${session.score ~/ 10} / ${questions.length}',
          style: Theme.of(context).textTheme.displaySmall,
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
          session.score >= 80 ? 'iq_encouragement'.tr : 'iq_keep_learning'.tr,
        ),
        const SizedBox(height: 12),
        Text('iq_points'.trParams({'points': '${record.score}'})),
        for (final variant in QuizVariant.values)
          if (record.quizVariants[quizVariantId(widget.storyId, variant)]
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
              saved = false;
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

String answerText(InteractiveQuiz q, QuizAnswer answer) {
  if (q.type == QuizQuestionType.matching) {
    return answer.pairs.entries
        .map((p) => '${q.items[p.key]} → ${q.rightItems[p.value]}')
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
class QuizReviewScreen extends StatelessWidget {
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
  Widget build(BuildContext context) => Obx(() {
    Get.find<LanguageService>().currentLocale.value;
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
