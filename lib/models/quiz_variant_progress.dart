import 'interactive_quiz.dart';

const maxQuizHistories = 10;
const classicQuizHistoryKey = 'classic_history';

int quizResultPercentage(int score, int total) =>
    total > 0 ? (score * 100 / total).round() : 0;

bool isClassicQuizHistory(String key) =>
    key == classicQuizHistoryKey || key.startsWith('${classicQuizHistoryKey}_');

/// One variant's latest attempt and permanent best, nested in its story record.
class QuizVariantProgress {
  final int latestScore, bestScore;
  final int total;
  final bool completed;
  final Map<String, QuizAnswer> answers;
  QuizVariantProgress({
    required this.latestScore,
    required this.bestScore,
    this.total = 100,
    this.completed = true,
    required Map<String, QuizAnswer> answers,
  }) : answers = Map.unmodifiable(answers);
  Map<String, dynamic> toJson() => {
    'latestScore': latestScore,
    'bestScore': bestScore,
    if (total != 100) 'total': total,
    'completed': completed,
    'answers': answers.map((key, value) => MapEntry(key, value.toJson())),
  };
  factory QuizVariantProgress.fromJson(
    Map<String, dynamic> json, {
    bool classic = false,
  }) {
    final latest = json['latestScore'];
    final best = json['bestScore'];
    final total = json.containsKey('total') ? json['total'] : 100;
    if (latest is! int ||
        best is! int ||
        total is! int ||
        total <= 0 ||
        total > (classic ? 100000 : 100) ||
        latest < 0 ||
        best < latest ||
        best > total ||
        (!classic && (latest % 10 != 0 || best % 10 != 0 || total % 10 != 0)) ||
        json['completed'] != true) {
      throw const FormatException('Invalid quiz variant');
    }
    final raw = json['answers'];
    if (raw is! Map || raw.length > 100) {
      throw const FormatException('Invalid quiz answers');
    }
    final answers = <String, QuizAnswer>{};
    for (final entry in raw.entries) {
      if (entry.key is! String ||
          (entry.key as String).length > 100 ||
          entry.value is! Map) {
        throw const FormatException('Invalid quiz answer');
      }
      final value = Map<String, dynamic>.from(entry.value as Map);
      final ids = value['ids'];
      final pairs = value['pairs'];
      bool validId(dynamic id) => id is String && id.length <= 100;
      if (value.keys.any((key) => key != 'ids' && key != 'pairs') ||
          ids is! List ||
          ids.length > 30 ||
          !ids.every(validId) ||
          pairs is! Map ||
          pairs.length > 30 ||
          !pairs.keys.every(validId) ||
          !pairs.values.every(validId)) {
        throw const FormatException('Invalid quiz answer');
      }
      answers[entry.key as String] = QuizAnswer.fromJson(value);
    }
    if (json.keys.any(
      (key) => !const [
        'latestScore',
        'bestScore',
        'total',
        'completed',
        'answers',
      ].contains(key),
    )) {
      throw const FormatException('Invalid quiz variant');
    }
    return QuizVariantProgress(
      latestScore: latest,
      bestScore: best,
      total: total,
      answers: answers,
    );
  }
}

Map<String, QuizVariantProgress> quizVariantsFromJson(dynamic raw) {
  if (raw == null) return const {};
  if (raw is! Map || raw.length > maxQuizHistories) {
    throw const FormatException('Invalid quiz variants');
  }
  return raw.map((key, value) {
    if (key is! String || key.length > 100 || value is! Map) {
      throw const FormatException('Invalid quiz variant');
    }
    return MapEntry(
      key,
      QuizVariantProgress.fromJson(
        Map<String, dynamic>.from(value),
        classic: isClassicQuizHistory(key),
      ),
    );
  });
}

/// Story progression has always contributed a single best raw score. Carry
/// its original denominator. For tied points prefer the larger original
/// denominator so imports can arrive in any map order.
QuizVariantProgress? bestQuizContribution(
  Iterable<QuizVariantProgress> variants,
) {
  QuizVariantProgress? best;
  for (final variant in variants) {
    if (best == null ||
        variant.bestScore > best.bestScore ||
        (variant.bestScore == best.bestScore && variant.total > best.total)) {
      best = variant;
    }
  }
  return best;
}
