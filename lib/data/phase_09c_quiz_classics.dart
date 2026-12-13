import '../models/interactive_quiz.dart';
import 'review_quiz_question.dart';

final bahubaliReview = <ReviewQuizQuestion>[
  choice(
    "contests",
    "The brothers choose contests; the three contests",
    "07–10",
    (
      "Why did the brothers compete in contests?",
      "ಸಹೋದರರು ಸ್ಪರ್ಧೆಗಳಲ್ಲಿ ಏಕೆ ಪಾಲ್ಗೊಂಡರು?",
      "दोनों भाइयों ने मुकाबले क्यों किए?",
    ),
    (
      "The contests let the brothers settle their dispute without sending their armies into battle.",
      "ಸೇನೆಗಳ ಯುದ್ಧವಿಲ್ಲದೆ ವಿವಾದ ಬಗೆಹರಿಸಿಕೊಳ್ಳಲು ಸಹೋದರರು ಸ್ಪರ್ಧಿಸಿದರು.",
      "मुकाबलों से भाई अपनी सेनाओं को युद्ध में उतारे बिना विवाद सुलझा सकते थे।",
    ),
    {
      "avoid_war": (
        "To avoid a battle between their armies",
        "ಸೇನೆಗಳ ನಡುವೆ ಯುದ್ಧ ತಪ್ಪಿಸಲು",
        "अपनी सेनाओं के बीच युद्ध टालने के लिए",
      ),
      "crowd": (
        "To entertain the crowd",
        "ಜನರನ್ನು ರಂಜಿಸಲು",
        "लोगों का मनोरंजन करने के लिए",
      ),
      "practice": (
        "To practise for a festival",
        "ಹಬ್ಬಕ್ಕೆ ಅಭ್ಯಾಸ ಮಾಡಲು",
        "त्योहार के लिए अभ्यास करने के लिए",
      ),
    },
    "avoid_war",
  ),
  choice(
    "vines",
    "Page 18",
    "13 upper and middle",
    (
      "Why did vines grow around Bahubali?",
      "ಬಾಹುಬಲಿಯ ಸುತ್ತ ಬಳ್ಳಿಗಳು ಏಕೆ ಬೆಳೆದವು?",
      "बाहुबली के चारों ओर बेलें क्यों उग आईं?",
    ),
    (
      "Bahubali stayed still in kayotsarga meditation for a long time.",
      "ಬಾಹುಬಲಿ ಬಹಳ ಕಾಲ ಕಾಯೋತ್ಸರ್ಗ ಧ್ಯಾನದಲ್ಲಿ ನಿಶ್ಚಲವಾಗಿ ನಿಂತಿದ್ದನು.",
      "बाहुबली लंबे समय तक कायोत्सर्ग ध्यान में स्थिर खड़े रहे।",
    ),
    {
      "still": (
        "He stood still in meditation for a long time.",
        "ಅವನು ದೀರ್ಘಕಾಲ ನಿಶ್ಚಲವಾಗಿ ಧ್ಯಾನ ಮಾಡಿದನು.",
        "वे लंबे समय तक ध्यान में स्थिर खड़े रहे।",
      ),
      "garden": (
        "He was planting a garden.",
        "ಅವನು ಉದ್ಯಾನ ಬೆಳೆಸುತ್ತಿದ್ದನು.",
        "वे बगीचा लगा रहे थे।",
      ),
      "hiding": (
        "He was hiding from his sisters.",
        "ಅವನು ತನ್ನ ಸಹೋದರಿಯರಿಂದ ಅಡಗುತ್ತಿದ್ದನು.",
        "वे अपनी बहनों से छिप रहे थे।",
      ),
    },
    "still",
    type: QuizQuestionType.comicScene,
    scene: "assets/stories/bahubali/story/page_18.jpg",
    sceneLabel: (
      "A standing figure in the forest with vines around his legs.",
      "ಕಾಡಿನಲ್ಲಿ ನಿಂತಿರುವ ವ್ಯಕ್ತಿಯ ಕಾಲುಗಳ ಸುತ್ತ ಬಳ್ಳಿಗಳಿವೆ.",
      "वन में खड़े व्यक्ति के पैरों पर बेलें लिपटी हैं।",
    ),
  ),
  statement(
    "chakra",
    "Page 15",
    "11 lower–12 upper",
    (
      "Bharata’s chakra injured Bahubali.",
      "ಭರತನ ಚಕ್ರವು ಬಾಹುಬಲಿಗೆ ಗಾಯ ಮಾಡಿತು.",
      "भरत के चक्र से बाहुबली घायल हुए।",
    ),
    (
      "The chakra circled Bahubali without harming him.",
      "ಚಕ್ರವು ಬಾಹುಬಲಿಗೆ ಹಾನಿ ಮಾಡದೆ ಅವನನ್ನು ಸುತ್ತಿತು.",
      "चक्र बाहुबली के चारों ओर घूम गया और उन्हें चोट नहीं लगी।",
    ),
    false,
  ),
  choice(
    "forgiveness",
    "Bharata seeks forgiveness after the chakra",
    "12 middle",
    (
      "What did Bharata do when the chakra failed to harm his brother?",
      "ಚಕ್ರವು ಸಹೋದರನಿಗೆ ಹಾನಿ ಮಾಡದಿದ್ದಾಗ ಭರತನು ಏನು ಮಾಡಿದನು?",
      "जब चक्र से भाई को चोट नहीं लगी, तब भरत ने क्या किया?",
    ),
    (
      "Bharata knelt and asked his brother to forgive him.",
      "ಭರತನು ಮೊಣಕಾಲೂರಿ ಸಹೋದರನ ಬಳಿ ಕ್ಷಮೆ ಕೇಳಿದನು.",
      "भरत ने घुटने टेककर भाई से क्षमा माँगी।",
    ),
    {
      "pardon": (
        "He asked for forgiveness.",
        "ಅವನು ಕ್ಷಮೆ ಕೇಳಿದನು.",
        "उन्होंने क्षमा माँगी।",
      ),
      "contest": (
        "He called for another contest.",
        "ಅವನು ಮತ್ತೊಂದು ಸ್ಪರ್ಧೆಗೆ ಕರೆದನು.",
        "उन्होंने एक और मुकाबला माँगा।",
      ),
      "march": (
        "He ordered his army to march.",
        "ಅವನು ಸೇನೆಗೆ ಮುಂದುವರಿಯಲು ಆಜ್ಞೆ ನೀಡಿದನು.",
        "उन्होंने सेना को आगे बढ़ने का आदेश दिया।",
      ),
    },
    "pardon",
  ),
  choice(
    "elephant",
    "Pages 20–21",
    "14 upper and middle",
    (
      "What did the sisters mean by “come down from the elephant”?",
      "‘ಆನೆಯಿಂದ ಕೆಳಗಿಳಿ’ ಎಂದು ಸಹೋದರಿಯರು ಹೇಳಿದ್ದರ ಅರ್ಥವೇನು?",
      "बहनों के “हाथी से उतरो” कहने का क्या अर्थ था?",
    ),
    (
      "They helped Bahubali see that his pride was holding him back.",
      "ತನ್ನ ಹೆಮ್ಮೆಯೇ ತನ್ನನ್ನು ತಡೆಯುತ್ತಿತ್ತು ಎಂಬುದನ್ನು ಬಾಹುಬಲಿಗೆ ಅವರು ತಿಳಿಸಿದರು.",
      "उन्होंने बाहुबली को समझाया कि उनका अभिमान ही उन्हें रोक रहा था।",
    ),
    {
      "pride": ("Let go of pride.", "ಹೆಮ್ಮೆಯನ್ನು ಬಿಡು.", "अभिमान छोड़ो।"),
      "journey": ("Return to the palace.", "ಅರಮನೆಗೆ ಮರಳು.", "महल लौटो।"),
      "farm": (
        "Look after an elephant.",
        "ಆನೆಯನ್ನು ನೋಡಿಕೊಳ್ಳು.",
        "हाथी की देखभाल करो।",
      ),
    },
    "pride",
  ),
  choice(
    "stop",
    "Page 14",
    "11 upper and middle",
    (
      "During a game, you could win by hurting someone. What action is closest to Bahubali’s choice?",
      "ಆಟದಲ್ಲಿ ಯಾರಿಗಾದರೂ ನೋವು ಕೊಟ್ಟು ಗೆಲ್ಲಬಹುದು. ಬಾಹುಬಲಿಯಂತೆ ನೀನು ಏನು ಮಾಡಬಹುದು?",
      "खेल में किसी को चोट पहुँचाकर तुम जीत सकते हो। बाहुबली की तरह तुम क्या कर सकते हो?",
    ),
    (
      "Bahubali lowered Bharata safely. In this situation, stopping also protects the other person.",
      "ಬಾಹುಬಲಿ ಭರತನನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ಕೆಳಗಿಳಿಸಿದನು. ಆಟದಲ್ಲೂ ನಿಲ್ಲುವುದು ಇನ್ನೊಬ್ಬರನ್ನು ಕಾಪಾಡುತ್ತದೆ.",
      "बाहुबली ने भरत को सुरक्षित नीचे उतारा। इस खेल में रुकने से भी दूसरा व्यक्ति सुरक्षित रहता है।",
    ),
    {
      "protect": (
        "Stop and make sure the other person is safe.",
        "ನಿಲ್ಲಿಸಿ ಇನ್ನೊಬ್ಬರು ಸುರಕ್ಷಿತವಾಗಿರುವುದನ್ನು ಖಚಿತಪಡಿಸು.",
        "रुक जाओ और देखो कि दूसरा व्यक्ति सुरक्षित है।",
      ),
      "repeat": (
        "Keep going so that you win.",
        "ಗೆಲ್ಲುವವರೆಗೆ ಆಟ ಮುಂದುವರಿಸು.",
        "जीतने के लिए खेलते रहो।",
      ),
      "blame": (
        "Blame another player.",
        "ಬೇರೊಬ್ಬ ಆಟಗಾರನನ್ನು ದೂಷಿಸು.",
        "किसी और खिलाड़ी को दोष दो।",
      ),
    },
    "protect",
    type: QuizQuestionType.value,
  ),
  chronology(
    "Pages 14, 18, 20",
    "11, 13, 14",
    (
      "Bahubali spared his brother, meditated, and then heard his sisters’ advice.",
      "ಬಾಹುಬಲಿ ಸಹೋದರನಿಗೆ ಹಾನಿ ಮಾಡದೆ ಬಿಟ್ಟನು, ಧ್ಯಾನ ಮಾಡಿದನು, ಬಳಿಕ ಸಹೋದರಿಯರ ಸಲಹೆ ಕೇಳಿದನು.",
      "बाहुबली ने भाई को सुरक्षित छोड़ा, ध्यान किया और फिर बहनों की सलाह सुनी।",
    ),
    {
      "spares": (
        "Bahubali lowers Bharata safely.",
        "ಬಾಹುಬಲಿ ಭರತನನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ಇಳಿಸುತ್ತಾನೆ.",
        "बाहुबली भरत को सुरक्षित उतारते हैं।",
      ),
      "meditates": (
        "Bahubali stands in meditation.",
        "ಬಾಹುಬಲಿ ನಿಂತು ಧ್ಯಾನ ಮಾಡುತ್ತಾನೆ.",
        "बाहुबली खड़े होकर ध्यान करते हैं।",
      ),
      "sisters": (
        "The sisters visit Bahubali.",
        "ಸಹೋದರಿಯರು ಬಾಹುಬಲಿಯನ್ನು ಭೇಟಿಯಾಗುತ್ತಾರೆ.",
        "बहनें बाहुबली से मिलने आती हैं।",
      ),
    },
    {
      "spares": "assets/stories/bahubali/story/page_14.jpg",
      "meditates": "assets/stories/bahubali/story/page_18.jpg",
      "sisters": "assets/stories/bahubali/story/page_20.jpg",
    },
  ),
  matching(
    "Pages 14–15, 20",
    "11–12, 14",
    matchPeople,
    (
      "Bahubali spared his brother, Bharata threw the chakra, and the sisters helped Bahubali see his pride.",
      "ಬಾಹುಬಲಿ ಸಹೋದರನನ್ನು ಕಾಪಾಡಿದನು, ಭರತನು ಚಕ್ರ ಎಸೆದನು, ಸಹೋದರಿಯರು ಬಾಹುಬಲಿಗೆ ತನ್ನ ಹೆಮ್ಮೆಯನ್ನು ಗುರುತಿಸಲು ನೆರವಾದರು.",
      "बाहुबली ने भाई को चोट से बचाया, भरत ने चक्र फेंका और बहनों ने बाहुबली को अपना अभिमान पहचानने में मदद की।",
    ),
    {
      "bahubali": ("Bahubali", "ಬಾಹುಬಲಿ", "बाहुबली"),
      "bharata": ("Bharata", "ಭರತ", "भरत"),
      "sisters": (
        "Brahmi and Sundari",
        "ಬ್ರಾಹ್ಮಿ ಮತ್ತು ಸುಂದರಿ",
        "ब्राह्मी और सुंदरी",
      ),
    },
    {
      "protect": (
        "Lowered his brother safely",
        "ಸಹೋದರನನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ಕೆಳಗಿಳಿಸಿದನು",
        "भाई को सुरक्षित नीचे उतारा",
      ),
      "chakra": ("Threw the chakra", "ಚಕ್ರವನ್ನು ಎಸೆದನು", "चक्र फेंका"),
      "pride": (
        "Helped Bahubali recognize pride",
        "ಬಾಹುಬಲಿಗೆ ಹೆಮ್ಮೆಯನ್ನು ಗುರುತಿಸಲು ನೆರವಾದರು",
        "बाहुबली को अभिमान पहचानने में मदद की",
      ),
    },
    {"bahubali": "protect", "bharata": "chakra", "sisters": "pride"},
  ),
];

