import 'package:get/get.dart';

import '../models/quiz.dart';

typedef _Question = ({String q, List<String> o, int a});

// A deliberately balanced ten-question journey through the complete comic,
// including the protection, equanimity, omniscience, and Nirvana pages.
List<_Question> _finalEnglish() => [
  (
    q: 'Where did King Ashvasen and Queen Vamadevi live?',
    o: ['Ayodhya', 'Varanasi', 'Mithila', 'Pavapuri'],
    a: 1,
  ),
  (
    q: 'What ritual was Kamath performing?',
    o: ['Panchagni', 'Samayik', 'Pratikraman', 'Varsitapa'],
    a: 0,
  ),
  (
    q: 'What did Parshva find inside the burning log?',
    o: ['A bird', 'Two snakes', 'A jewel', 'A rabbit'],
    a: 1,
  ),
  (
    q: 'Who were the two injured snakes reborn as?',
    o: [
      'Meghamali and Kamath',
      'Dharanendra and Padmavati',
      'Ashvasen and Vamadevi',
      'Two lions',
    ],
    a: 1,
  ),
  (
    q: 'At what age did Parshva renounce worldly life?',
    o: ['Twenty', 'Thirty', 'Forty', 'Fifty'],
    a: 1,
  ),
  (
    q: 'What did Meghamali create after the animals failed?',
    o: ['A palace', 'A heavy rainstorm', 'A feast', 'A bridge'],
    a: 1,
  ),
  (
    q: 'Who sheltered Parshvanath during the storm?',
    o: [
      'Dharanendra and Padmavati',
      'Kamath and Meghamali',
      'His parents',
      'His soldiers',
    ],
    a: 0,
  ),
  (
    q: 'How did Parshvanath regard his helper and his enemy?',
    o: ['With fear', 'With perfect equanimity', 'With anger', 'With pride'],
    a: 1,
  ),
  (
    q: 'What perfect knowledge did the 23rd Tirthankar attain?',
    o: ['Kevala Jnana', 'Panchagni', 'A royal title', 'A magic weapon'],
    a: 0,
  ),
  (
    q: 'Where did Parshvanath attain Nirvana at age one hundred?',
    o: ['Mount Girnar', 'Sametshikhar', 'Mount Abu', 'Varanasi'],
    a: 1,
  ),
];

List<_Question> _finalHindi() => [
  (
    q: 'राजा अश्वसेन और रानी वामादेवी कहाँ रहते थे?',
    o: ['अयोध्या', 'वाराणसी', 'मिथिला', 'पावापुरी'],
    a: 1,
  ),
  (
    q: 'कमठ कौन-सा अनुष्ठान कर रहा था?',
    o: ['पंचाग्नि', 'सामायिक', 'प्रतिक्रमण', 'वर्षीतप'],
    a: 0,
  ),
  (
    q: 'जलती लकड़ी के भीतर पार्श्व ने क्या पाया?',
    o: ['एक पक्षी', 'दो सर्प', 'एक रत्न', 'एक खरगोश'],
    a: 1,
  ),
  (
    q: 'दो घायल सर्पों का पुनर्जन्म किस रूप में हुआ?',
    o: [
      'मेघमाली और कमठ',
      'धरणेन्द्र और पद्मावती',
      'अश्वसेन और वामादेवी',
      'दो सिंह',
    ],
    a: 1,
  ),
  (
    q: 'पार्श्व ने किस आयु में संसार त्यागा?',
    o: ['बीस', 'तीस', 'चालीस', 'पचास'],
    a: 1,
  ),
  (
    q: 'पशु असफल होने पर मेघमाली ने क्या बनाया?',
    o: ['एक महल', 'भयंकर वर्षा का तूफ़ान', 'एक भोज', 'एक पुल'],
    a: 1,
  ),
  (
    q: 'तूफ़ान में पार्श्वनाथ की रक्षा किसने की?',
    o: [
      'धरणेन्द्र और पद्मावती',
      'कमठ और मेघमाली',
      'उनके माता-पिता',
      'उनके सैनिक',
    ],
    a: 0,
  ),
  (
    q: 'पार्श्वनाथ ने सहायक और शत्रु को कैसे देखा?',
    o: ['भय से', 'पूर्ण समता से', 'क्रोध से', 'अभिमान से'],
    a: 1,
  ),
  (
    q: 'तेईसवें तीर्थंकर ने कौन-सा पूर्ण ज्ञान पाया?',
    o: ['केवलज्ञान', 'पंचाग्नि', 'राजकीय उपाधि', 'जादुई अस्त्र'],
    a: 0,
  ),
  (
    q: 'सौ वर्ष की आयु में पार्श्वनाथ ने निर्वाण कहाँ पाया?',
    o: ['गिरनार पर्वत', 'सम्मेदशिखर', 'माउंट आबू', 'वाराणसी'],
    a: 1,
  ),
];

