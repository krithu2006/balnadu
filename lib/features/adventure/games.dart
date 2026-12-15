import 'package:flutter/material.dart';
import '../../data/learning_games.dart';
import '../../screens/learning_game_screen.dart';
import '../../widgets/reading_access_gate.dart';
import 'access.dart';
import 'memory_garden_screen.dart';

enum AdventureGame { memory, puzzle, matching, sequencing, identification }

/// Entry contract for independent sessions. No quiz session or award callback.
abstract interface class GameEntry {
  AdventureGame get game;
  Widget? buildFor(String storyId);
}

class BoardEntry implements GameEntry {
  const BoardEntry(this.activity);
  final LearningActivity activity;
  @override
  AdventureGame get game => switch (activity) {
    LearningActivity.memory => AdventureGame.memory,
    LearningActivity.puzzle => AdventureGame.puzzle,
  };
  @override
  Widget? buildFor(String storyId) {
    if (!adventureReview ||
        quietHoursBlockReading ||
        reachedDailyReadingLimit) {
      return null;
    }
    final bank = learningGameContentForStory(storyId);
    if (bank == null ||
        (activity == LearningActivity.memory
            ? bank.memory.isEmpty
            : bank.puzzle == null)) {
      return null;
    }
    if (activity == LearningActivity.memory) {
      return MemoryGardenScreen(initialStoryId: storyId);
    }
    return LearningGameScreen(storyId: storyId, activity: activity);
  }
}
