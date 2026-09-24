/// Only the family is saved; its artwork evolves from real reading progress.
enum AvatarFamily {
  cat,
  rabbit,
  deer,
  elephant,
  peacock;

  String get id => name;
  String get labelKey => 'avatar_$name';
  String get personalityKey => 'avatar_${name}_personality';

  static AvatarFamily fromId(String? id) =>
      values.firstWhere((family) => family.name == id, orElse: () => cat);
}

enum AvatarMode { family, custom }

enum AvatarStage {
  beginner,
  growing,
  achiever;

  String get labelKey => 'avatar_stage_$name';
}

abstract final class AvatarResolver {
  // Match the existing Beginner Seeker / Story Explorer / Wisdom Keeper
  // milestones. Completion means a saved end-of-story quiz, independent of
  // score. Replaying a story does not inflate the distinct story count.
  static const growingStories = 1;
  static const achieverStories = 3;

  static AvatarStage stageForStories(int completed) {
    if (completed >= achieverStories) return AvatarStage.achiever;
    if (completed >= growingStories) return AvatarStage.growing;
    return AvatarStage.beginner;
  }

  static String asset(AvatarFamily family, AvatarStage stage) =>
      'assets/images/avatars/${family.name}_level_${stage.index + 1}.png';
}