final shravanabelagolaReview = <ReviewQuizQuestion>[
  choice(
    "promise",
    "Kalaladevi’s wish and Chavundaraya’s promise",
    "16 middle and lower",
    (
      "What did Chavundaraya promise his mother?",
      "ಚಾವುಂಡರಾಯನು ತನ್ನ ತಾಯಿಗೆ ಯಾವ ಮಾತು ಕೊಟ್ಟನು?",
      "चावुंडराय ने अपनी माँ से क्या वादा किया?",
    ),
    (
      "Chavundaraya promised to help Kalaladevi see Gommata.",
      "ಕಾಳಲಾದೇವಿಗೆ ಗೊಮ್ಮಟನ ದರ್ಶನ ಮಾಡಿಸುವುದಾಗಿ ಚಾವುಂಡರಾಯನು ಮಾತು ಕೊಟ್ಟನು.",
      "चावुंडराय ने काललादेवी को गोम्मट के दर्शन कराने का वादा किया।",
    ),
    {
      "see": (
        "To help her see Gommata",
        "ಗೊಮ್ಮಟನ ದರ್ಶನ ಮಾಡಿಸಲು",
        "उन्हें गोम्मट के दर्शन कराने का",
      ),
      "home": (
        "To build her a palace",
        "ಅವರಿಗೆ ಅರಮನೆ ಕಟ್ಟಿಸಲು",
        "उनके लिए महल बनवाने का",
      ),
      "trip": (
        "To bring her a golden arrow",
        "ಅವರಿಗೆ ಚಿನ್ನದ ಬಾಣ ತರಲು",
        "उनके लिए सोने का तीर लाने का",
      ),
    },
    "see",
  ),
  choice(
    "arrow",
    "Page 5",
    "19",
    (
      "What did the golden arrow point out in the story?",
      "ಕಥೆಯಲ್ಲಿ ಚಿನ್ನದ ಬಾಣ ಯಾವುದನ್ನು ತೋರಿಸಿತು?",
      "कहानी में सोने के तीर ने क्या दिखाया?",
    ),
    (
      "The arrow marked Vindhyagiri, where the image of Bahubali would be carved.",
      "ಬಾಹುಬಲಿಯ ಮೂರ್ತಿಯನ್ನು ಕೆತ್ತುವ ವಿಂಧ್ಯಗಿರಿಯನ್ನು ಬಾಣ ಗುರುತಿಸಿತು.",
      "तीर ने विंध्यगिरि पर उस जगह का संकेत दिया जहाँ बाहुबली की प्रतिमा तराशी जानी थी।",
    ),
    {
      "hill": (
        "The hill where Bahubali’s image would be carved",
        "ಬಾಹುಬಲಿಯ ಮೂರ್ತಿ ಕೆತ್ತುವ ಬೆಟ್ಟ",
        "वह पहाड़ी जहाँ बाहुबली की प्रतिमा तराशी जानी थी",
      ),
      "river": ("A river to cross", "ದಾಟಬೇಕಾದ ನದಿ", "पार करने की नदी"),
      "palace": (
        "The way back to the palace",
        "ಅರಮನೆಗೆ ಮರಳುವ ದಾರಿ",
        "महल लौटने का रास्ता",
      ),
    },
    "hill",
    type: QuizQuestionType.comicScene,
    scene: "assets/stories/shravanabelagola/story/page_05.jpg",
    sceneLabel: (
      "A man on a hill aims a bow at the rocky hill opposite him.",
      "ಒಂದು ಬೆಟ್ಟದ ಮೇಲೆ ನಿಂತ ವ್ಯಕ್ತಿ ಎದುರಿನ ಕಲ್ಲಿನ ಬೆಟ್ಟದತ್ತ ಬಿಲ್ಲು ಗುರಿ ಮಾಡಿದ್ದಾನೆ.",
      "पहाड़ी पर खड़ा व्यक्ति सामने की चट्टानी पहाड़ी की ओर धनुष साध रहा है।",
    ),
  ),
  statement(
    "first_offering",
    "Page 9 and following abhisheka scene",
    "21–22",
    (
      "The first large offerings of milk reached the statue’s feet.",
      "ಮೊದಲೇ ಸುರಿದ ಬಹಳಷ್ಟು ಹಾಲು ಮೂರ್ತಿಯ ಪಾದಗಳನ್ನು ತಲುಪಿತು.",
      "शुरू में चढ़ाया गया ढेर सारा दूध प्रतिमा के पैरों तक पहुँचा।",
    ),
    (
      "At first the milk stopped short. Later Gullakayajji’s little offering reached the feet.",
      "ಮೊದಲು ಹಾಲು ಪಾದಗಳನ್ನು ತಲುಪಲಿಲ್ಲ. ನಂತರ ಗುಳ್ಳಕಾಯಜ್ಜಿ ಸುರಿದ ಸ್ವಲ್ಪ ಹಾಲು ಪಾದಗಳನ್ನು ತಲುಪಿತು.",
      "पहले दूध पैरों तक नहीं पहुँचा। बाद में गुल्लकायज्जी की थोड़ी-सी भेंट पैरों तक पहुँची।",
    ),
    false,
  ),
  choice(
    "milk",
    "Pages 12–13",
    "23–24",
    (
      "What was special about Gullakayajji’s offering?",
      "ಗುಳ್ಳಕಾಯಜ್ಜಿಯ ಅರ್ಪಣೆಯ ವಿಶೇಷವೇನು?",
      "गुल्लकायज्जी की भेंट में क्या खास था?",
    ),
    (
      "She brought a little milk with humble devotion, and it flowed all the way down.",
      "ಅವರು ವಿನಯ ಮತ್ತು ಭಕ್ತಿಯಿಂದ ಸ್ವಲ್ಪ ಹಾಲು ತಂದರು. ಅದು ಮೂರ್ತಿಯ ಪಾದಗಳವರೆಗೆ ಹರಿಯಿತು.",
      "उन्होंने विनम्र भक्ति से थोड़ा दूध चढ़ाया और वह प्रतिमा के पैरों तक बह गया।",
    ),
    {
      "humble": (
        "It was small and offered with devotion.",
        "ಅದು ಚಿಕ್ಕ ಅರ್ಪಣೆ, ಆದರೆ ಭಕ್ತಿಯಿಂದ ನೀಡಿದ್ದು.",
        "वह छोटी-सी भेंट थी, जिसे भक्ति से दिया गया।",
      ),
      "large": (
        "She brought the largest vessel.",
        "ಅವರು ಅತಿ ದೊಡ್ಡ ಪಾತ್ರೆ ತಂದರು.",
        "वे सबसे बड़ा बर्तन लाईं।",
      ),
      "gold": (
        "She offered gold instead of milk.",
        "ಅವರು ಹಾಲಿನ ಬದಲು ಚಿನ್ನ ಅರ್ಪಿಸಿದರು.",
        "उन्होंने दूध की जगह सोना चढ़ाया।",
      ),
    },
    "humble",
  ),
  choice(
    "stone",
    "Carving the statue and Page 7",
    "20",
    (
      "What did the craftspeople shape into Gommata’s statue?",
      "ಗೊಮ್ಮಟನ ಮೂರ್ತಿಯನ್ನು ಶಿಲ್ಪಿಗಳು ಯಾವುದರಿಂದ ಕೆತ್ತಿದರು?",
      "कारीगरों ने गोम्मट की प्रतिमा किससे तराशी?",
    ),
    (
      "The craftspeople carved the statue from the rock of the hill.",
      "ಶಿಲ್ಪಿಗಳು ಬೆಟ್ಟದ ಬಂಡೆಯಿಂದ ಮೂರ್ತಿಯನ್ನು ಕೆತ್ತಿದರು.",
      "कारीगरों ने पहाड़ी की चट्टान से प्रतिमा तराशी।",
    ),
    {
      "rock": ("The rock of the hill", "ಬೆಟ್ಟದ ಬಂಡೆ", "पहाड़ी की चट्टान"),
      "wood": ("A tree trunk", "ಮರದ ದಿಂಡು", "पेड़ का तना"),
      "clay": ("Clay from a river", "ನದಿಯ ಮಣ್ಣು", "नदी की मिट्टी"),
    },
    "rock",
  ),
  choice(
    "appreciation",
    "Page 13",
    "24",
    (
      "A friend’s small contribution helps your group finish a project. What fits Chavundaraya’s lesson?",
      "ಸ್ನೇಹಿತನ ಚಿಕ್ಕ ಸಹಾಯದಿಂದ ಗುಂಪಿನ ಕೆಲಸ ಮುಗಿಯುತ್ತದೆ. ಚಾವುಂಡರಾಯನ ಪಾಠಕ್ಕೆ ಯಾವ ನಡೆ ಹೊಂದುತ್ತದೆ?",
      "दोस्त की छोटी-सी मदद से समूह का काम पूरा होता है। कौन-सा काम चावुंडराय की सीख से मेल खाता है?",
    ),
    (
      "Chavundaraya learned from Gullakayajji’s small offering. You can also value everyone’s help.",
      "ಚಾವುಂಡರಾಯನು ಗುಳ್ಳಕಾಯಜ್ಜಿಯ ಚಿಕ್ಕ ಅರ್ಪಣೆಯಿಂದ ಕಲಿತನು. ನೀನೂ ಎಲ್ಲರ ಸಹಾಯವನ್ನು ಗೌರವಿಸಬಹುದು.",
      "चावुंडराय ने गुल्लकायज्जी की छोटी भेंट से सीखा। तुम भी सबकी मदद की कदर कर सकते हो।",
    ),
    {
      "thanks": (
        "Thank the friend and recognize their help.",
        "ಸ್ನೇಹಿತರಿಗೆ ಧನ್ಯವಾದ ಹೇಳಿ ಅವರ ಸಹಾಯವನ್ನು ಗುರುತಿಸು.",
        "दोस्त को धन्यवाद दो और उसकी मदद की कदर करो।",
      ),
      "credit": (
        "Take all the credit yourself.",
        "ಎಲ್ಲ ಮೆಚ್ಚುಗೆಯನ್ನೂ ನೀನೇ ಪಡೆದುಕೋ.",
        "सारा श्रेय खुद ले लो।",
      ),
      "ignore": (
        "Ignore the help because it was small.",
        "ಸಹಾಯ ಚಿಕ್ಕದು ಎಂದು ಕಡೆಗಣಿಸು.",
        "मदद छोटी थी, इसलिए उसे अनदेखा करो।",
      ),
    },
    "thanks",
    type: QuizQuestionType.value,
  ),
  chronology(
    "Pages 4, 5, 12",
    "18, 19, 23",
    (
      "The dream came first, then the arrow, then Gullakayajji’s offering at the statue.",
      "ಮೊದಲು ಕನಸು, ನಂತರ ಬಾಣ, ಕೊನೆಗೆ ಮೂರ್ತಿಗೆ ಗುಳ್ಳಕಾಯಜ್ಜಿಯ ಅರ್ಪಣೆ.",
      "पहले सपना आया, फिर तीर छोड़ा गया और फिर गुल्लकायज्जी ने प्रतिमा पर दूध चढ़ाया।",
    ),
    {
      "dream": (
        "Chavundaraya receives guidance in a dream.",
        "ಚಾವುಂಡರಾಯನಿಗೆ ಕನಸಿನಲ್ಲಿ ಮಾರ್ಗದರ್ಶನ ಸಿಗುತ್ತದೆ.",
        "चावुंडराय को सपने में मार्गदर्शन मिलता है।",
      ),
      "arrow": (
        "Chavundaraya shoots the golden arrow.",
        "ಚಾವುಂಡರಾಯನು ಚಿನ್ನದ ಬಾಣ ಬಿಡುತ್ತಾನೆ.",
        "चावुंडराय सोने का तीर छोड़ते हैं।",
      ),
      "offering": (
        "Gullakayajji’s milk reaches the feet.",
        "ಗುಳ್ಳಕಾಯಜ್ಜಿಯ ಹಾಲು ಪಾದಗಳನ್ನು ತಲುಪುತ್ತದೆ.",
        "गुल्लकायज्जी का दूध पैरों तक पहुँचता है।",
      ),
    },
    {
      "dream": "assets/stories/shravanabelagola/story/page_04.jpg",
      "arrow": "assets/stories/shravanabelagola/story/page_05.jpg",
      "offering": "assets/stories/shravanabelagola/story/page_12.jpg",
    },
  ),
  matching(
    "The pilgrimage, Page 5, Pages 12–13",
    "16, 19, 23",
    matchPeople,
    (
      "Kalaladevi wished to see Gommata, Chavundaraya fired the arrow, and Gullakayajji offered the little vessel of milk.",
      "ಕಾಳಲಾದೇವಿ ಗೊಮ್ಮಟನ ದರ್ಶನ ಬಯಸಿದರು, ಚಾವುಂಡರಾಯನು ಬಾಣ ಬಿಟ್ಟನು ಮತ್ತು ಗುಳ್ಳಕಾಯಜ್ಜಿ ಚಿಕ್ಕ ಪಾತ್ರೆಯ ಹಾಲನ್ನು ಅರ್ಪಿಸಿದರು.",
      "काललादेवी गोम्मट के दर्शन चाहती थीं, चावुंडराय ने तीर छोड़ा और गुल्लकायज्जी ने छोटे बर्तन का दूध चढ़ाया।",
    ),
    {
      "mother": ("Kalaladevi", "ಕಾಳಲಾದೇವಿ", "काललादेवी"),
      "son": ("Chavundaraya", "ಚಾವುಂಡರಾಯ", "चावुंडराय"),
      "elder": ("Gullakayajji", "ಗುಳ್ಳಕಾಯಜ್ಜಿ", "गुल्लकायज्जी"),
    },
    {
      "wish": (
        "Wished to see Gommata",
        "ಗೊಮ್ಮಟನ ದರ್ಶನ ಬಯಸಿದರು",
        "गोम्मट के दर्शन चाहती थीं",
      ),
      "arrow": (
        "Shot the golden arrow",
        "ಚಿನ್ನದ ಬಾಣ ಬಿಟ್ಟನು",
        "सोने का तीर छोड़ा",
      ),
      "milk": (
        "Offered milk from a small vessel",
        "ಚಿಕ್ಕ ಪಾತ್ರೆಯಿಂದ ಹಾಲು ಅರ್ಪಿಸಿದರು",
        "छोटे बर्तन से दूध चढ़ाया",
      ),
    },
    {"mother": "wish", "son": "arrow", "elder": "milk"},
  ),
];