List<_Question> _finalKannada() => [
  (
    q: 'ರಾಜ ಅಶ್ವಸೇನ ಮತ್ತು ರಾಣಿ ವಾಮಾದೇವಿ ಎಲ್ಲಿ ವಾಸಿಸುತ್ತಿದ್ದರು?',
    o: ['ಅಯೋಧ್ಯೆ', 'ವಾರಾಣಸಿ', 'ಮಿಥಿಲೆ', 'ಪಾವಾಪುರಿ'],
    a: 1,
  ),
  (
    q: 'ಕಮಠನು ಯಾವ ಆಚರಣೆ ಮಾಡುತ್ತಿದ್ದನು?',
    o: ['ಪಂಚಾಗ್ನಿ', 'ಸಾಮಾಯಿಕ', 'ಪ್ರತಿಕ್ರಮಣ', 'ವರ್ಷಿತಪ'],
    a: 0,
  ),
  (
    q: 'ಉರಿಯುವ ಮರದೊಳಗೆ ಪಾರ್ಶ್ವನು ಏನು ಕಂಡನು?',
    o: ['ಒಂದು ಹಕ್ಕಿ', 'ಎರಡು ಸರ್ಪಗಳು', 'ಒಂದು ರತ್ನ', 'ಒಂದು ಮೊಲ'],
    a: 1,
  ),
  (
    q: 'ಗಾಯಗೊಂಡ ಎರಡು ಸರ್ಪಗಳು ಯಾರಾಗಿ ಮರುಜನ್ಮ ಪಡೆದವು?',
    o: [
      'ಮೇಘಮಾಲಿ ಮತ್ತು ಕಮಠ',
      'ಧರಣೇಂದ್ರ ಮತ್ತು ಪದ್ಮಾವತಿ',
      'ಅಶ್ವಸೇನ ಮತ್ತು ವಾಮಾದೇವಿ',
      'ಎರಡು ಸಿಂಹಗಳು',
    ],
    a: 1,
  ),
  (
    q: 'ಪಾರ್ಶ್ವನು ಯಾವ ವಯಸ್ಸಿನಲ್ಲಿ ಲೋಕಜೀವನ ತ್ಯಜಿಸಿದನು?',
    o: ['ಇಪ್ಪತ್ತು', 'ಮೂವತ್ತು', 'ನಲವತ್ತು', 'ಐವತ್ತು'],
    a: 1,
  ),
  (
    q: 'ಪ್ರಾಣಿಗಳು ವಿಫಲವಾದಾಗ ಮೇಘಮಾಲಿ ಏನು ಸೃಷ್ಟಿಸಿದನು?',
    o: ['ಅರಮನೆ', 'ಭಾರಿ ಮಳೆಗಾಳಿ', 'ಔತಣ', 'ಸೇತುವೆ'],
    a: 1,
  ),
  (
    q: 'ಬಿರುಗಾಳಿಯಲ್ಲಿ ಪಾರ್ಶ್ವನಾಥರನ್ನು ಯಾರು ರಕ್ಷಿಸಿದರು?',
    o: [
      'ಧರಣೇಂದ್ರ ಮತ್ತು ಪದ್ಮಾವತಿದೇವಿ',
      'ಕಮಠ ಮತ್ತು ಮೇಘಮಾಲಿ',
      'ಅವರ ತಂದೆ-ತಾಯಿ',
      'ಅವರ ಸೈನಿಕರು',
    ],
    a: 0,
  ),
  (
    q: 'ಪಾರ್ಶ್ವನಾಥರು ಸಹಾಯಕ ಮತ್ತು ಶತ್ರುವನ್ನು ಹೇಗೆ ಕಂಡರು?',
    o: ['ಭಯದಿಂದ', 'ಪರಿಪೂರ್ಣ ಸಮಭಾವದಿಂದ', 'ಕೋಪದಿಂದ', 'ಅಹಂಕಾರದಿಂದ'],
    a: 1,
  ),
  (
    q: '23ನೇ ತೀರ್ಥಂಕರರು ಯಾವ ಪರಿಪೂರ್ಣ ಜ್ಞಾನ ಪಡೆದರು?',
    o: ['ಕೇವಲಜ್ಞಾನ', 'ಪಂಚಾಗ್ನಿ', 'ರಾಜಬಿರುದು', 'ಮಾಯಾ ಆಯುಧ'],
    a: 0,
  ),
  (
    q: 'ನೂರು ವರ್ಷ ವಯಸ್ಸಿನಲ್ಲಿ ಪಾರ್ಶ್ವನಾಥರು ಎಲ್ಲಿ ನಿರ್ವಾಣ ಪಡೆದರು?',
    o: ['ಗಿರ್ನಾರ್ ಪರ್ವತ', 'ಸಮ್ಮೇದಶಿಖರ', 'ಮೌಂಟ್ ಅಬು', 'ವಾರಾಣಸಿ'],
    a: 1,
  ),
];

List<Quiz> parshvanathFinalQuiz() =>
    parshvanathFinalQuizForLanguage(Get.locale?.languageCode ?? 'en');

/// Kept separate from GetX so the three localized question sets can be
/// checked directly without changing the active app language in a test.
List<Quiz> parshvanathFinalQuizForLanguage(String languageCode) {
  final questions = switch (languageCode) {
    'hi' => _finalHindi(),
    'kn' => _finalKannada(),
    _ => _finalEnglish(),
  };
  return _build(questions, 'parshvanath_final_');
}

List<Quiz> _build(List<_Question> questions, String prefix) => [
  for (var i = 0; i < questions.length; i++)
    Quiz(
      id: '${prefix}q${i + 1}',
      storyId: 'parshvanath',
      question: questions[i].q,
      options: questions[i].o,
      correctOptionIndex: questions[i].a,
    ),
];
