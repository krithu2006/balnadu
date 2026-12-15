import 'package:get/get.dart';

import 'interactive_quiz_repository.dart';
import '../features/adventure/access.dart';
import 'review_quiz_question.dart';

enum LearningActivity { memory, puzzle }

typedef MemoryArtwork = ({String path, QuizCopy description});

class LearningGameContent {
  const LearningGameContent({this.memory = const [], this.puzzle});
  final List<MemoryArtwork> memory;
  final String? puzzle;
}

const _games = {
  'bahubali': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/bahubali/story/page_04.jpg',
        description: ('The royal family', 'ರಾಜಮನೆತನ', 'राजपरिवार'),
      ),
      (
        path: 'assets/stories/bahubali/story/page_14.jpg',
        description: ('A promise of peace', 'ಶಾಂತಿಯ ವಾಗ್ದಾನ', 'शांति का वचन'),
      ),
      (
        path: 'assets/stories/bahubali/story/page_15.jpg',
        description: (
          'Choosing a quiet path',
          'ಶಾಂತ ದಾರಿ ಆಯ್ಕೆ',
          'शांत मार्ग चुनना',
        ),
      ),
    ],
  ),
  'shravanabelagola': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/shravanabelagola/story/page_04.jpg',
        description: (
          'The journey uphill',
          'ಬೆಟ್ಟದ ಮೇಲಿನ ಪ್ರಯಾಣ',
          'पहाड़ी की यात्रा',
        ),
      ),
      (
        path: 'assets/stories/shravanabelagola/story/page_05.jpg',
        description: (
          'The old stone steps',
          'ಹಳೆಯ ಕಲ್ಲಿನ ಮೆಟ್ಟಿಲುಗಳು',
          'पुरानी पत्थर की सीढ़ियाँ',
        ),
      ),
      (
        path: 'assets/stories/shravanabelagola/story/page_07.jpg',
        description: (
          'The gathering at the hill',
          'ಬೆಟ್ಟದ ಮೇಲಿನ ಸಭೆ',
          'पहाड़ी पर सभा',
        ),
      ),
    ],
  ),
  'parshvanath': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/parshvanath/story/page_02.jpg',
        description: ('The palace garden', 'ಅರಮನೆಯ ಉದ್ಯಾನ', 'महल का बगीचा'),
      ),
      (
        path: 'assets/stories/parshvanath/story/page_03.jpg',
        description: ('A moment of compassion', 'ಕರುಣೆಯ ಕ್ಷಣ', 'करुणा का क्षण'),
      ),
      (
        path: 'assets/stories/parshvanath/story/page_04.jpg',
        description: ('The forest path', 'ಕಾಡಿನ ದಾರಿ', 'वन का रास्ता'),
      ),
    ],
  ),
  'chanakya_muni': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/chanakya_muni/story/page_01.jpg',
        description: ('The village', 'ಹಳ್ಳಿ', 'गाँव'),
      ),
      (
        path: 'assets/stories/chanakya_muni/story/page_03.jpg',
        description: (
          'A thoughtful choice',
          'ಚಿಂತನೆಯ ಆಯ್ಕೆ',
          'सोच-समझकर चुनाव',
        ),
      ),
      (
        path: 'assets/stories/chanakya_muni/story/page_05.jpg',
        description: ('The journey onward', 'ಮುಂದಿನ ಪ್ರಯಾಣ', 'आगे की यात्रा'),
      ),
    ],
  ),
  'danthikumara': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/danthikumara/story/01.jpg',
        description: ('The kingdom', 'ರಾಜ್ಯ', 'राज्य'),
      ),
      (
        path: 'assets/stories/danthikumara/story/03.jpg',
        description: ('A generous act', 'ಉದಾರ ಕೃತ್ಯ', 'उदार काम'),
      ),
      (
        path: 'assets/stories/danthikumara/story/05.jpg',
        description: (
          'The road home',
          'ಮನೆಗೆ ಮರಳುವ ದಾರಿ',
          'घर लौटने का रास्ता',
        ),
      ),
    ],
  ),
  'bhaktamara_stotra': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/bhaktamara_stotra/story/03.jpg',
        description: ('The court debate', 'ರಾಜಸಭೆಯ ವಾದ', 'दरबार में वाद'),
      ),
      (
        path: 'assets/stories/bhaktamara_stotra/story/04.jpg',
        description: ('The messengers visit', 'ದೂತರ ಭೇಟಿ', 'दूतों का आना'),
      ),
      (
        path: 'assets/stories/bhaktamara_stotra/story/12.jpg',
        description: (
          'The king asks forgiveness',
          'ರಾಜನು ಕ್ಷಮೆ ಕೇಳುತ್ತಾನೆ',
          'राजा क्षमा माँगते हैं',
        ),
      ),
    ],
  ),
  'maharakshasa_vidyadhara': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/maharakshasa_vidyadhara/story/01.jpg',
        description: ('The palace terrace', 'ಅರಮನೆಯ ಅಂಗಳ', 'महल की छत'),
      ),
      (
        path: 'assets/stories/maharakshasa_vidyadhara/story/02.jpg',
        description: ('The lotus pond', 'ಕಮಲದ ಕೊಳ', 'कमल का तालाब'),
      ),
      (
        path: 'assets/stories/maharakshasa_vidyadhara/story/06.jpg',
        description: ('The visit to the sage', 'ಮುನಿಗಳ ಭೇಟಿ', 'मुनि से भेंट'),
      ),
    ],
  ),
  'padmavathi_hombucha': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/padmavathi_hombucha/story/asking_forgiveness.jpg',
        description: ('Asking forgiveness', 'ಕ್ಷಮೆ ಕೇಳುವುದು', 'क्षमा माँगना'),
      ),
      (
        path: 'assets/stories/padmavathi_hombucha/story/crane_dream.png',
        description: ('The crane dream', 'ಕೊಕ್ಕರೆಯ ಕನಸು', 'सारस का सपना'),
      ),
      (
        path: 'assets/stories/padmavathi_hombucha/story/pearls.jpg',
        description: ('A string of pearls', 'ಮುತ್ತಿನ ಹಾರ', 'मोती की माला'),
      ),
    ],
    puzzle: 'assets/stories/padmavathi_hombucha/muttina_kere.jpg',
  ),
  'namokara_mantra_mahime': LearningGameContent(
    memory: [
      (
        path: 'assets/stories/namokara_mantra_mahime/story/garden.jpg',
        description: ('A garden visit', 'ಉದ್ಯಾನದ ಭೇಟಿ', 'बगीचे की सैर'),
      ),
      (
        path: 'assets/stories/namokara_mantra_mahime/story/bulls.jpg',
        description: ('The patient bulls', 'ತಾಳ್ಮೆಯ ಎತ್ತುಗಳು', 'धैर्यवान बैल'),
      ),
      (
        path: 'assets/stories/namokara_mantra_mahime/story/elephant.jpg',
        description: ('The elephant', 'ಆನೆ', 'हाथी'),
      ),
    ],
  ),
  'vidyucchora': LearningGameContent(
    puzzle: 'assets/stories/vidyucchora/moral.png',
  ),
};

LearningGameContent? learningGamesForStory(String storyId) =>
    (phase09cQuizReview || adventureReview)
    ? learningGameContentForStory(storyId)
    : null;

/// Review coverage is available to validators while player-facing access stays
/// behind the owner review switch above.
LearningGameContent? learningGameContentForStory(String storyId) =>
    _games[storyId];

String gameCopy(QuizCopy copy) =>
    quizCopy(copy, Get.locale?.languageCode ?? 'en');

String gameTitle(LearningActivity activity) => gameCopy(switch (activity) {
  LearningActivity.memory => (
    'Picture pairs',
    'ಚಿತ್ರಗಳ ಜೋಡಿ',
    'चित्रों की जोड़ी',
  ),
  LearningActivity.puzzle => ('Picture puzzle', 'ಚಿತ್ರದ ಒಗಟು', 'चित्र पहेली'),
});
