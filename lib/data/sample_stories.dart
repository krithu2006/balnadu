import 'package:get/get.dart';

import '../models/story.dart';
import '../models/story_page.dart';

/// Folder illustrations live in — drop scene_1.jpg .. scene_5.jpg here.
/// See assets/images/stories/bahubali/README.md for exact specs.
const String _bahubaliArt = 'assets/images/stories/bahubali';

/// Builds a fresh [Story] with strings resolved for the *current* locale.
/// Call this again after a language change (e.g. inside an [Obx]) so the
/// text stays in sync — the returned object is a plain snapshot, not
/// reactive on its own.
///
/// `sceneDescription` holds the illustrator's art-direction brief; it also
/// doubles as alt-text until real illustrations replace the placeholders.
Story bahubaliStory() {
  return Story(
    id: 'bahubali_shravanabelagola',
    title: 'bahubali_title'.tr,
    description: 'bahubali_desc'.tr,
    coverImagePath: '$_bahubaliArt/scene_1.jpg',
    characters: const ['Bahubali', 'Bharata'],
    virtues: const ['Ahimsa', 'Humility', 'Aparigraha', 'Peace'],
    festivals: const ['Mahamastakabhisheka'],
    location: 'Shravanabelagola, Karnataka',
    pages: [
      StoryPage(
        imagePath: '$_bahubaliArt/scene_1.jpg',
        title: 'scene1_title'.tr,
        text: 'bahubali_scene1'.tr,
        mood: SceneMood.majestic,
        sceneDescription:
            'Setting: A grand palace hall. King Rishabhanatha sits between his '
            'two sons — Bharata in rich red and gold, looking eager; Bahubali in '
            'simple blue and silver, looking calm and content. '
            'Mood: Majestic, foundational.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_2.jpg',
        title: 'scene2_title'.tr,
        text: 'bahubali_scene2'.tr,
        mood: SceneMood.tense,
        sceneDescription:
            'Setting: The edge of a dusty battlefield. Bharata\'s army faces '
            "Bahubali's army. Wise, bearded elders stand between them with "
            'raised hands, urging peace instead of war. Mood: Tense, but hopeful.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_3.jpg',
        title: 'scene3_title'.tr,
        text: 'bahubali_scene3'.tr,
        mood: SceneMood.tense,
        sceneDescription:
            'Setting: An open wrestling arena. Bahubali holds Bharata high '
            'above his head mid-match, muscles straining, onlookers watching in '
            'suspense. Mood: Dramatic, powerful.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_4.jpg',
        title: 'scene4_title'.tr,
        text: 'bahubali_scene4'.tr,
        mood: SceneMood.epiphany,
        sceneDescription:
            'Setting: The same arena, a quieter moment. Bahubali gently lowers '
            'Bharata to the ground, his face soft with realization instead of '
            'triumph. His crown and sword lie set aside as he turns toward a '
            'distant forest. Mood: Gentle, reflective.',
      ),
      StoryPage(
        imagePath: '$_bahubaliArt/scene_5.jpg',
        title: 'scene5_title'.tr,
        text: 'bahubali_scene5'.tr,
        mood: SceneMood.stillness,
        sceneDescription:
            'Setting: A peaceful forest clearing in warm golden light. Bahubali '
            'stands perfectly still in meditation, vines gently wrapped around '
            'his legs. In the distance, the towering stone statue of Bahubali '
            'rises against the sky at Shravanabelagola. '
            'Mood: Serene, timeless.',
      ),
    ],
  );
}

/// All stories in the library, for Search. Just the one story for now — this
/// exists so Search doesn't need to change shape when more are added.
List<Story> allStories() => [bahubaliStory()];