final parshvanathReview = <ReviewQuizQuestion>[
  choice(
    "log",
    "Life Within the Log; The Two Snakes",
    "02 lower–03 upper",
    (
      "Why did Parshva speak up when he saw the log?",
      "ಕಟ್ಟಿಗೆಯನ್ನು ನೋಡಿ ಪಾರ್ಶ್ವನು ಏಕೆ ಮಾತನಾಡಿದನು?",
      "लकड़ी का लट्ठा देखकर पार्श्व ने क्यों टोका?",
    ),
    (
      "Two living snakes were trapped inside the log and were in danger.",
      "ಕಟ್ಟಿಗೆಯೊಳಗೆ ಎರಡು ಜೀವಂತ ಹಾವುಗಳು ಸಿಕ್ಕಿಕೊಂಡು ಅಪಾಯದಲ್ಲಿದ್ದವು.",
      "लट्ठे में दो जीवित साँप फँसे थे और खतरे में थे।",
    ),
    {
      "snakes": (
        "Two living snakes were inside.",
        "ಒಳಗೆ ಎರಡು ಜೀವಂತ ಹಾವುಗಳಿದ್ದವು.",
        "अंदर दो जीवित साँप थे।",
      ),
      "water": (
        "It blocked the path to a river.",
        "ಅದು ನದಿಯ ದಾರಿಗೆ ಅಡ್ಡವಾಗಿತ್ತು.",
        "उसने नदी का रास्ता रोक रखा था।",
      ),
      "build": (
        "He needed it to build a house.",
        "ಮನೆ ಕಟ್ಟಲು ಅದು ಅವನಿಗೆ ಬೇಕಿತ್ತು.",
        "उन्हें घर बनाने के लिए उसकी ज़रूरत थी।",
      ),
    },
    "snakes",
  ),
  choice(
    "canopy",
    "Dharanendra’s Canopy",
    "07",
    (
      "How did Dharanendra shelter Parshvanath from the rain?",
      "ಮಳೆಯಿಂದ ಪಾರ್ಶ್ವನಾಥರನ್ನು ಧರಣೇಂದ್ರ ಹೇಗೆ ರಕ್ಷಿಸಿದನು?",
      "धरणेंद्र ने पार्श्वनाथ को बारिश से कैसे बचाया?",
    ),
    (
      "Dharanendra spread his serpent hoods above the meditating Parshvanath.",
      "ಧ್ಯಾನದಲ್ಲಿದ್ದ ಪಾರ್ಶ್ವನಾಥರ ಮೇಲೆ ಧರಣೇಂದ್ರ ತನ್ನ ಹೆಡೆಗಳನ್ನು ಹರಡಿದನು.",
      "धरणेंद्र ने ध्यान करते पार्श्वनाथ के ऊपर अपने सर्प-फन फैला दिए।",
    ),
    {
      "hoods": (
        "He spread his serpent hoods above him.",
        "ಅವನ ಮೇಲೆ ತನ್ನ ಹೆಡೆಗಳನ್ನು ಹರಡಿದನು.",
        "उन्होंने उनके ऊपर अपने सर्प-फन फैला दिए।",
      ),
      "tree": (
        "He brought him under a tree.",
        "ಅವರನ್ನು ಮರದ ಕೆಳಗೆ ಕರೆತಂದನು.",
        "वे उन्हें पेड़ के नीचे ले गए।",
      ),
      "roof": (
        "He built him a roof from branches.",
        "ಕೊಂಬೆಗಳಿಂದ ಮೇಲ್ಛಾವಣಿ ಕಟ್ಟಿದನು.",
        "उन्होंने डालियों से छत बनाई।",
      ),
    },
    "hoods",
    type: QuizQuestionType.comicScene,
    scene: "assets/stories/parshvanath/story/page_09.jpg",
    sceneLabel: (
      "Many serpent hoods are spread above a seated figure as the storm continues.",
      "ಬಿರುಗಾಳಿಯ ನಡುವೆ ಕುಳಿತಿರುವ ವ್ಯಕ್ತಿಯ ಮೇಲೆ ಹಲವು ಹಾವಿನ ಹೆಡೆಗಳು ಹರಡಿವೆ.",
      "तूफ़ान में बैठे व्यक्ति के ऊपर कई सर्प-फन फैले हुए हैं।",
    ),
  ),
  statement(
    "storm",
    "The Terrible Storm",
    "05–06",
    (
      "Parshvanath stopped meditating when the water rose.",
      "ನೀರು ಏರಿದಾಗ ಪಾರ್ಶ್ವನಾಥರು ಧ್ಯಾನ ನಿಲ್ಲಿಸಿದರು.",
      "पानी चढ़ने पर पार्श्वनाथ ने ध्यान रोक दिया।",
    ),
    (
      "Parshvanath stayed calm and continued meditating through the storm.",
      "ಪಾರ್ಶ್ವನಾಥರು ಶಾಂತವಾಗಿದ್ದು ಬಿರುಗಾಳಿಯಲ್ಲೂ ಧ್ಯಾನ ಮುಂದುವರಿಸಿದರು.",
      "पार्श्वनाथ शांत रहे और तूफ़ान में भी ध्यान करते रहे।",
    ),
    false,
  ),
  choice(
    "mantra",
    "Words of Peace",
    "03 lower",
    (
      "What did Parshva recite before the injured snakes?",
      "ಗಾಯಗೊಂಡ ಹಾವುಗಳ ಮುಂದೆ ಪಾರ್ಶ್ವನು ಏನನ್ನು ಪಠಿಸಿದನು?",
      "घायल साँपों के सामने पार्श्व ने क्या पढ़ा?",
    ),
    (
      "He recited the Namokara Mantra before the snakes.",
      "ಪಾರ್ಶ್ವನು ಹಾವುಗಳ ಮುಂದೆ ನಮೋಕಾರ ಮಂತ್ರವನ್ನು ಪಠಿಸಿದನು.",
      "उन्होंने साँपों के सामने णमोकार मंत्र पढ़ा।",
    ),
    {
      "mantra": ("The Namokara Mantra", "ನಮೋಕಾರ ಮಂತ್ರ", "णमोकार मंत्र"),
      "poem": ("A poem about rain", "ಮಳೆಯ ಕುರಿತ ಕವಿತೆ", "बारिश की कविता"),
      "order": ("An order from the king", "ರಾಜನ ಆಜ್ಞೆ", "राजा का आदेश"),
    },
    "mantra",
  ),
  choice(
    "knowledge",
    "The Omniscient Lord",
    "09",
    (
      "What did Parshvanath share after attaining Kevala Jnana?",
      "ಕೇವಲಜ್ಞಾನ ಪಡೆದ ಬಳಿಕ ಪಾರ್ಶ್ವನಾಥರು ಏನನ್ನು ತಿಳಿಸಿದರು?",
      "केवलज्ञान पाने के बाद पार्श्वनाथ ने क्या बताया?",
    ),
    (
      "As a Tirthankara, Parshvanath shared the spiritual path.",
      "ತೀರ್ಥಂಕರರಾಗಿ ಪಾರ್ಶ್ವನಾಥರು ಆಧ್ಯಾತ್ಮಿಕ ಮಾರ್ಗವನ್ನು ತಿಳಿಸಿದರು.",
      "तीर्थंकर के रूप में पार्श्वनाथ ने आध्यात्मिक मार्ग बताया।",
    ),
    {
      "path": ("The spiritual path", "ಆಧ್ಯಾತ್ಮಿಕ ಮಾರ್ಗ", "आध्यात्मिक मार्ग"),
      "trick": (
        "A way to make storms",
        "ಬಿರುಗಾಳಿ ಎಬ್ಬಿಸುವ ವಿಧಾನ",
        "तूफ़ान बुलाने का तरीका",
      ),
      "hunt": ("Rules for hunting", "ಬೇಟೆಯ ನಿಯಮಗಳು", "शिकार के नियम"),
    },
    "path",
  ),
  choice(
    "care",
    "Life Within the Log; Words of Peace",
    "02 lower–03",
    (
      "You notice a small creature in danger during a game. Which choice follows Parshva’s example?",
      "ಆಟದ ನಡುವೆ ಚಿಕ್ಕ ಜೀವಿಗೆ ಅಪಾಯ ಇರುವುದನ್ನು ನೀನು ಕಂಡೆ. ಪಾರ್ಶ್ವನಂತೆ ನೀನು ಏನು ಮಾಡಬಹುದು?",
      "खेलते समय तुम्हें एक छोटा जीव संकट में दिखता है। पार्श्व की तरह तुम क्या कर सकते हो?",
    ),
    (
      "Parshva noticed the snakes’ danger and spoke up. Asking a trusted adult for help shows care, too.",
      "ಹಾವುಗಳ ಅಪಾಯವನ್ನು ಕಂಡು ಪಾರ್ಶ್ವನು ಎಚ್ಚರಿಸಿದನು. ನಂಬಿಕೆಯ ಹಿರಿಯರ ಸಹಾಯ ಕೇಳುವುದೂ ಕಾಳಜಿಯನ್ನು ತೋರಿಸುತ್ತದೆ.",
      "पार्श्व ने साँपों का संकट देखकर आवाज़ उठाई। किसी भरोसेमंद बड़े से मदद माँगना भी देखभाल है।",
    ),
    {
      "help": (
        "Pause the game and ask a trusted adult to help.",
        "ಆಟ ನಿಲ್ಲಿಸಿ ನಂಬಿಕೆಯ ಹಿರಿಯರ ಸಹಾಯ ಕೇಳು.",
        "खेल रोककर किसी भरोसेमंद बड़े से मदद माँगो।",
      ),
      "ignore": (
        "Keep playing around the creature.",
        "ಆ ಜೀವಿಯ ಸುತ್ತಲೇ ಆಟ ಮುಂದುವರಿಸು.",
        "जीव के आसपास खेलते रहो।",
      ),
      "scare": (
        "Scare the creature so it moves.",
        "ಆ ಜೀವಿ ಹೋಗುವಂತೆ ಹೆದರಿಸು.",
        "जीव को डराकर भगाओ।",
      ),
    },
    "help",
    type: QuizQuestionType.value,
  ),
  chronology(
    "Life Within the Log; The Terrible Storm; Dharanendra’s Canopy",
    "02, 06, 07",
    (
      "Parshva noticed the snakes long before his meditation in the storm. Dharanendra then came to help.",
      "ಪಾರ್ಶ್ವನು ಬಿರುಗಾಳಿಯ ಧ್ಯಾನಕ್ಕಿಂತ ಬಹಳ ಮೊದಲು ಹಾವುಗಳನ್ನು ಗಮನಿಸಿದನು. ನಂತರ ಧರಣೇಂದ್ರ ನೆರವಿಗೆ ಬಂದನು.",
      "तूफ़ान में ध्यान से बहुत पहले पार्श्व ने साँपों को देखा था। बाद में धरणेंद्र सहायता के लिए आए।",
    ),
    {
      "log": (
        "Parshva notices life inside the log.",
        "ಪಾರ್ಶ್ವನು ಕಟ್ಟಿಗೆಯೊಳಗೆ ಜೀವ ಇರುವುದನ್ನು ಗಮನಿಸುತ್ತಾನೆ.",
        "पार्श्व लट्ठे के अंदर जीवों को महसूस करते हैं।",
      ),
      "storm": (
        "A storm surrounds the meditating muni.",
        "ಧ್ಯಾನದಲ್ಲಿರುವ ಮುನಿಯನ್ನು ಬಿರುಗಾಳಿ ಸುತ್ತುತ್ತದೆ.",
        "ध्यान करते मुनि को तूफ़ान घेर लेता है।",
      ),
      "canopy": (
        "Dharanendra spreads his hoods.",
        "ಧರಣೇಂದ್ರ ಹೆಡೆಗಳನ್ನು ಹರಡುತ್ತಾನೆ.",
        "धरणेंद्र अपने फन फैलाते हैं।",
      ),
    },
    {
      "log": "assets/stories/parshvanath/story/page_02.jpg",
      "storm": "assets/stories/parshvanath/story/page_07.jpg",
      "canopy": "assets/stories/parshvanath/story/page_09.jpg",
    },
  ),
  matching(
    "Words of Peace; The Terrible Storm; Dharanendra’s Canopy",
    "03, 06, 07",
    matchPeople,
    (
      "Parshva recited the mantra, Meghamali sent the storm, and Dharanendra gave shelter.",
      "ಪಾರ್ಶ್ವನು ಮಂತ್ರ ಪಠಿಸಿದನು, ಮೇಘಮಾಲಿ ಬಿರುಗಾಳಿ ಎಬ್ಬಿಸಿದನು ಮತ್ತು ಧರಣೇಂದ್ರ ಆಶ್ರಯ ನೀಡಿದನು.",
      "पार्श्व ने मंत्र पढ़ा, मेघमाली ने तूफ़ान भेजा और धरणेंद्र ने आश्रय दिया।",
    ),
    {
      "parshva": ("Parshva", "ಪಾರ್ಶ್ವ", "पार्श्व"),
      "megha": ("Meghamali", "ಮೇಘಮಾಲಿ", "मेघमाली"),
      "dharanendra": ("Dharanendra", "ಧರಣೇಂದ್ರ", "धरणेंद्र"),
    },
    {
      "mantra": (
        "Recited the mantra to the snakes",
        "ಹಾವುಗಳಿಗೆ ಮಂತ್ರ ಪಠಿಸಿದನು",
        "साँपों के लिए मंत्र पढ़ा",
      ),
      "storm": ("Sent the storm", "ಬಿರುಗಾಳಿ ಎಬ್ಬಿಸಿದನು", "तूफ़ान भेजा"),
      "hoods": (
        "Sheltered Parshvanath with his hoods",
        "ಹೆಡೆಗಳಿಂದ ಪಾರ್ಶ್ವನಾಥರಿಗೆ ಆಶ್ರಯ ಕೊಟ್ಟನು",
        "फनों से पार्श्वनाथ को आश्रय दिया",
      ),
    },
    {"parshva": "mantra", "megha": "storm", "dharanendra": "hoods"},
  ),
];
