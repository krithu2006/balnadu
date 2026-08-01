/// A saved quiz result for one story, used to render the Profile tab.
class StoryProgress {
  final String storyId;
  final String storyTitle;
  final int score;
  final int total;
  final int stars;
  final DateTime completedAt;

  const StoryProgress({
    required this.storyId,
    required this.storyTitle,
    required this.score,
    required this.total,
    required this.stars,
    required this.completedAt,
  });

  factory StoryProgress.fromJson(Map<String, dynamic> json) => StoryProgress(
        storyId: json['storyId'] as String,
        storyTitle: json['storyTitle'] as String,
        score: json['score'] as int,
        total: json['total'] as int,
        stars: json['stars'] as int,
        completedAt: DateTime.parse(json['completedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'storyId': storyId,
        'storyTitle': storyTitle,
        'score': score,
        'total': total,
        'stars': stars,
        'completedAt': completedAt.toIso8601String(),
      };
}

/// Star thresholds are absolute, matching this app's fixed 5-question /
/// 50-point quiz: 3 stars for 40+, 2 for 25-39, 1 below that.
int starsForScore(int score, int total) {
  if (score >= 40) return 3;
  if (score >= 25) return 2;
  return 1;
}
