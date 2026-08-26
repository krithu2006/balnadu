import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/sample_quiz.dart';
import '../data/sample_stories.dart';
import '../models/quiz.dart';
import '../services/language_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/language_toggle_button.dart';

/// A short, chapter-scoped quiz shown between the Chapter Complete card and
/// the next chapter. It deliberately has no stars, badges, or full results
/// screen; its score is stored separately from the final story quiz.
class ChapterQuizScreen extends StatefulWidget {
  final String storyId;
  final int chapterNumber;
  final VoidCallback onFinished;

  const ChapterQuizScreen({
    super.key,
    required this.storyId,
    required this.chapterNumber,
    required this.onFinished,
  });

  @override
  State<ChapterQuizScreen> createState() => _ChapterQuizScreenState();
}

class _ChapterQuizScreenState extends State<ChapterQuizScreen> {
  final LanguageService _language = Get.find<LanguageService>();
  final ProgressService _progress = Get.find<ProgressService>();
  int _current = 0;
  int _score = 0;
  int? _selected;
  bool _answered = false;
  bool _finished = false;

  void _select(Quiz quiz, int option) {
    if (_answered || _finished) return;
    setState(() {
      _selected = option;
      _answered = true;
      if (quiz.isCorrect(option)) _score++;
    });

    Future.delayed(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      final questions = chapterQuizForStory(
        widget.storyId,
        widget.chapterNumber,
      );
      if (_current < questions.length - 1) {
        setState(() {
          _current++;
          _selected = null;
          _answered = false;
        });
      } else {
        _progress.recordChapterQuizResult(
          storyId: widget.storyId,
          chapterNumber: widget.chapterNumber,
          score: _score,
          total: questions.length,
          totalChaptersInStory: storyForId(widget.storyId).chapters.length,
        );
        setState(() => _finished = true);
      }
    });
  }

  void _continue() {
    Get.back();
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      _language.currentLocale.value;
      final questions = chapterQuizForStory(
        widget.storyId,
        widget.chapterNumber,
      );
      final story = storyForId(widget.storyId);
      final chapter = story.chapters.firstWhere(
        (item) => item.number == widget.chapterNumber,
      );

      return Scaffold(
        appBar: glassAppBar(
          title: Text(
            chapter.title,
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
        body: SafeArea(
          child: _finished
              ? _ChapterQuizSummary(
                  score: _score,
                  total: questions.length,
                  onContinue: _continue,
                )
              : _ChapterQuestion(
                  question: questions[_current],
                  current: _current,
                  total: questions.length,
                  selected: _selected,
                  answered: _answered,
                  onSelect: (option) => _select(questions[_current], option),
                ),
        ),
      );
    });
  }
}

class _ChapterQuestion extends StatelessWidget {
  final Quiz question;
  final int current;
  final int total;
  final int? selected;
  final bool answered;
  final ValueChanged<int> onSelect;

  const _ChapterQuestion({
    required this.question,
    required this.current,
    required this.total,
    required this.selected,
    required this.answered,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'chapter_quiz_question'.trParams({
            'n': '${current + 1}',
            'total': '$total',
          }),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.maroon,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (current + (answered ? 1 : 0)) / total,
            minHeight: 8,
            backgroundColor: AppColors.saffron.withValues(alpha: .2),
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.saffronDeep),
          ),
        ),
        const SizedBox(height: 25),
        GlassSurface(
          borderRadius: BorderRadius.circular(22),
          padding: const EdgeInsets.all(20),
          border: Border.all(color: AppColors.gold.withValues(alpha: .3)),
          child: Text(
            question.question,
            textAlign: TextAlign.center,
            style: AppFonts.display(
              Get.locale,
              base: TextStyle(
                color: AppColors.ink,
                fontSize: 21,
                height: 1.25,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < question.options.length; i++) ...[
          _ChapterOption(
            label: question.options[i],
            index: i,
            selected: selected,
            answered: answered,
            correct: question.correctOptionIndex,
            onTap: () => onSelect(i),
          ),
          const SizedBox(height: 11),
        ],
      ],
    );
  }
}

class _ChapterOption extends StatelessWidget {
  final String label;
  final int index;
  final int? selected;
  final bool answered;
  final int correct;
  final VoidCallback onTap;

  const _ChapterOption({
    required this.label,
    required this.index,
    required this.selected,
    required this.answered,
    required this.correct,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCorrect = answered && index == correct;
    final isWrong = answered && selected == index && index != correct;
    final color = isCorrect
        ? AppColors.softGreen
        : isWrong
        ? AppColors.clay
        : AppColors.creamCard;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: answered ? null : onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: isCorrect || isWrong
                  ? Colors.transparent
                  : AppColors.goldDeep.withValues(alpha: .2),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.maroon.withValues(alpha: .1),
                child: Text(
                  String.fromCharCode(65 + index),
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (isCorrect)
                const Icon(Icons.check_circle_rounded, color: Colors.green),
              if (isWrong)
                const Icon(Icons.cancel_rounded, color: Colors.redAccent),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterQuizSummary extends StatelessWidget {
  final int score;
  final int total;
  final VoidCallback onContinue;

  const _ChapterQuizSummary({
    required this.score,
    required this.total,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlassSurface.overlay(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                score == total
                    ? Icons.auto_awesome_rounded
                    : Icons.check_circle_outline_rounded,
                size: 72,
                color: AppColors.saffronDeep,
              ),
              const SizedBox(height: 18),
              Text(
                'chapter_quiz_summary'.trParams({
                  'score': '$score',
                  'total': '$total',
                }),
                textAlign: TextAlign.center,
                style: AppFonts.display(
                  Get.locale,
                  base: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onContinue,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text('chapter_quiz_continue'.tr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
