import 'package:get/get.dart';

import '../models/quiz.dart';

typedef _Question = ({String q, List<String> o, int a});

List<_Question> _english() => [
  (
    q: 'Who were Parshva-kumar’s parents?',
    o: [
      'King Samudravijay and Queen Shivadevi',
      'King Ashvasen and Queen Vamadevi',
      'King Siddhartha and Queen Trishala',
      'King Rishabhadeva and Queen Sumangala',
    ],
    a: 1,
  ),
  (
    q: 'Where did King Ashvasen rule?',
    o: ['Ayodhya', 'Mithila', 'Varanasi', 'Dwarka'],
    a: 2,
  ),
  (
    q: 'Who did Prince Parshva marry?',
    o: ['Rajul', 'Prabhavati', 'Chandanbala', 'Brahmi'],
    a: 1,
  ),
  (
    q: 'What type of ritual was Kamath performing?',
    o: ['Varsitapa', 'Samayik', 'Panchagni', 'Pratikraman'],
    a: 2,
  ),
  (
    q: 'What did Parshva discover inside a burning log?',
    o: ['A bird', 'A snake', 'A rabbit', 'A jewel'],
    a: 1,
  ),
  (
    q: 'Who was the injured snake reborn as?',
    o: ['Meghamali', 'Indra', 'Dharanendra', 'Kamath'],
    a: 2,
  ),
  (
    q: 'At what age did Parshva-kumar renounce worldly life?',
    o: ['20', '25', '30', '40'],
    a: 2,
  ),
  (
    q: 'What did Meghamali do when the animals failed to disturb Parshvanath?',
    o: [
      'Created a heavy rainstorm',
      'Set another fire',
      'Sent an army',
      'Built a palace',
    ],
    a: 0,
  ),
  (
    q: 'On which day after renunciation did Parshvanath attain omniscience?',
    o: ['54th day', '72nd day', '84th day', '100th day'],
    a: 2,
  ),
  (
    q: 'Where did Bhagawan Parshvanath attain Nirvana?',
    o: ['Mount Girnar', 'Pavapuri', 'Mount Abu', 'Sametshikhar'],
    a: 3,
  ),
  (
    q: 'Why was the baby named Parshva-kumar?',
    o: [
      'He was born near a palace',
      'His mother had seen a snake passing nearby',
      'A monk chose the name',
      'It was his father’s name',
    ],
    a: 1,
  ),
  (
    q: 'Which quality was Prince Parshva known for?',
    o: ['Cruelty', 'Laziness', 'Courtesy and bravery', 'Pride'],
    a: 2,
  ),
  (
    q: 'What did Parshva recite for the dying snake?',
    o: [
      'A victory song',
      'The Namokkar mantra',
      'A royal promise',
      'A fire prayer',
    ],
    a: 1,
  ),
  (
    q: 'What was Kamath reborn as?',
    o: ['Dharanendra', 'Meghamali', 'A king', 'A monk'],
    a: 1,
  ),
  (
    q: 'What did Parshva become after leaving his family and wealth?',
    o: ['An emperor', 'A merchant', 'A monk', 'A soldier'],
    a: 2,
  ),
  (
    q: 'What name was he known by after renunciation?',
    o: ['Parshvanath', 'Meghamali', 'Ashvasen', 'Dharanendra'],
    a: 0,
  ),
  (
    q: 'Which animals did Meghamali send?',
    o: [
      'Only birds',
      'Elephants, lions, tigers and snakes',
      'Deer and rabbits',
      'Horses and cows',
    ],
    a: 1,
  ),
  (
    q: 'How high did the floodwater rise?',
    o: ['To his ankles', 'To his knees', 'To his neck', 'Above his head'],
    a: 2,
  ),
  (
    q: 'Who protected Parshvanath during the storm?',
    o: ['Kamath', 'Ashvasen', 'Dharanendra', 'Prabhavati'],
    a: 2,
  ),
  (
    q: 'How did Parshvanath regard helper and enemy?',
    o: [
      'With fear',
      'With perfect equanimity',
      'With anger',
      'With attachment',
    ],
    a: 1,
  ),
  (
    q: 'What did Meghamali finally ask for?',
    o: ['A kingdom', 'Forgiveness', 'A reward', 'More power'],
    a: 1,
  ),
  (
    q: 'Which Tirthankar did Parshvanath become?',
    o: ['1st', '12th', '23rd', '24th'],
    a: 2,
  ),
  (
    q: 'How many principal disciples did he have?',
    o: ['Five', 'Ten', 'Twenty-three', 'One hundred'],
    a: 1,
  ),
  (
    q: 'How old was Parshvanath at Nirvana?',
    o: ['30', '84', '100', '120'],
    a: 2,
  ),
];

