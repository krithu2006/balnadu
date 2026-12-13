import '../models/interactive_quiz.dart';
import 'review_quiz_question.dart';

final chanakyaReview = <ReviewQuizQuestion>[
  choice(
    "ambali",
    "The Weaver’s Elderly Woman; Three Foolish People",
    "25–26",
    (
      "What did the woman teach Chanakya about eating hot ambali?",
      "ಬಿಸಿ ಅಂಬಲಿಯನ್ನು ಕುಡಿಯುವ ಬಗ್ಗೆ ಹಿರಿಯ ಮಹಿಳೆ ಚಾಣಕ್ಯನಿಗೆ ಏನು ಕಲಿಸಿದಳು?",
      "बुज़ुर्ग महिला ने चाणक्य को गरम अंबली खाने के बारे में क्या सिखाया?",
    ),
    (
      "The edges were cooler, so he could start there safely.",
      "ಅಂಚು ತಣ್ಣಗಿತ್ತು. ಅಲ್ಲಿಂದ ಸುರಕ್ಷಿತವಾಗಿ ತಿನ್ನಲು ಆರಂಭಿಸಬಹುದಿತ್ತು.",
      "किनारे कम गरम थे, इसलिए वहाँ से शुरू करना आसान था।",
    ),
    {
      "edge": (
        "Start at the cooler edge.",
        "ತಣ್ಣಗಿರುವ ಅಂಚಿನಿಂದ ಆರಂಭಿಸು.",
        "ठंडे किनारे से शुरू करो।",
      ),
      "middle": (
        "Start in the middle.",
        "ಮಧ್ಯದಿಂದ ಆರಂಭಿಸು.",
        "बीच से शुरू करो।",
      ),
      "fast": (
        "Eat it as quickly as possible.",
        "ಬಹಳ ಬೇಗ ತಿಂದುಬಿಡು.",
        "जितनी जल्दी हो सके खा लो।",
      ),
    },
    "edge",
  ),
  choice(
    "cowshed",
    "The Wanderings of Chanakya Rishi; The Weaver’s Elderly Woman",
    "37 and 25",
    (
      "Which picture shows Chanakya after he became a muni?",
      "ಚಾಣಕ್ಯನು ಮುನಿಯಾದ ನಂತರದ ಚಿತ್ರ ಯಾವುದು?",
      "किस चित्र में चाणक्य मुनि बन चुके हैं?",
    ),
    (
      "After taking Jain initiation, Chanakya Rishi meditated by the Sona River.",
      "ಜೈನ ದೀಕ್ಷೆಯ ನಂತರ ಚಾಣಕ್ಯ ಋಷಿ ಸೋನಾ ನದಿಯ ಬಳಿ ಧ್ಯಾನ ಮಾಡಿದರು.",
      "जैन दीक्षा के बाद चाणक्य ऋषि ने सोना नदी के पास ध्यान किया।",
    ),
    {
      "river": (
        "Chanakya meditating by the river",
        "ನದಿಯ ಬಳಿ ಧ್ಯಾನ ಮಾಡುತ್ತಿರುವ ಚಾಣಕ್ಯ",
        "नदी के पास ध्यान करते चाणक्य",
      ),
      "ambali": (
        "Chanakya being served ambali",
        "ಅಂಬಲಿ ಪಡೆಯುತ್ತಿರುವ ಚಾಣಕ್ಯ",
        "अंबली लेते चाणक्य",
      ),
    },
    "river",
    artwork: {
      "river": "assets/stories/chanakya_muni/story/page_37.jpg",
      "ambali": "assets/stories/chanakya_muni/story/page_25.jpg",
    },
  ),
  statement(
    "release",
    "Forgiving Subandhu",
    "35",
    (
      "Chanakya forgave Subandhu and had him released from prison.",
      "ಚಾಣಕ್ಯನು ಸುಬಂಧುವನ್ನು ಕ್ಷಮಿಸಿ ಸೆರೆಮನೆಯಿಂದ ಬಿಡುಗಡೆ ಮಾಡಿಸಿದನು.",
      "चाणक्य ने सुबंधु को क्षमा किया और कारागार से छुड़ाया।",
    ),
    (
      "Although Subandhu had wronged him, Chanakya let him leave prison and gave him work as a minister.",
      "ಸುಬಂಧು ತನಗೆ ಅನ್ಯಾಯ ಮಾಡಿದ್ದರೂ ಚಾಣಕ್ಯನು ಅವನನ್ನು ಬಿಡುಗಡೆ ಮಾಡಿಸಿ ಮಂತ್ರಿಯ ಕೆಲಸ ಕೊಟ್ಟನು.",
      "सुबंधु ने उनके साथ अन्याय किया था, फिर भी चाणक्य ने उसे छुड़ाकर मंत्री का काम दिया।",
    ),
    true,
  ),
  choice(
    "strategy",
    "Chanakya Learns His Mistake; A New Strategy",
    "27–28",
    (
      "How did Chanakya change his approach after listening to the woman?",
      "ಹಿರಿಯ ಮಹಿಳೆಯ ಮಾತು ಕೇಳಿದ ನಂತರ ಚಾಣಕ್ಯನು ತನ್ನ ವಿಧಾನವನ್ನು ಹೇಗೆ ಬದಲಿಸಿದನು?",
      "महिला की बात सुनकर चाणक्य ने अपना तरीका कैसे बदला?",
    ),
    (
      "He first persuaded Mahapadma’s chiefs to support Chandrabhukta.",
      "ಮೊದಲು ಮಹಾಪದ್ಮನ ಮುಖ್ಯಸ್ಥರು ಚಂದ್ರಭುಕ್ತನನ್ನು ಬೆಂಬಲಿಸುವಂತೆ ಮನವೊಲಿಸಿದನು.",
      "उन्होंने पहले महापद्म के सरदारों को चंद्रभुक्त का साथ देने के लिए राज़ी किया।",
    ),
    {
      "chiefs": (
        "He approached Mahapadma’s chiefs first.",
        "ಮೊದಲು ಮಹಾಪದ್ಮನ ಮುಖ್ಯಸ್ಥರನ್ನು ಸಂಪರ್ಕಿಸಿದನು.",
        "उन्होंने पहले महापद्म के सरदारों से बात की।",
      ),
      "same": (
        "He kept attacking in the same way.",
        "ಅದೇ ರೀತಿಯಲ್ಲಿ ಆಕ್ರಮಣ ಮುಂದುವರಿಸಿದನು.",
        "वे उसी तरह हमला करते रहे।",
      ),
      "leave": (
        "He left Chandrabhukta and went home.",
        "ಚಂದ್ರಭುಕ್ತನನ್ನು ಬಿಟ್ಟು ಮನೆಗೆ ಹೋದನು.",
        "वे चंद्रभुक्त को छोड़कर घर चले गए।",
      ),
    },
    "chiefs",
  ),
  choice(
    "teacher",
    "Renunciation and Jain Initiation",
    "36 upper",
    (
      "What did Chanakya choose when he left behind power and possessions?",
      "ಅಧಿಕಾರ ಮತ್ತು ಆಸ್ತಿಯನ್ನು ಬಿಟ್ಟ ಚಾಣಕ್ಯನು ಯಾವ ದಾರಿ ಆರಿಸಿಕೊಂಡನು?",
      "सत्ता और संपत्ति छोड़कर चाणक्य ने कौन-सा रास्ता चुना?",
    ),
    (
      "Chanakya took Jain initiation from Acharya Mativara and became a muni.",
      "ಚಾಣಕ್ಯನು ಆಚಾರ್ಯ ಮತಿವರರಿಂದ ಜೈನ ದೀಕ್ಷೆ ಪಡೆದು ಮುನಿಯಾದನು.",
      "चाणक्य ने आचार्य मतिवर से जैन दीक्षा लेकर मुनि का जीवन चुना।",
    ),
    {
      "muni": (
        "He became a Jain muni.",
        "ಅವನು ಜೈನ ಮುನಿಯಾದನು.",
        "वे जैन मुनि बने।",
      ),
      "ruler": (
        "He became king himself.",
        "ಅವನೇ ರಾಜನಾದನು.",
        "वे स्वयं राजा बन गए।",
      ),
      "merchant": (
        "He became a merchant.",
        "ಅವನು ವ್ಯಾಪಾರಿಯಾದನು.",
        "वे व्यापारी बन गए।",
      ),
    },
    "muni",
  ),
  choice(
    "no_revenge",
    "Forgiveness in Place of Hatred",
    "40",
    (
      "Someone apologizes for being unkind. Which choice reflects Chanakya Rishi’s forgiveness?",
      "ಕೆಟ್ಟದಾಗಿ ನಡೆದುಕೊಂಡಿದ್ದಕ್ಕೆ ಒಬ್ಬರು ಕ್ಷಮೆ ಕೇಳುತ್ತಾರೆ. ಚಾಣಕ್ಯ ಋಷಿಯ ಕ್ಷಮೆಯ ಗುಣವನ್ನು ಯಾವ ಆಯ್ಕೆ ತೋರಿಸುತ್ತದೆ?",
      "कोई अपने बुरे व्यवहार के लिए माफ़ी माँगता है। कौन-सा काम चाणक्य ऋषि की क्षमा दिखाता है?",
    ),
    (
      "Chanakya Rishi let go of anger. In this situation you can choose forgiveness without trying to hurt back.",
      "ಚಾಣಕ್ಯ ಋಷಿ ಕೋಪ ಬಿಟ್ಟರು. ಈ ಸಂದರ್ಭದಲ್ಲೂ ನೀನು ಸೇಡು ತೀರಿಸದೆ ಕ್ಷಮಿಸಬಹುದು.",
      "चाणक्य ऋषि ने क्रोध छोड़ दिया। तुम भी बदला लिए बिना क्षमा करने का रास्ता चुन सकते हो।",
    ),
    {
      "forgive": (
        "Accept the apology and leave revenge behind.",
        "ಕ್ಷಮೆಯನ್ನು ಒಪ್ಪಿಕೊಂಡು ಸೇಡು ತೀರಿಸಬೇಡ.",
        "माफ़ी स्वीकार करो और बदले की बात छोड़ दो।",
      ),
      "mock": (
        "Make fun of the person in front of others.",
        "ಎಲ್ಲರ ಮುಂದೆ ಆ ವ್ಯಕ್ತಿಯನ್ನು ಹಾಸ್ಯ ಮಾಡು.",
        "सबके सामने उस व्यक्ति का मज़ाक उड़ाओ।",
      ),
      "rumor": (
        "Tell an unkind story about the person.",
        "ಆ ವ್ಯಕ್ತಿಯ ಬಗ್ಗೆ ಕೆಟ್ಟ ಕಥೆ ಹೇಳು.",
        "उस व्यक्ति के बारे में बुरी बात फैलाओ।",
      ),
    },
    "forgive",
    type: QuizQuestionType.value,
  ),
  chronology(
    "The Weaver’s Elderly Woman; Forgiving Subandhu; The Wanderings of Chanakya Rishi",
    "25, 35, 37",
    (
      "Chanakya learned from the woman, later freed Subandhu, and as a muni meditated by the river.",
      "ಚಾಣಕ್ಯನು ಹಿರಿಯ ಮಹಿಳೆಯಿಂದ ಕಲಿತನು, ಬಳಿಕ ಸುಬಂಧುವನ್ನು ಬಿಡುಗಡೆ ಮಾಡಿದನು ಮತ್ತು ಮುನಿಯಾದ ಮೇಲೆ ನದಿಯ ಬಳಿ ಧ್ಯಾನ ಮಾಡಿದನು.",
      "चाणक्य ने बुज़ुर्ग महिला से सीखा, बाद में सुबंधु को छोड़ा और मुनि बनकर नदी किनारे ध्यान किया।",
    ),
    {
      "bowl": (
        "The woman serves hot ambali.",
        "ಹಿರಿಯ ಮಹಿಳೆ ಬಿಸಿ ಅಂಬಲಿ ಬಡಿಸುತ್ತಾಳೆ.",
        "महिला गरम अंबली परोसती हैं।",
      ),
      "release": (
        "Chanakya releases Subandhu.",
        "ಚಾಣಕ್ಯನು ಸುಬಂಧುವನ್ನು ಬಿಡುಗಡೆ ಮಾಡುತ್ತಾನೆ.",
        "चाणक्य सुबंधु को छुड़ाते हैं।",
      ),
      "meditation": (
        "Chanakya Rishi meditates by the river.",
        "ಚಾಣಕ್ಯ ಋಷಿ ನದಿಯ ಬಳಿ ಧ್ಯಾನ ಮಾಡುತ್ತಾರೆ.",
        "चाणक्य ऋषि नदी किनारे ध्यान करते हैं।",
      ),
    },
    {
      "bowl": "assets/stories/chanakya_muni/story/page_25.jpg",
      "release": "assets/stories/chanakya_muni/story/page_35.jpg",
      "meditation": "assets/stories/chanakya_muni/story/page_37.jpg",
    },
  ),
  matching(
    "Crowning Chandrabhukta; The Weaver’s Elderly Woman; Forgiving Subandhu",
    "25, 30, 35",
    matchPeople,
    (
      "The woman offered food, Chandrabhukta became king, and Chanakya forgave Subandhu.",
      "ಹಿರಿಯ ಮಹಿಳೆ ಊಟ ಕೊಟ್ಟಳು, ಚಂದ್ರಭುಕ್ತ ರಾಜನಾದನು ಮತ್ತು ಚಾಣಕ್ಯನು ಸುಬಂಧುವನ್ನು ಕ್ಷಮಿಸಿದನು.",
      "महिला ने भोजन दिया, चंद्रभुक्त राजा बने और चाणक्य ने सुबंधु को क्षमा किया।",
    ),
    {
      "woman": ("The elderly woman", "ಹಿರಿಯ ಮಹಿಳೆ", "बुज़ुर्ग महिला"),
      "student": ("Chandrabhukta", "ಚಂದ್ರಭುಕ್ತ", "चंद्रभुक्त"),
      "chanakya": ("Chanakya", "ಚಾಣಕ್ಯ", "चाणक्य"),
    },
    {
      "food": ("Served hot ambali", "ಬಿಸಿ ಅಂಬಲಿ ಬಡಿಸಿದಳು", "गरम अंबली परोसी"),
      "king": (
        "Became king after Mahapadma fell",
        "ಮಹಾಪದ್ಮನ ಪತನದ ಬಳಿಕ ರಾಜನಾದನು",
        "महापद्म के पतन के बाद राजा बने",
      ),
      "forgive": (
        "Forgave Subandhu",
        "ಸುಬಂಧುವನ್ನು ಕ್ಷಮಿಸಿದನು",
        "सुबंधु को क्षमा किया",
      ),
    },
    {"woman": "food", "student": "king", "chanakya": "forgive"},
  ),
];

