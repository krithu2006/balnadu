import 'quiz_variant_progress.dart';

/// A saved quiz result for one story, used to render the Profile tab.
class StoryProgress {
  final Map<String, QuizVariantProgress> quizVariants;
  final String storyId;
  final String storyTitle;
  final int score;
  final int total;
  final int stars;
  final DateTime completedAt;

  bool meetsQuizPercent(int threshold) =>
      (total > 0 && score * 100 >= total * threshold) ||
      quizVariants.values.any(
        (variant) => variant.bestScore * 100 >= variant.total * threshold,
      );

  const StoryProgress({
    this.quizVariants = const {},
    required this.storyId,
    required this.storyTitle,
    required this.score,
    required this.total,
    required this.stars,
    required this.completedAt,
  });

  factory StoryProgress.fromJson(Map<String, dynamic> json) => StoryProgress(
    quizVariants: quizVariantsFromJson(json['quizVariants']),
    storyId: json['storyId'] as String,
    storyTitle: json['storyTitle'] as String,
    score: json['score'] as int,
    total: json['total'] as int,
    stars: json['stars'] as int,
    completedAt: DateTime.parse(json['completedAt'] as String),
  );

  Map<String, dynamic> toJson() => {
    if (quizVariants.isNotEmpty)
      'quizVariants': quizVariants.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
    'storyId': storyId,
    'storyTitle': storyTitle,
    'score': score,
    'total': total,
    'stars': stars,
    'completedAt': completedAt.toIso8601String(),
  };
}

/// Star thresholds are proportional, so they hold whatever a quiz is worth:
/// 3 stars from 80%, 2 from 50%, 1 below that. (On the 10-question /
/// 100-point Bahubali quiz that's 80+ and 50+; the same ratios the old
/// 50-point quiz used.)
int starsForScore(int score, int total) {
  if (total <= 0) return 1;
  final percent = score * 100 / total;
  if (percent >= 80) return 3;
  if (percent >= 50) return 2;
  return 1;
}
