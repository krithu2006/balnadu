import '../models/interactive_quiz.dart';
import 'review_quiz_question.dart';

final padmavathiReview = <ReviewQuizQuestion>[
  choice(
    "idol",
    "Leaving Mathura",
    "10",
    (
      "What did Siddhantakirti Muni ask Jinadatta to take when leaving Mathura?",
      "ಮಥುರೆಯಿಂದ ಹೊರಡುವಾಗ ಸಿದ್ಧಾಂತಕೀರ್ತಿ ಮುನಿಗಳು ಜಿನದತ್ತನಿಗೆ ಏನನ್ನು ತೆಗೆದುಕೊಂಡು ಹೋಗಲು ಹೇಳಿದರು?",
      "मथुरा छोड़ते समय सिद्धांतकीर्ति मुनि ने जिनदत्त से क्या साथ ले जाने को कहा?",
    ),
    (
      "The muni told Jinadatta to take Padmavathi Mathe’s idol.",
      "ಪದ್ಮಾವತಿ ಮಾತೆಯ ಮೂರ್ತಿಯನ್ನು ತೆಗೆದುಕೊಂಡು ಹೋಗಲು ಮುನಿಗಳು ಜಿನದತ್ತನಿಗೆ ಹೇಳಿದರು.",
      "मुनि ने जिनदत्त से पद्मावती माता की प्रतिमा साथ ले जाने को कहा।",
    ),
    {
      "mathe": (
        "Padmavathi Mathe’s idol",
        "ಪದ್ಮಾವತಿ ಮಾತೆಯ ಮೂರ್ತಿ",
        "पद्मावती माता की प्रतिमा",
      ),
      "crown": ("The king’s crown", "ರಾಜನ ಕಿರೀಟ", "राजा का मुकुट"),
      "pearls": (
        "Two pearls from the pond",
        "ಕೊಳದಿಂದ ಸಿಕ್ಕ ಎರಡು ಮುತ್ತುಗಳು",
        "तालाब से मिले दो मोती",
      ),
    },
    "mathe",
  ),
  choice(
    "pearl",
    "Two pearls; The pearl on the idol",
    "13–14",
    (
      "What surprised Jinadatta after the two pearls were given away?",
      "ಎರಡು ಮುತ್ತುಗಳನ್ನು ಕೊಟ್ಟ ನಂತರ ಜಿನದತ್ತನಿಗೆ ಯಾವುದರಿಂದ ಆಶ್ಚರ್ಯವಾಯಿತು?",
      "दोनों मोती देने के बाद जिनदत्त को किस बात पर आश्चर्य हुआ?",
    ),
    (
      "The shining pearl he gave the queen appeared on Mathe’s idol the next day.",
      "ರಾಣಿಗೆ ಕೊಟ್ಟ ಹೊಳೆಯುವ ಮುತ್ತು ಮರುದಿನ ಮಾತೆಯ ಮೂರ್ತಿಯ ಮೇಲೆ ಕಾಣಿಸಿತು.",
      "रानी को दिया चमकदार मोती अगले दिन माता की प्रतिमा पर दिखा।",
    ),
    {
      "idol": (
        "The queen’s pearl was on the idol.",
        "ರಾಣಿಯ ಮುತ್ತು ಮೂರ್ತಿಯ ಮೇಲೆ ಇತ್ತು.",
        "रानी का मोती प्रतिमा पर था।",
      ),
      "third": (
        "A third pearl appeared in the pond.",
        "ಕೊಳದಲ್ಲಿ ಮೂರನೆಯ ಮುತ್ತು ಕಾಣಿಸಿತು.",
        "तालाब में तीसरा मोती दिखा।",
      ),
      "lost": (
        "Both pearls were missing.",
        "ಎರಡೂ ಮುತ್ತುಗಳು ಕಾಣೆಯಾಗಿದ್ದವು.",
        "दोनों मोती गायब थे।",
      ),
    },
    "idol",
    type: QuizQuestionType.comicScene,
    scene: "assets/stories/padmavathi_hombucha/story/pearls.jpg",
    sceneLabel: (
      "Two open hands hold one pearl each. One shines and the other has a blemish.",
      "ತೆರೆದ ಎರಡು ಕೈಗಳಲ್ಲಿ ಒಂದೊಂದು ಮುತ್ತಿದೆ. ಒಂದು ಹೊಳೆಯುತ್ತದೆ, ಇನ್ನೊಂದರಲ್ಲಿ ಕಲೆ ಇದೆ.",
      "दो खुली हथेलियों पर एक-एक मोती है। एक चमकता है और दूसरे पर दाग है।",
    ),
  ),
  statement(
    "rule",
    "The dream at Hombuja; A capital and two temples",
    "11 lower–12 lower",
    (
      "Jinadatta made Hombuja his capital.",
      "ಜಿನದತ್ತನು ಹೊಂಬುಜವನ್ನು ತನ್ನ ರಾಜಧಾನಿಯನ್ನಾಗಿ ಮಾಡಿದನು.",
      "जिनदत्त ने होंबुजा को अपनी राजधानी बनाया।",
    ),
    (
      "In the dream Mathe guided him to establish his capital at Hombuja, and he followed her guidance.",
      "ಕನಸಿನಲ್ಲಿ ಮಾತೆ ಹೊಂಬುಜದಲ್ಲಿ ರಾಜಧಾನಿ ಸ್ಥಾಪಿಸಲು ತಿಳಿಸಿದಳು. ಜಿನದತ್ತನು ಆ ಮಾರ್ಗದರ್ಶನವನ್ನು ಪಾಲಿಸಿದನು.",
      "सपने में माता ने होंबुजा में राजधानी बनाने को कहा और जिनदत्त ने उनका मार्गदर्शन माना।",
    ),
    true,
  ),
  choice(
    "bridle",
    "A capital and two temples",
    "12 upper",
    (
      "In the story, what did Jinadatta touch to the idol’s feet?",
      "ಕಥೆಯಲ್ಲಿ ಜಿನದತ್ತನು ಮೂರ್ತಿಯ ಪಾದಗಳಿಗೆ ಏನನ್ನು ತಾಗಿಸಿದನು?",
      "कहानी में जिनदत्त ने प्रतिमा के चरणों से क्या छुआया?",
    ),
    (
      "He touched the iron bit of his horse’s bridle to the feet. The story says it became gold.",
      "ಅವನು ಕುದುರೆಯ ಲಗಾಮಿನ ಕಬ್ಬಿಣದ ಭಾಗವನ್ನು ಪಾದಗಳಿಗೆ ತಾಗಿಸಿದನು. ಅದು ಚಿನ್ನವಾಯಿತು ಎಂದು ಕಥೆ ಹೇಳುತ್ತದೆ.",
      "उसने घोड़े की लगाम का लोहे का हिस्सा चरणों से छुआया। कथा के अनुसार वह सोना बन गया।",
    ),
    {
      "iron": (
        "The iron bit from his horse’s bridle",
        "ಕುದುರೆಯ ಲಗಾಮಿನ ಕಬ್ಬಿಣದ ಭಾಗ",
        "घोड़े की लगाम का लोहे का हिस्सा",
      ),
      "leaf": (
        "A leaf from the Lakki tree",
        "ಲಕ್ಕಿ ಮರದ ಎಲೆ",
        "लक्की के पेड़ की पत्ती",
      ),
      "lemon": ("A basket of lemons", "ನಿಂಬೆಹಣ್ಣಿನ ಬುಟ್ಟಿ", "नींबुओं की टोकरी"),
    },
    "iron",
  ),
  choice(
    "pond",
    "Muttina Kere",
    "16 upper",
    (
      "Why was the pond called Muttina Kere, or Pearl Pond?",
      "ಆ ಕೊಳಕ್ಕೆ ಮುತ್ತಿನ ಕೆರೆ ಎಂಬ ಹೆಸರು ಏಕೆ ಬಂತು?",
      "तालाब का नाम मुत्तिन केरे, यानी मोतियों का तालाब, क्यों पड़ा?",
    ),
    (
      "The two pearls were found in the pond near the temple.",
      "ದೇವಾಲಯದ ಹತ್ತಿರದ ಕೊಳದಲ್ಲಿ ಎರಡು ಮುತ್ತುಗಳು ಸಿಕ್ಕಿದ್ದವು.",
      "मंदिर के पास के तालाब में दो मोती मिले थे।",
    ),
    {
      "found": (
        "Two pearls were found there.",
        "ಅಲ್ಲಿ ಎರಡು ಮುತ್ತುಗಳು ಸಿಕ್ಕವು.",
        "वहाँ दो मोती मिले थे।",
      ),
      "built": (
        "It was built of pearls.",
        "ಅದನ್ನು ಮುತ್ತುಗಳಿಂದ ಕಟ್ಟಿದ್ದರು.",
        "वह मोतियों से बना था।",
      ),
      "queen": (
        "The queen was named Pearl.",
        "ರಾಣಿಯ ಹೆಸರು ಮುತ್ತು ಆಗಿತ್ತು.",
        "रानी का नाम मोती था।",
      ),
    },
    "found",
  ),
  choice(
    "amends",
    "The pearl on the idol; Muttina Kere",
    "14 lower and 16 lower",
    (
      "You realize you treated someone unfairly. What follows Jinadatta’s example?",
      "ನೀನು ಒಬ್ಬರಿಗೆ ಅನ್ಯಾಯ ಮಾಡಿದ್ದನ್ನು ಅರಿತೆ. ಜಿನದತ್ತನಂತೆ ಏನು ಮಾಡಬಹುದು?",
      "तुम समझते हो कि तुमने किसी के साथ ठीक व्यवहार नहीं किया। जिनदत्त की तरह क्या कर सकते हो?",
    ),
    (
      "Jinadatta owned his mistake and asked forgiveness. You can also admit a mistake and try to make it right.",
      "ಜಿನದತ್ತನು ತನ್ನ ತಪ್ಪನ್ನು ಒಪ್ಪಿಕೊಂಡು ಕ್ಷಮೆ ಕೇಳಿದನು. ನೀನೂ ತಪ್ಪನ್ನು ಒಪ್ಪಿ ಸರಿಪಡಿಸಲು ಪ್ರಯತ್ನಿಸಬಹುದು.",
      "जिनदत्त ने अपनी गलती मानी और क्षमा माँगी। तुम भी गलती मानकर उसे सुधारने की कोशिश कर सकते हो।",
    ),
    {
      "repair": (
        "Admit it, apologize, and try to make it right.",
        "ತಪ್ಪು ಒಪ್ಪಿ, ಕ್ಷಮೆ ಕೇಳಿ, ಸರಿಪಡಿಸಲು ಪ್ರಯತ್ನಿಸು.",
        "गलती मानो, माफ़ी माँगो और सुधारने की कोशिश करो।",
      ),
      "ignore": (
        "Act as though nothing happened.",
        "ಏನೂ ಆಗದಂತೆ ನಡೆದುಕೋ.",
        "ऐसा दिखाओ जैसे कुछ हुआ ही नहीं।",
      ),
      "blame": (
        "Say someone else caused the problem.",
        "ಬೇರೆಯವರಿಂದ ಸಮಸ್ಯೆಯಾಯಿತು ಎಂದು ಹೇಳು.",
        "कहो कि समस्या किसी और की वजह से हुई।",
      ),
    },
    "repair",
    type: QuizQuestionType.value,
  ),
  chronology(
    "Leaving Mathura; The dream at Hombuja; The pearl on the idol",
    "10, 11, 14",
    (
      "Jinadatta left Mathura, received guidance at Hombuja, and much later found the shining pearl on the idol.",
      "ಜಿನದತ್ತನು ಮಥುರೆಯನ್ನು ಬಿಟ್ಟನು, ಹೊಂಬುಜದಲ್ಲಿ ಮಾರ್ಗದರ್ಶನ ಪಡೆದನು ಮತ್ತು ಬಹಳ ಕಾಲದ ನಂತರ ಹೊಳೆಯುವ ಮುತ್ತನ್ನು ಮೂರ್ತಿಯ ಮೇಲೆ ಕಂಡನು.",
      "जिनदत्त ने मथुरा छोड़ा, होंबुजा में मार्गदर्शन पाया और बहुत बाद में चमकदार मोती प्रतिमा पर देखा।",
    ),
    {
      "depart": (
        "Jinadatta leaves with the idol.",
        "ಜಿನದತ್ತನು ಮೂರ್ತಿಯೊಂದಿಗೆ ಹೊರಡುತ್ತಾನೆ.",
        "जिनदत्त प्रतिमा लेकर निकलता है।",
      ),
      "dream": (
        "Mathe guides him in a dream at Hombuja.",
        "ಹೊಂಬುಜದಲ್ಲಿ ಮಾತೆ ಕನಸಿನಲ್ಲಿ ಅವನಿಗೆ ದಾರಿ ತೋರಿಸುತ್ತಾಳೆ.",
        "होंबुजा में माता सपने में उसका मार्गदर्शन करती हैं।",
      ),
      "pardon": (
        "Jinadatta asks forgiveness at the idol.",
        "ಜಿನದತ್ತನು ಮೂರ್ತಿಯ ಮುಂದೆ ಕ್ಷಮೆ ಕೇಳುತ್ತಾನೆ.",
        "जिनदत्त प्रतिमा के सामने क्षमा माँगता है।",
      ),
    },
    {
      "depart": "assets/stories/padmavathi_hombucha/story/leaving_mathura.png",
      "dream": "assets/stories/padmavathi_hombucha/story/lakki_dream.png",
      "pardon":
          "assets/stories/padmavathi_hombucha/story/asking_forgiveness.jpg",
    },
  ),
  matching(
    "The crane’s flight; Leaving Mathura; The pearl on the idol",
    "02, 10, 14",
    matchPeople,
    (
      "Shriyaladevi dreamed of a crane, Siddhantakirti advised leaving with the idol, and Jinadatta asked forgiveness later.",
      "ಶ್ರೀಯಲಾದೇವಿ ಕನಸಿನಲ್ಲಿ ಕೊಕ್ಕರೆಯನ್ನು ಕಂಡರು, ಸಿದ್ಧಾಂತಕೀರ್ತಿಗಳು ಮೂರ್ತಿಯೊಂದಿಗೆ ಹೊರಡಲು ಹೇಳಿದರು ಮತ್ತು ನಂತರ ಜಿನದತ್ತನು ಕ್ಷಮೆ ಕೇಳಿದನು.",
      "श्रीयलादेवी ने सपने में सारस देखा, सिद्धांतकीर्ति ने प्रतिमा लेकर जाने की सलाह दी और बाद में जिनदत्त ने क्षमा माँगी।",
    ),
    {
      "queen": ("Shriyaladevi", "ಶ್ರೀಯಲಾದೇವಿ", "श्रीयलादेवी"),
      "muni": (
        "Siddhantakirti Muni",
        "ಸಿದ್ಧಾಂತಕೀರ್ತಿ ಮುನಿ",
        "सिद्धांतकीर्ति मुनि",
      ),
      "king": ("Jinadatta", "ಜಿನದತ್ತ", "जिनदत्त"),
    },
    {
      "crane": (
        "Dreamed of a crane leaving its flock",
        "ಕೊಕ್ಕರೆ ಹಿಂಡಿನಿಂದ ಹೊರಟಂತೆ ಕನಸು ಕಂಡರು",
        "सपने में सारस को झुंड से अलग होते देखा",
      ),
      "advice": (
        "Advised taking Mathe’s idol",
        "ಮಾತೆಯ ಮೂರ್ತಿಯನ್ನು ತೆಗೆದುಕೊಂಡು ಹೋಗಲು ತಿಳಿಸಿದರು",
        "माता की प्रतिमा साथ ले जाने की सलाह दी",
      ),
      "pardon": (
        "Asked forgiveness after seeing the shining pearl",
        "ಹೊಳೆಯುವ ಮುತ್ತನ್ನು ನೋಡಿ ಕ್ಷಮೆ ಕೇಳಿದನು",
        "चमकदार मोती देखकर क्षमा माँगी",
      ),
    },
    {"queen": "crane", "muni": "advice", "king": "pardon"},
  ),
];

