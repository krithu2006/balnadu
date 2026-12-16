import 'dart:math';

import 'package:flutter/foundation.dart';
import 'quiz.dart';

enum QuizVariant { story, comic }

enum QuizQuestionType {
  singleChoice,
  trueFalse,
  multiSelect,
  ordering,
  matching,
  whoWhat,
  value,
  comicScene,
}

/// Structured extension of the legacy Quiz contract; old MCQ data is unchanged.
class InteractiveQuiz extends Quiz {
  final QuizQuestionType type;
  final Map<String, String> items;
  final Map<String, String> rightItems;
  final List<String> correctIds;
  final Map<String, String> correctPairs;
  final String hint, correctFeedback, incorrectFeedback, instruction;
  final String? imagePath;
  final String? sceneLabel;
  final bool bottomPanel;
  final bool fullScene, shuffleItems, isPreview;
  final Map<String, String> itemArtwork;

  InteractiveQuiz({
    required super.id,
    required super.storyId,
    required super.question,
    required this.type,
    required this.items,
    this.rightItems = const {},
    this.correctIds = const [],
    this.correctPairs = const {},
    required this.hint,
    required this.correctFeedback,
    required this.incorrectFeedback,
    this.instruction = '',
    this.imagePath,
    this.sceneLabel,
    this.bottomPanel = false,
    this.fullScene = false,
    this.shuffleItems = false,
    this.isPreview = false,
    this.itemArtwork = const {},
  }) : super(
         options: items.values.toList(),
         correctOptionIndex: items.keys.toList().indexOf(
           correctIds.firstOrNull ?? '',
         ),
       );

  QuizAnswer get solution => QuizAnswer(ids: correctIds, pairs: correctPairs);
  bool accepts(QuizAnswer answer) => type == QuizQuestionType.matching
      ? mapEquals(answer.pairs, correctPairs)
      : type == QuizQuestionType.ordering
      ? listEquals(answer.ids, correctIds)
      : setEquals(answer.ids.toSet(), correctIds.toSet());
}

/// Stable item identifiers keep review answers independent of the display locale.
class QuizAnswer {
  final List<String> ids;
  final Map<String, String> pairs;
  QuizAnswer({
    List<String> ids = const [],
    Map<String, String> pairs = const {},
  }) : ids = List.unmodifiable(ids),
       pairs = Map.unmodifiable(pairs);
  Map<String, dynamic> toJson() => {'ids': ids, 'pairs': pairs};
  factory QuizAnswer.fromJson(Map<String, dynamic> json) => QuizAnswer(
    ids: List<String>.from(json['ids'] as List),
    pairs: Map<String, String>.from(json['pairs'] as Map),
  );
}

/// Reusable attempt state. Submission and advancement are separate, idempotent
/// actions. This class never writes progress; the screen saves one finished run.
class InteractiveQuizSession extends ChangeNotifier {
  final List<InteractiveQuiz> questions;
  final Random _random;
  final bool shuffleQuestions;
  InteractiveQuizSession(
    List<InteractiveQuiz> bank, {
    Random? random,
    this.shuffleQuestions = false,
  }) : questions = List.of(bank),
       _random = random ?? Random() {
    _shuffle();
    if (questions.isNotEmpty) _prepare();
  }
  void _shuffle() {
    if (!shuffleQuestions || questions.length < 2) return;
    final previous = List.of(questions);
    questions.shuffle(_random);
    if (listEquals(previous, questions)) questions.add(questions.removeAt(0));
  }

  List<InteractiveQuiz> localized(List<InteractiveQuiz> bank) {
    final byId = {for (final q in bank) q.id: q};
    return [for (final q in questions) byId[q.id]!];
  }

  int index = 0;
  bool submitted = false, hintVisible = false, finished = false;
  QuizAnswer answer = QuizAnswer();
  List<String> itemOrder = const [];
  List<String> rightItemOrder = const [];
  final Map<String, QuizAnswer> answers = {};
  InteractiveQuiz get question => questions[index];
  int get score =>
      questions
          .where((q) => answers.containsKey(q.id) && q.accepts(answers[q.id]!))
          .length *
      10;
  bool get canSubmit =>
      questions.isNotEmpty &&
      (question.type == QuizQuestionType.matching
          ? answer.pairs.length == question.items.length
          : answer.ids.isNotEmpty);
  void _prepare() {
    final items = question.items.keys.toList();
    final right = question.rightItems.keys.toList();
    if (question.shuffleItems) {
      items.shuffle(_random);
      right.shuffle(_random);
      if (question.type == QuizQuestionType.ordering &&
          items.length > 1 &&
          listEquals(items, question.correctIds)) {
        items.add(items.removeAt(0));
      }
      if (question.type == QuizQuestionType.matching &&
          right.length > 1 &&
          listEquals(
            right,
            items.map((id) => question.correctPairs[id]).toList(),
          )) {
        right.add(right.removeAt(0));
      }
    }
    itemOrder = List.unmodifiable(items);
    rightItemOrder = List.unmodifiable(right);
    answer = QuizAnswer(
      ids: question.type == QuizQuestionType.ordering ? itemOrder : [],
    );
    submitted = false;
    hintVisible = false;
  }

  void choose(String id) {
    if (submitted ||
        finished ||
        questions.isEmpty ||
        question.type == QuizQuestionType.ordering ||
        question.type == QuizQuestionType.matching ||
        !question.items.containsKey(id)) {
      return;
    }
    final ids = question.type == QuizQuestionType.multiSelect
        ? [...answer.ids]
        : <String>[];
    if (ids.contains(id)) {
      ids.remove(id);
    } else {
      ids.add(id);
    }
    answer = QuizAnswer(ids: ids);
    notifyListeners();
  }

  void reorder(int from, int to) {
    if (submitted ||
        finished ||
        questions.isEmpty ||
        question.type != QuizQuestionType.ordering) {
      return;
    }
    if (from < 0 ||
        to < 0 ||
        from >= answer.ids.length ||
        to >= answer.ids.length) {
      return;
    }
    final ids = [...answer.ids];
    ids.insert(to, ids.removeAt(from));
    answer = QuizAnswer(ids: ids);
    notifyListeners();
  }

  void match(String left, String right) {
    if (submitted ||
        finished ||
        questions.isEmpty ||
        question.type != QuizQuestionType.matching ||
        !question.items.containsKey(left) ||
        !question.rightItems.containsKey(right)) {
      return;
    }
    final pairs = {...answer.pairs}
      ..removeWhere((key, value) => value == right || key == left);
    pairs[left] = right;
    answer = QuizAnswer(pairs: pairs);
    notifyListeners();
  }

  void revealHint() {
    hintVisible = true;
    notifyListeners();
  }

  void submit() {
    if (submitted || finished || !canSubmit) return;
    answers[question.id] = answer;
    submitted = true;
    notifyListeners();
  }

  void next() {
    if (!submitted || finished) return;
    if (index == questions.length - 1) {
      finished = true;
    } else {
      index++;
      _prepare();
    }
    notifyListeners();
  }

  void restart() {
    index = 0;
    finished = false;
    answers.clear();
    _shuffle();
    if (questions.isNotEmpty) _prepare();
    notifyListeners();
  }
}