List<_Question> _hindi() {
  final e = _english();
  const finalOptions = [
    [
      'राजा समुद्रविजय और रानी शिवादेवी',
      'राजा अश्वसेन और रानी वामादेवी',
      'राजा सिद्धार्थ और रानी त्रिशला',
      'राजा ऋषभदेव और रानी सुमंगला',
    ],
    ['अयोध्या', 'मिथिला', 'वाराणसी', 'द्वारका'],
    ['राजुल', 'प्रभावती', 'चंदनबाला', 'ब्राह्मी'],
    ['वर्षीतप', 'सामायिक', 'पंचाग्नि', 'प्रतिक्रमण'],
    ['एक पक्षी', 'एक सर्प', 'एक खरगोश', 'एक रत्न'],
    ['मेघमाली', 'इन्द्र', 'धरणेन्द्र', 'कमठ'],
    ['20', '25', '30', '40'],
    ['भारी वर्षा का तूफ़ान बनाया', 'फिर आग लगाई', 'सेना भेजी', 'महल बनाया'],
    ['54वाँ दिन', '72वाँ दिन', '84वाँ दिन', '100वाँ दिन'],
    ['गिरनार पर्वत', 'पावापुरी', 'माउंट आबू', 'सम्मेदशिखर'],
  ];
  const q = [
    'पार्श्वकुमार के माता-पिता कौन थे?',
    'राजा अश्वसेन कहाँ शासन करते थे?',
    'राजकुमार पार्श्व ने किससे विवाह किया?',
    'कमठ कौन-सा अनुष्ठान कर रहा था?',
    'जलती लकड़ी में पार्श्व ने क्या पाया?',
    'घायल सर्प किस रूप में जन्मा?',
    'पार्श्वकुमार ने किस आयु में संसार त्यागा?',
    'पशु असफल होने पर मेघमाली ने क्या किया?',
    'दीक्षा के किस दिन पार्श्वनाथ को केवलज्ञान मिला?',
    'भगवान पार्श्वनाथ ने निर्वाण कहाँ पाया?',
    'बालक का नाम पार्श्वकुमार क्यों रखा गया?',
    'राजकुमार पार्श्व किस गुण के लिए प्रसिद्ध थे?',
    'पार्श्व ने मरते सर्प के लिए क्या पढ़ा?',
    'कमठ किस रूप में जन्मा?',
    'परिवार और धन छोड़कर पार्श्व क्या बने?',
    'दीक्षा के बाद वे किस नाम से प्रसिद्ध हुए?',
    'मेघमाली ने कौन-से पशु भेजे?',
    'बाढ़ का पानी कहाँ तक पहुँचा?',
    'तूफ़ान में पार्श्वनाथ की रक्षा किसने की?',
    'पार्श्वनाथ ने सहायक और शत्रु को कैसे देखा?',
    'मेघमाली ने अंत में क्या माँगा?',
    'पार्श्वनाथ कौन-से तीर्थंकर बने?',
    'उनके कितने प्रमुख गणधर थे?',
    'निर्वाण के समय पार्श्वनाथ की आयु कितनी थी?',
  ];
  return [
    for (var i = 0; i < e.length; i++)
      (
        q: q[i],
        o: i < finalOptions.length ? finalOptions[i] : e[i].o,
        a: e[i].a,
      ),
  ];
}