final vidyucchoraReview = <ReviewQuizQuestion>[
  choice(
    "challenge",
    "A Reckless Challenge; Different Paths",
    "02–03",
    (
      "Why did Vidyucchora set out to steal in the city Yamadanda protected?",
      "ಯಮದಂಡ ಕಾಪಾಡುತ್ತಿದ್ದ ನಗರದಲ್ಲಿ ವಿದ್ಯುಚ್ಚೋರನು ಕಳ್ಳತನಕ್ಕೆ ಏಕೆ ಹೊರಟನು?",
      "विद्युच्चोर ने यमदंड की रक्षा वाले नगर में चोरी करने का निश्चय क्यों किया?",
    ),
    (
      "He acted on the reckless challenge the friends made when they were younger.",
      "ಚಿಕ್ಕವರಿದ್ದಾಗ ಸ್ನೇಹಿತರ ನಡುವೆ ನಡೆದ ದುಡುಕಿನ ಸವಾಲನ್ನು ಅವನು ನೆರವೇರಿಸಲು ಹೊರಟನು.",
      "वह बचपन में दोस्तों के बीच लगी नासमझ चुनौती पूरी करने निकला।",
    ),
    {
      "challenge": (
        "He wanted to carry out their old challenge.",
        "ಅವನು ಅವರ ಹಳೆಯ ಸವಾಲನ್ನು ನೆರವೇರಿಸಲು ಬಯಸಿದನು.",
        "वह उनकी पुरानी चुनौती पूरी करना चाहता था।",
      ),
      "hunger": (
        "He had no food to eat.",
        "ಅವನಿಗೆ ತಿನ್ನಲು ಆಹಾರ ಇರಲಿಲ್ಲ.",
        "उसके पास खाने को कुछ नहीं था।",
      ),
      "order": (
        "The king ordered him to do it.",
        "ರಾಜನು ಅದನ್ನು ಮಾಡಲು ಆಜ್ಞೆ ನೀಡಿದನು.",
        "राजा ने उसे ऐसा करने का आदेश दिया।",
      ),
    },
    "challenge",
  ),
  choice(
    "teaching",
    "Shivaguptacharya’s Teaching",
    "11 lower",
    (
      "Whose teaching did Vidyucchora remember on the bitterly cold night?",
      "ಕೊರೆಯುವ ಚಳಿಯ ರಾತ್ರಿ ವಿದ್ಯುಚ್ಚೋರನಿಗೆ ಯಾರ ಉಪದೇಶ ನೆನಪಾಯಿತು?",
      "कड़ाके की ठंड वाली रात विद्युच्चोर को किसकी शिक्षा याद आई?",
    ),
    (
      "He remembered learning from Shivaguptacharya at Sahasrakuta.",
      "ಸಹಸ್ರಕೂಟದಲ್ಲಿ ಶಿವಗುಪ್ತಾಚಾರ್ಯರಿಂದ ಕೇಳಿದ ಉಪದೇಶ ಅವನಿಗೆ ನೆನಪಾಯಿತು.",
      "उसे सहस्रकूट में शिवगुप्ताचार्य से मिली शिक्षा याद आई।",
    ),
    {
      "teacher": (
        "Shivaguptacharya’s",
        "ಶಿವಗುಪ್ತಾಚಾರ್ಯರದು",
        "शिवगुप्ताचार्य की",
      ),
      "friend": ("Yamadanda’s", "ಯಮದಂಡನದು", "यमदंड की"),
      "ruler": ("King Vamaratha’s", "ವಾಮರಥ ರಾಜನದು", "राजा वामरथ की"),
    },
    "teacher",
    type: QuizQuestionType.comicScene,
    scene: "assets/stories/vidyucchora/story/page_11.jpg",
    sceneLabel: (
      "A seated boy listens to a muni in a temple.",
      "ದೇವಾಲಯದಲ್ಲಿ ಕುಳಿತ ಹುಡುಗನು ಮುನಿಗಳ ಮಾತು ಕೇಳುತ್ತಾನೆ.",
      "मंदिर में बैठा एक बालक मुनि की बात सुन रहा है।",
    ),
  ),
  statement(
    "returns",
    "The Cave Opens",
    "14",
    (
      "People got their belongings back when the cave was opened.",
      "ಗುಹೆ ತೆರೆದಾಗ ಜನರಿಗೆ ತಮ್ಮ ವಸ್ತುಗಳು ಮರಳಿದವು.",
      "गुफा खुलने पर लोगों को अपना सामान वापस मिला।",
    ),
    (
      "The stolen things were recognized and returned, including the king’s necklace.",
      "ರಾಜನ ಹಾರ ಸೇರಿದಂತೆ ಕದ್ದ ವಸ್ತುಗಳನ್ನು ಗುರುತಿಸಿ ಹಿಂದಿರುಗಿಸಲಾಯಿತು.",
      "राजा के हार समेत चोरी का सामान पहचानकर लौटाया गया।",
    ),
    true,
  ),
  choice(
    "clue",
    "A Clue on the Seventh Day",
    "09 lower",
    (
      "What made Yamadanda look more closely at the disguised man?",
      "ವೇಷ ಬದಲಿಸಿದ್ದ ವ್ಯಕ್ತಿಯನ್ನು ಯಮದಂಡನು ಹೆಚ್ಚು ಗಮನಿಸಲು ಕಾರಣವೇನು?",
      "यमदंड ने वेश बदले हुए व्यक्ति को ध्यान से क्यों देखा?",
    ),
    (
      "The man looked weak but crossed the muddy ditch with surprising ease.",
      "ಅವನು ದುರ್ಬಲನಂತೆ ಕಂಡರೂ ಕೆಸರಿನ ಕಂದಕವನ್ನು ಸುಲಭವಾಗಿ ದಾಟಿದನು.",
      "वह कमज़ोर दिखता था, फिर भी कीचड़ भरी खाई आसानी से पार कर गया।",
    ),
    {
      "ditch": (
        "He crossed a muddy ditch easily.",
        "ಅವನು ಕೆಸರಿನ ಕಂದಕವನ್ನು ಸುಲಭವಾಗಿ ದಾಟಿದನು.",
        "उसने कीचड़ भरी खाई आसानी से पार कर ली।",
      ),
      "crown": (
        "He wore the king’s crown.",
        "ಅವನು ರಾಜನ ಕಿರೀಟ ಧರಿಸಿದ್ದನು.",
        "उसने राजा का मुकुट पहना था।",
      ),
      "call": (
        "He called out Yamadanda’s name.",
        "ಅವನು ಯಮದಂಡನ ಹೆಸರನ್ನು ಕೂಗಿದನು.",
        "उसने यमदंड का नाम पुकारा।",
      ),
    },
    "ditch",
  ),
  choice(
    "confession",
    "Truth to Save His Friend",
    "13",
    (
      "Why did Vidyucchora admit taking the necklace?",
      "ಹಾರವನ್ನು ತಾನೇ ತೆಗೆದುಕೊಂಡೆ ಎಂದು ವಿದ್ಯುಚ್ಚೋರನು ಏಕೆ ಒಪ್ಪಿಕೊಂಡನು?",
      "विद्युच्चोर ने हार चुराने की बात क्यों मानी?",
    ),
    (
      "He spoke the truth so that Yamadanda would not suffer for his wrongdoing.",
      "ತನ್ನ ತಪ್ಪಿಗೆ ಯಮದಂಡನು ಕಷ್ಟ ಅನುಭವಿಸಬಾರದೆಂದು ಅವನು ಸತ್ಯ ಹೇಳಿದನು.",
      "उसने सच बताया ताकि उसकी गलती की सज़ा यमदंड को न मिले।",
    ),
    {
      "friend": (
        "To protect Yamadanda from blame",
        "ಯಮದಂಡನ ಮೇಲೆ ತಪ್ಪು ಹೊರಿಸುವುದನ್ನು ತಪ್ಪಿಸಲು",
        "यमदंड को दोष से बचाने के लिए",
      ),
      "reward": (
        "To earn a reward for the necklace",
        "ಹಾರಕ್ಕಾಗಿ ಬಹುಮಾನ ಪಡೆಯಲು",
        "हार का इनाम पाने के लिए",
      ),
      "claim": (
        "To keep the necklace for himself",
        "ಹಾರವನ್ನು ತನ್ನಲ್ಲೇ ಇಟ್ಟುಕೊಳ್ಳಲು",
        "हार अपने पास रखने के लिए",
      ),
    },
    "friend",
  ),
  choice(
    "repair",
    "Truth to Save His Friend; The Cave Opens; Moral",
    "13–14, 20",
    (
      "You took something that belongs to a friend. What follows the story’s lesson?",
      "ಸ್ನೇಹಿತರ ವಸ್ತುವನ್ನು ನೀನು ತೆಗೆದುಕೊಂಡೆ. ಕಥೆಯ ಪಾಠಕ್ಕೆ ಯಾವ ನಡೆ ಹೊಂದುತ್ತದೆ?",
      "तुमने अपने दोस्त की कोई चीज़ ले ली। कहानी की सीख के अनुसार क्या करोगे?",
    ),
    (
      "Vidyucchora admitted what he took and returned it. You can tell the truth and return the item, too.",
      "ವಿದ್ಯುಚ್ಚೋರನು ತೆಗೆದುಕೊಂಡಿದ್ದನ್ನು ಒಪ್ಪಿ ಹಿಂದಿರುಗಿಸಿದನು. ನೀನೂ ಸತ್ಯ ಹೇಳಿ ವಸ್ತುವನ್ನು ಹಿಂದಿರುಗಿಸಬಹುದು.",
      "विद्युच्चोर ने अपनी गलती मानी और चीज़ लौटा दी। तुम भी सच बताकर चीज़ वापस कर सकते हो।",
    ),
    {
      "return": (
        "Tell the truth and give it back.",
        "ಸತ್ಯ ಹೇಳಿ ವಸ್ತುವನ್ನು ಹಿಂದಿರುಗಿಸು.",
        "सच बताओ और चीज़ लौटा दो।",
      ),
      "hide": (
        "Hide it and say you know nothing.",
        "ಅದನ್ನು ಬಚ್ಚಿಟ್ಟು ಏನೂ ಗೊತ್ತಿಲ್ಲ ಎಂದು ಹೇಳು.",
        "उसे छिपा दो और कहो कि तुम्हें कुछ पता नहीं।",
      ),
      "blame": (
        "Say someone else took it.",
        "ಬೇರೆಯವರು ತೆಗೆದುಕೊಂಡರು ಎಂದು ಹೇಳು.",
        "कहो कि किसी और ने लिया।",
      ),
    },
    "return",
    type: QuizQuestionType.value,
  ),
  chronology(
    "The Daytime Disguise; Truth to Save His Friend; Vidyucchora Becomes a Muni",
    "05, 13, 17",
    (
      "The disguise came first. Later he admitted the theft, and after returning home he became a muni.",
      "ಮೊದಲು ವೇಷ ಬದಲಿಸಿದನು. ನಂತರ ಕಳ್ಳತನವನ್ನು ಒಪ್ಪಿಕೊಂಡನು. ಊರಿಗೆ ಮರಳಿದ ಬಳಿಕ ಮುನಿಯಾದನು.",
      "पहले उसने वेश बदला। फिर चोरी मानी, और घर लौटने के बाद मुनि बना।",
    ),
    {
      "disguise": (
        "Vidyucchora puts on a disguise.",
        "ವಿದ್ಯುಚ್ಚೋರನು ವೇಷ ಬದಲಿಸುತ್ತಾನೆ.",
        "विद्युच्चोर वेश बदलता है।",
      ),
      "truth": (
        "He admits the theft at court.",
        "ಅವನು ರಾಜಸಭೆಯಲ್ಲಿ ಕಳ್ಳತನ ಒಪ್ಪಿಕೊಳ್ಳುತ್ತಾನೆ.",
        "वह दरबार में चोरी मानता है।",
      ),
      "muni": (
        "He takes Jain initiation.",
        "ಅವನು ಜೈನ ದೀಕ್ಷೆ ಪಡೆಯುತ್ತಾನೆ.",
        "वह जैन दीक्षा लेता है।",
      ),
    },
    {
      "disguise": "assets/stories/vidyucchora/comic/page_05.jpg",
      "truth": "assets/stories/vidyucchora/comic/page_13.jpg",
      "muni": "assets/stories/vidyucchora/comic/page_17.jpg",
    },
  ),
  matching(
    "A Clue on the Seventh Day; Shivaguptacharya’s Teaching; The Cave Opens",
    "09, 11, 14",
    matchPeople,
    (
      "Yamadanda noticed the clue, Shivaguptacharya gave the teaching, and Vidyucchora returned the necklace.",
      "ಯಮದಂಡನು ಸುಳಿವನ್ನು ಗಮನಿಸಿದನು, ಶಿವಗುಪ್ತಾಚಾರ್ಯರು ಉಪದೇಶಿಸಿದರು ಮತ್ತು ವಿದ್ಯುಚ್ಚೋರನು ಹಾರವನ್ನು ಹಿಂದಿರುಗಿಸಿದನು.",
      "यमदंड ने सुराग देखा, शिवगुप्ताचार्य ने शिक्षा दी और विद्युच्चोर ने हार लौटा दिया।",
    ),
    {
      "guard": ("Yamadanda", "ಯಮದಂಡ", "यमदंड"),
      "teacher": ("Shivaguptacharya", "ಶಿವಗುಪ್ತಾಚಾರ್ಯ", "शिवगुप्ताचार्य"),
      "vidyu": ("Vidyucchora", "ವಿದ್ಯುಚ್ಚೋರ", "विद्युच्चोर"),
    },
    {
      "clue": (
        "Noticed the man crossing the ditch",
        "ಕಂದಕ ದಾಟುತ್ತಿದ್ದವನನ್ನು ಗಮನಿಸಿದನು",
        "खाई पार करते व्यक्ति को देखा",
      ),
      "teach": (
        "Taught at Sahasrakuta",
        "ಸಹಸ್ರಕೂಟದಲ್ಲಿ ಉಪದೇಶಿಸಿದರು",
        "सहस्रकूट में शिक्षा दी",
      ),
      "return": (
        "Returned the necklace",
        "ಹಾರವನ್ನು ಹಿಂದಿರುಗಿಸಿದನು",
        "हार लौटा दिया",
      ),
    },
    {"guard": "clue", "teacher": "teach", "vidyu": "return"},
  ),
];