final namokaraReview = <ReviewQuizQuestion>[
  choice(
    "bull",
    "The bulls of Shreshthapura; The bull’s next birth",
    "02 lower",
    (
      "How did Padmaruchi comfort the injured bull?",
      "ಗಾಯಗೊಂಡ ಎತ್ತಿಗೆ ಪದ್ಮರುಚಿ ಹೇಗೆ ಸಾಂತ್ವನ ನೀಡಿದನು?",
      "पद्मरुचि ने घायल बैल को कैसे सांत्वना दी?",
    ),
    (
      "Padmaruchi recited the Namokara Mantra into the bull’s ear.",
      "ಪದ್ಮರುಚಿ ಎತ್ತಿನ ಕಿವಿಯಲ್ಲಿ ನಮೋಕಾರ ಮಂತ್ರವನ್ನು ಪಠಿಸಿದನು.",
      "पद्मरुचि ने बैल के कान में णमोकार मंत्र पढ़ा।",
    ),
    {
      "recite": (
        "He recited the Namokara Mantra into its ear.",
        "ಅದರ ಕಿವಿಯಲ್ಲಿ ನಮೋಕಾರ ಮಂತ್ರ ಪಠಿಸಿದನು.",
        "उसके कान में णमोकार मंत्र पढ़ा।",
      ),
      "guards": (
        "He called the palace guards to watch.",
        "ಅರಮನೆಯ ಕಾವಲುಗಾರರನ್ನು ನೋಡಲು ಕರೆದನು.",
        "महल के पहरेदारों को देखने के लिए बुलाया।",
      ),
      "road": (
        "He walked past and did nothing.",
        "ಏನೂ ಮಾಡದೆ ಮುಂದೆ ನಡೆದನು.",
        "वह बिना कुछ किए आगे बढ़ गया।",
      ),
    },
    "recite",
  ),
  choice(
    "remember_picture",
    "A memory of a past life; A new Jain temple",
    "03 lower; 04",
    (
      "Which picture shows the king at the place where he remembered his past life?",
      "ರಾಜನಿಗೆ ಹಿಂದಿನ ಜನ್ಮ ನೆನಪಾದ ಸ್ಥಳವನ್ನು ಯಾವ ಚಿತ್ರ ತೋರಿಸುತ್ತದೆ?",
      "किस चित्र में राजा उस जगह पर है जहाँ उसे अपना पिछला जन्म याद आया?",
    ),
    (
      "The memory returned at the place where the bull had died. The temple was built later.",
      "ಎತ್ತು ಸತ್ತ ಜಾಗದಲ್ಲಿ ರಾಜನಿಗೆ ನೆನಪು ಮರಳಿತು. ಜಿನಾಲಯವನ್ನು ನಂತರ ಕಟ್ಟಿಸಲಾಯಿತು.",
      "जहाँ बैल मरा था वहीं राजा को याद आया। मंदिर बाद में बनवाया गया।",
    ),
    {
      "elephant": (
        "The king on an elephant in the city",
        "ನಗರದಲ್ಲಿ ಆನೆಯ ಮೇಲಿರುವ ರಾಜ",
        "नगर में हाथी पर बैठे राजा",
      ),
      "temple": (
        "The king beside the figures at the temple",
        "ಜಿನಾಲಯದಲ್ಲಿ ಪ್ರತಿಮೆಗಳ ಪಕ್ಕದಲ್ಲಿರುವ ರಾಜ",
        "मंदिर में आकृतियों के पास राजा",
      ),
    },
    "elephant",
    artwork: {
      "elephant": "assets/stories/namokara_mantra_mahime/story/elephant.jpg",
      "temple": "assets/stories/namokara_mantra_mahime/story/temple.jpg",
    },
  ),
  statement(
    "recognition",
    "Padmaruchi recognizes the scene",
    "05",
    (
      "Padmaruchi was startled because the temple figures reminded him of the fallen bull.",
      "ಜಿನಾಲಯದ ಪ್ರತಿಮೆಗಳು ಬಿದ್ದ ಎತ್ತನ್ನು ನೆನಪಿಸಿದ್ದರಿಂದ ಪದ್ಮರುಚಿಗೆ ಆಶ್ಚರ್ಯವಾಯಿತು.",
      "मंदिर की आकृतियों ने गिरे हुए बैल की याद दिलाई, इसलिए पद्मरुचि चौंक गए।",
    ),
    (
      "He recognized the scene because he had recited the mantra beside a bull like that one.",
      "ಅದೇ ರೀತಿಯ ಎತ್ತಿನ ಬಳಿ ಮಂತ್ರ ಪಠಿಸಿದ್ದರಿಂದ ಅವನು ಆ ದೃಶ್ಯವನ್ನು ಗುರುತಿಸಿದನು.",
      "उन्होंने वैसे ही एक बैल के पास मंत्र पढ़ा था, इसलिए दृश्य पहचान लिया।",
    ),
    true,
  ),
  choice(
    "temple",
    "A new Jain temple",
    "04",
    (
      "Why did the king have the figures placed in the new temple?",
      "ಹೊಸ ಜಿನಾಲಯದಲ್ಲಿ ರಾಜನು ಪ್ರತಿಮೆಗಳನ್ನು ಏಕೆ ಇರಿಸಿದನು?",
      "राजा ने नए जिन मंदिर में आकृतियाँ क्यों रखवाईं?",
    ),
    (
      "He wanted to find the person who would recognize the scene and who had recited the mantra.",
      "ದೃಶ್ಯವನ್ನು ಗುರುತಿಸಿ ಮಂತ್ರ ಪಠಿಸಿದ್ದ ವ್ಯಕ್ತಿಯನ್ನು ಹುಡುಕಲು ರಾಜನು ಬಯಸಿದನು.",
      "वह उस व्यक्ति को ढूँढ़ना चाहता था जो दृश्य पहचान ले और जिसने मंत्र पढ़ा था।",
    ),
    {
      "find": (
        "To find the person who had recited the mantra",
        "ಮಂತ್ರ ಪಠಿಸಿದ ವ್ಯಕ್ತಿಯನ್ನು ಹುಡುಕಲು",
        "मंत्र पढ़ने वाले व्यक्ति को ढूँढ़ने के लिए",
      ),
      "pets": (
        "To find someone to look after his animals",
        "ತನ್ನ ಪ್ರಾಣಿಗಳನ್ನು ನೋಡಿಕೊಳ್ಳುವವರನ್ನು ಹುಡುಕಲು",
        "अपने पशुओं की देखभाल करने वाले को ढूँढ़ने के लिए",
      ),
      "sculptor": (
        "To choose a new palace sculptor",
        "ಅರಮನೆಗೆ ಹೊಸ ಶಿಲ್ಪಿಯನ್ನು ಆಯ್ಕೆಮಾಡಲು",
        "महल के लिए नया मूर्तिकार चुनने के लिए",
      ),
    },
    "find",
  ),
  choice(
    "gratitude",
    "The king honours Padmaruchi",
    "06",
    (
      "Why did King Vrishabhadhwaja honour Padmaruchi?",
      "ವೃಷಭಧ್ವಜ ರಾಜನು ಪದ್ಮರುಚಿಯನ್ನು ಏಕೆ ಗೌರವಿಸಿದನು?",
      "राजा वृषभध्वज ने पद्मरुचि का सम्मान क्यों किया?",
    ),
    (
      "The king recognized Padmaruchi as the person who had recited the mantra for him when he was the bull.",
      "ತಾನು ಎತ್ತಾಗಿದ್ದಾಗ ಮಂತ್ರ ಪಠಿಸಿದ ವ್ಯಕ್ತಿಯೇ ಪದ್ಮರುಚಿ ಎಂದು ರಾಜನು ಗುರುತಿಸಿದನು.",
      "राजा ने जाना कि जब वह बैल था, तब पद्मरुचि ने उसके लिए मंत्र पढ़ा था।",
    ),
    {
      "kindness": (
        "Padmaruchi had comforted him when he was the bull.",
        "ತಾನು ಎತ್ತಾಗಿದ್ದಾಗ ಪದ್ಮರುಚಿ ಸಾಂತ್ವನ ನೀಡಿದ್ದನು.",
        "जब वह बैल था, तब पद्मरुचि ने उसे सांत्वना दी थी।",
      ),
      "race": (
        "Padmaruchi had won an elephant race.",
        "ಪದ್ಮರುಚಿ ಆನೆ ಓಟದಲ್ಲಿ ಗೆದ್ದಿದ್ದನು.",
        "पद्मरुचि ने हाथियों की दौड़ जीती थी।",
      ),
      "guard": (
        "Padmaruchi guarded the palace.",
        "ಪದ್ಮರುಚಿ ಅರಮನೆಯನ್ನು ಕಾಯುತ್ತಿದ್ದನು.",
        "पद्मरुचि महल की रखवाली करता था।",
      ),
    },
    "kindness",
  ),
  choice(
    "compassion",
    "The bulls of Shreshthapura; The bull’s next birth",
    "02",
    (
      "You see an animal that is hurt. What is a kind action you can take safely?",
      "ಗಾಯವಾದ ಪ್ರಾಣಿಯನ್ನು ನೀನು ಕಂಡೆ. ಸುರಕ್ಷಿತವಾಗಿ ಯಾವ ದಯೆಯ ಕೆಲಸ ಮಾಡಬಹುದು?",
      "तुम्हें कोई घायल जानवर दिखता है। सुरक्षित ढंग से उसकी मदद कैसे कर सकते हो?",
    ),
    (
      "Padmaruchi noticed the bull’s suffering. You can show care by asking a trusted adult to get help for the animal.",
      "ಪದ್ಮರುಚಿ ಎತ್ತಿನ ನೋವನ್ನು ಗಮನಿಸಿದನು. ನೀನು ನಂಬಿಕೆಯ ಹಿರಿಯರಿಗೆ ತಿಳಿಸಿ ಆ ಪ್ರಾಣಿಗೆ ನೆರವು ಕೊಡಿಸಬಹುದು.",
      "पद्मरुचि ने बैल का दुख देखा। तुम किसी भरोसेमंद बड़े से जानवर के लिए मदद माँग सकते हो।",
    ),
    {
      "help": (
        "Tell a trusted adult so the animal can get help.",
        "ಪ್ರಾಣಿಗೆ ನೆರವು ಸಿಗುವಂತೆ ನಂಬಿಕೆಯ ಹಿರಿಯರಿಗೆ ತಿಳಿಸು.",
        "किसी भरोसेमंद बड़े को बताओ ताकि जानवर को मदद मिले।",
      ),
      "crowd": (
        "Call everyone to crowd around it.",
        "ಎಲ್ಲರನ್ನೂ ಕರೆದು ಅದರ ಸುತ್ತ ಗುಂಪಾಗು.",
        "सबको उसके चारों ओर भीड़ लगाने के लिए बुलाओ।",
      ),
      "noise": (
        "Make a loud noise over it.",
        "ಅದರ ಬಳಿ ಜೋರಾಗಿ ಶಬ್ದ ಮಾಡು.",
        "उसके पास ज़ोर से शोर करो।",
      ),
    },
    "help",
    type: QuizQuestionType.value,
  ),
  chronology(
    "A memory of a past life; A new Jain temple; The king honours Padmaruchi",
    "03 lower, 04, 06",
    (
      "The king remembered his past life, had a temple built to find Padmaruchi, and then honoured him.",
      "ರಾಜನಿಗೆ ಹಿಂದಿನ ಜನ್ಮ ನೆನಪಾಯಿತು, ಪದ್ಮರುಚಿಯನ್ನು ಹುಡುಕಲು ಜಿನಾಲಯ ಕಟ್ಟಿಸಿದನು, ನಂತರ ಅವನನ್ನು ಗೌರವಿಸಿದನು.",
      "राजा को अपना पिछला जन्म याद आया, उसने पद्मरुचि को ढूँढ़ने के लिए मंदिर बनवाया और फिर उसका सम्मान किया।",
    ),
    {
      "memory": (
        "The king remembers his past life.",
        "ರಾಜನಿಗೆ ಹಿಂದಿನ ಜನ್ಮ ನೆನಪಾಗುತ್ತದೆ.",
        "राजा को पिछला जन्म याद आता है।",
      ),
      "figures": (
        "Figures are placed at the new temple.",
        "ಹೊಸ ಜಿನಾಲಯದಲ್ಲಿ ಪ್ರತಿಮೆಗಳನ್ನು ಇರಿಸಲಾಗುತ್ತದೆ.",
        "नए मंदिर में आकृतियाँ रखी जाती हैं।",
      ),
      "honour": (
        "The king honours Padmaruchi.",
        "ರಾಜನು ಪದ್ಮರುಚಿಯನ್ನು ಗೌರವಿಸುತ್ತಾನೆ.",
        "राजा पद्मरुचि का सम्मान करता है।",
      ),
    },
    {
      "memory": "assets/stories/namokara_mantra_mahime/story/elephant.jpg",
      "figures": "assets/stories/namokara_mantra_mahime/story/temple.jpg",
      "honour": "assets/stories/namokara_mantra_mahime/story/honour.jpg",
    },
  ),
  matching(
    "In the garden; The bull’s next birth; A new Jain temple",
    "01, 02 lower, 04",
    matchPeople,
    (
      "Sakalabhushana Kevali told the story, Padmaruchi recited the mantra, and Vrishabhadhwaja had the temple built.",
      "ಸಕಲಭೂಷಣ ಕೇವಲಿಗಳು ಕಥೆ ಹೇಳಿದರು, ಪದ್ಮರುಚಿ ಮಂತ್ರ ಪಠಿಸಿದನು ಮತ್ತು ವೃಷಭಧ್ವಜ ಜಿನಾಲಯ ಕಟ್ಟಿಸಿದನು.",
      "सकलभूषण केवली ने कथा सुनाई, पद्मरुचि ने मंत्र पढ़ा और वृषभध्वज ने जिन मंदिर बनवाया।",
    ),
    {
      "kevali": ("Sakalabhushana Kevali", "ಸಕಲಭೂಷಣ ಕೇವಲಿಗಳು", "सकलभूषण केवली"),
      "merchant": ("Padmaruchi", "ಪದ್ಮರುಚಿ", "पद्मरुचि"),
      "king": ("Vrishabhadhwaja", "ವೃಷಭಧ್ವಜ", "वृषभध्वज"),
    },
    {
      "told": (
        "Told the story of Sugriva’s past lives",
        "ಸುಗ್ರೀವನ ಹಿಂದಿನ ಜನ್ಮಗಳ ಕಥೆ ಹೇಳಿದರು",
        "सुग्रीव के पिछले जन्मों की कथा सुनाई",
      ),
      "recited": (
        "Recited the mantra for the injured bull",
        "ಗಾಯಗೊಂಡ ಎತ್ತಿಗಾಗಿ ಮಂತ್ರ ಪಠಿಸಿದನು",
        "घायल बैल के लिए मंत्र पढ़ा",
      ),
      "temple": (
        "Had a new Jain temple built",
        "ಹೊಸ ಜಿನಾಲಯ ಕಟ್ಟಿಸಿದನು",
        "नया जिन मंदिर बनवाया",
      ),
    },
    {"kevali": "told", "merchant": "recited", "king": "temple"},
  ),
];