List<_Question> _kannada() {
  final e = _english();
  const finalOptions = [
    [
      'ರಾಜ ಸಮುದ್ರವಿಜಯ ಮತ್ತು ರಾಣಿ ಶಿವಾದೇವಿ',
      'ರಾಜ ಅಶ್ವಸೇನ ಮತ್ತು ರಾಣಿ ವಾಮಾದೇವಿ',
      'ರಾಜ ಸಿದ್ಧಾರ್ಥ ಮತ್ತು ರಾಣಿ ತ್ರಿಶಲಾ',
      'ರಾಜ ಋಷಭದೇವ ಮತ್ತು ರಾಣಿ ಸುಮಂಗಲಾ',
    ],
    ['ಅಯೋಧ್ಯೆ', 'ಮಿಥಿಲೆ', 'ವಾರಾಣಸಿ', 'ದ್ವಾರಕೆ'],
    ['ರಾಜುಲ್', 'ಪ್ರಭಾವತಿ', 'ಚಂದನಬಾಲಾ', 'ಬ್ರಾಹ್ಮಿ'],
    ['ವರ್ಷಿತಪ', 'ಸಾಮಾಯಿಕ', 'ಪಂಚಾಗ್ನಿ', 'ಪ್ರತಿಕ್ರಮಣ'],
    ['ಒಂದು ಹಕ್ಕಿ', 'ಒಂದು ಸರ್ಪ', 'ಒಂದು ಮೊಲ', 'ಒಂದು ರತ್ನ'],
    ['ಮೇಘಮಾಲಿ', 'ಇಂದ್ರ', 'ಧರಣೇಂದ್ರ', 'ಕಮಠ'],
    ['20', '25', '30', '40'],
    [
      'ಭಾರಿ ಮಳೆಗಾಳಿ ಸೃಷ್ಟಿಸಿದನು',
      'ಮತ್ತೊಂದು ಬೆಂಕಿ ಹಚ್ಚಿದನು',
      'ಸೇನೆ ಕಳುಹಿಸಿದನು',
      'ಅರಮನೆ ಕಟ್ಟಿದನು',
    ],
    ['54ನೇ ದಿನ', '72ನೇ ದಿನ', '84ನೇ ದಿನ', '100ನೇ ದಿನ'],
    ['ಗಿರ್ನಾರ್ ಪರ್ವತ', 'ಪಾವಾಪುರಿ', 'ಮೌಂಟ್ ಅಬು', 'ಸಮ್ಮೇದಶಿಖರ'],
  ];
  const q = [
    'ಪಾರ್ಶ್ವಕುಮಾರನ ತಂದೆ-ತಾಯಿ ಯಾರು?',
    'ರಾಜ ಅಶ್ವಸೇನ ಎಲ್ಲಿ ಆಳುತ್ತಿದ್ದನು?',
    'ರಾಜಕುಮಾರ ಪಾರ್ಶ್ವನು ಯಾರನ್ನು ವಿವಾಹವಾದನು?',
    'ಕಮಠನು ಯಾವ ಆಚರಣೆ ಮಾಡುತ್ತಿದ್ದನು?',
    'ಉರಿಯುವ ಮರದೊಳಗೆ ಪಾರ್ಶ್ವನು ಏನು ಕಂಡನು?',
    'ಗಾಯಗೊಂಡ ಸರ್ಪವು ಯಾರಾಗಿ ಜನಿಸಿತು?',
    'ಪಾರ್ಶ್ವಕುಮಾರನು ಯಾವ ವಯಸ್ಸಿನಲ್ಲಿ ಲೋಕ ತ್ಯಜಿಸಿದನು?',
    'ಪ್ರಾಣಿಗಳು ವಿಫಲವಾದಾಗ ಮೇಘಮಾಲಿ ಏನು ಮಾಡಿದನು?',
    'ದೀಕ್ಷೆಯ ಎಷ್ಟನೇ ದಿನ ಪಾರ್ಶ್ವನಾಥರಿಗೆ ಕೇವಲಜ್ಞಾನ ದೊರೆಯಿತು?',
    'ಭಗವಾನ್ ಪಾರ್ಶ್ವನಾಥರು ಎಲ್ಲಿ ನಿರ್ವಾಣ ಪಡೆದರು?',
    'ಮಗುವಿಗೆ ಪಾರ್ಶ್ವಕುಮಾರ ಎಂದು ಏಕೆ ಹೆಸರಿಟ್ಟರು?',
    'ರಾಜಕುಮಾರ ಪಾರ್ಶ್ವನು ಯಾವ ಗುಣಕ್ಕೆ ಹೆಸರಾಗಿದ್ದನು?',
    'ಸಾಯುತ್ತಿದ್ದ ಸರ್ಪಕ್ಕಾಗಿ ಪಾರ್ಶ್ವನು ಏನು ಪಠಿಸಿದನು?',
    'ಕಮಠನು ಯಾರಾಗಿ ಮರುಜನ್ಮ ಪಡೆದನು?',
    'ಕುಟುಂಬ ಮತ್ತು ಸಂಪತ್ತು ಬಿಟ್ಟು ಪಾರ್ಶ್ವನು ಏನಾದನು?',
    'ದೀಕ್ಷೆಯ ನಂತರ ಅವನು ಯಾವ ಹೆಸರಿನಿಂದ ಪ್ರಸಿದ್ಧನಾದನು?',
    'ಮೇಘಮಾಲಿ ಯಾವ ಪ್ರಾಣಿಗಳನ್ನು ಕಳುಹಿಸಿದನು?',
    'ನೆರೆಯ ನೀರು ಎಷ್ಟು ಎತ್ತರ ಏರಿತು?',
    'ಬಿರುಗಾಳಿಯಲ್ಲಿ ಪಾರ್ಶ್ವನಾಥರನ್ನು ಯಾರು ರಕ್ಷಿಸಿದರು?',
    'ಸಹಾಯಕ ಮತ್ತು ಶತ್ರುವನ್ನು ಪಾರ್ಶ್ವನಾಥರು ಹೇಗೆ ಕಂಡರು?',
    'ಕೊನೆಗೆ ಮೇಘಮಾಲಿ ಏನು ಕೇಳಿದನು?',
    'ಪಾರ್ಶ್ವನಾಥರು ಎಷ್ಟನೇ ತೀರ್ಥಂಕರರಾದರು?',
    'ಅವರಿಗೆ ಎಷ್ಟು ಪ್ರಮುಖ ಗಣಧರರಿದ್ದರು?',
    'ನಿರ್ವಾಣದ ಸಮಯದಲ್ಲಿ ಪಾರ್ಶ್ವನಾಥರ ವಯಸ್ಸೆಷ್ಟು?',
  ];
  return [
    for (var i = 0; i < e.length; i++)
      (
        q: q[i],
        o: i < finalOptions.length ? finalOptions[i] : e[i].o,
        a: e[i].a,
      ),
  ];
}

List<_Question> _localized() => switch (Get.locale?.languageCode) {
  'hi' => _hindi(),
  'kn' => _kannada(),
  _ => _english(),
};

List<Quiz> parshvanathFinalQuiz() =>
    _build(_localized().take(10).toList(), 'parshvanath_final_');

/// One question per chapter — the single best test of that chapter's
/// content, chosen from the same 24-question bank the final quiz draws
/// from (already translated in all three supported languages).
List<Quiz> parshvanathChapterQuiz(int chapter) {
  const indices = {
    1: [0],
    2: [4],
    3: [6],
    4: [7],
    5: [20],
    6: [8],
    7: [9],
  };
  final all = _localized();
  return _build([
    for (final i in indices[chapter] ?? const <int>[]) all[i],
  ], 'parshvanath_chapter_${chapter}_');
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
