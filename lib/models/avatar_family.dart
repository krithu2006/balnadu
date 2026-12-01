/// The art family is independent of the child's one global progression stage.
enum AvatarCategory {
  animals,
  nature,
  learning,
  adventure,
  special;

  String get labelKey => 'avatar_category_$name';
}

enum AvatarUnlock {
  starter,
  streakThree,
  firstStory,
  readingQuarterHour,
  threeBadges,
  firstComic,
  strongQuiz,
  fiveWords,
  twoStories,
  points150,
  twoStoriesAndComic;

  String get requirementKey => 'avatar_unlock_$name';
}

enum AvatarFamily {
  cat(AvatarCategory.animals, AvatarUnlock.starter),
  rabbit(AvatarCategory.animals, AvatarUnlock.starter),
  deer(AvatarCategory.animals, AvatarUnlock.streakThree),
  elephant(AvatarCategory.animals, AvatarUnlock.starter),
  peacock(AvatarCategory.animals, AvatarUnlock.firstStory),
  lotus(AvatarCategory.nature, AvatarUnlock.starter),
  tree(AvatarCategory.nature, AvatarUnlock.readingQuarterHour),
  sun(AvatarCategory.nature, AvatarUnlock.threeBadges),
  moon(AvatarCategory.nature, AvatarUnlock.firstComic),
  book(AvatarCategory.learning, AvatarUnlock.starter),
  lamp(AvatarCategory.learning, AvatarUnlock.strongQuiz),
  pencil(AvatarCategory.learning, AvatarUnlock.fiveWords),
  mountain(AvatarCategory.adventure, AvatarUnlock.twoStories),
  star(AvatarCategory.adventure, AvatarUnlock.points150),
  kite(AvatarCategory.adventure, AvatarUnlock.twoStoriesAndComic);

  const AvatarFamily(this.category, this.unlock);

  final AvatarCategory category;
  final AvatarUnlock unlock;

  String get id => name;
  String get labelKey => 'avatar_$name';
  String get personalityKey => 'avatar_${name}_personality';
  String get requirementKey => unlock.requirementKey;

  static AvatarFamily fromId(String? id) =>
      values.firstWhere((family) => family.name == id, orElse: () => cat);
}

enum AvatarMode { family, custom }

enum AvatarStage {
  curious,
  growing,
  wise;

  String get labelKey => 'avatar_stage_$name';
  String get formLabelKey => 'avatar_form_$name';
}

/// Snapshot of progress that Balnadu already persists. Unlocks are derived;
/// there is no second inventory or artificial avatar XP to keep in sync.
class AvatarProgressSnapshot {
  final int points;
  final int storiesCompleted;
  final int longestStreak;
  final int earnedBadges;
  final int comicsCompleted;
  final int wordsLearned;
  final int readingSeconds;
  final bool strongQuiz;

  const AvatarProgressSnapshot({
    required this.points,
    required this.storiesCompleted,
    required this.longestStreak,
    required this.earnedBadges,
    required this.comicsCompleted,
    required this.wordsLearned,
    required this.readingSeconds,
    required this.strongQuiz,
  });

  bool unlocks(AvatarFamily family) => switch (family.unlock) {
    AvatarUnlock.starter => true,
    AvatarUnlock.streakThree => longestStreak >= 3,
    AvatarUnlock.firstStory => storiesCompleted >= 1,
    AvatarUnlock.readingQuarterHour => readingSeconds >= 15 * 60,
    AvatarUnlock.threeBadges => earnedBadges >= 3,
    AvatarUnlock.firstComic => comicsCompleted >= 1,
    AvatarUnlock.strongQuiz => strongQuiz,
    AvatarUnlock.fiveWords => wordsLearned >= 5,
    AvatarUnlock.twoStories => storiesCompleted >= 2,
    AvatarUnlock.points150 => points >= 150,
    AvatarUnlock.twoStoriesAndComic =>
      storiesCompleted >= 2 && comicsCompleted >= 1,
  };
}

abstract final class AvatarResolver {
  /// One illustrated Profile hero background per family. A gallery photo
  /// has no implied family, so it gets a dedicated neutral background.
  static String bannerAsset(AvatarFamily family, AvatarMode mode) =>
      'assets/images/avatar_banners_webp/${mode == AvatarMode.custom ? 'custom' : family.name}_banner.webp';

  // Each of Balnadu's three distinct end-of-story quizzes awards 0–100
  // points. The app already displays 100-point level bands, so these two
  // boundaries represent a solid first quiz and sustained learning.
  static const growingPoints = 100;
  static const wisePoints = 200;

  static AvatarStage stageForPoints(int points) {
    if (points >= wisePoints) return AvatarStage.wise;
    if (points >= growingPoints) return AvatarStage.growing;
    return AvatarStage.curious;
  }

  static int? nextThreshold(int points) {
    if (points < growingPoints) return growingPoints;
    if (points < wisePoints) return wisePoints;
    return null;
  }

  static String asset(AvatarFamily family, AvatarStage stage) =>
      'assets/images/avatars/${family.name}_level_${stage.index + 1}.png';
}
