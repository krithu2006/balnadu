import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:jain_stories_app/data/learning_games.dart';
import 'package:jain_stories_app/data/sample_stories.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every active story has playable approved artwork', () async {
    expect(allStories(), hasLength(10));
    for (final story in allStories()) {
      final games = learningGameContentForStory(story.id);
      expect(games, isNotNull, reason: story.id);
      expect(
        games!.memory.isNotEmpty || games.puzzle != null,
        isTrue,
        reason: story.id,
      );
      for (final image in games.memory) {
        await rootBundle.load(image.path);
      }
      if (games.puzzle case final puzzle?) {
        await rootBundle.load(puzzle);
      }
    }
  });
}
