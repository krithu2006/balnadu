typedef ForestCopy = (String, String, String);

String forestText(ForestCopy copy, String language) => switch (language) {
  'kn' => copy.$2,
  'hi' => copy.$3,
  _ => copy.$1,
};

enum ForestApproval { ownerReviewPending }

const digambaraEdition = 'https://www.vidyasagar.net/24-tirthankar/';

class Lanchhana {
  const Lanchhana(
    this.id,
    this.order,
    this.name,
    this.emblem,
    this.observation,
  );

  final String id;
  final int order;
  final ForestCopy name;
  final ForestCopy emblem;
  final ForestCopy observation;
  ForestApproval get approval => ForestApproval.ownerReviewPending;
  String get source => digambaraEdition;
  String get illustration => 'assets/adventure/lanchhana/$id.webp';
}

const forestCatalog =
    <Lanchhana>[
      Lanchhana(
        "adinatha",
        1,
        ("Rishabhanatha (Adinatha)", "ಋಷಭನಾಥರು (ಆದಿನಾಥರು)", "ऋषभनाथ (आदिनाथ)"),
        ("Bull", "ಎತ್ತು", "बैल"),
        (
          "Look for the hump and horns.",
          "ಗೂನು ಮತ್ತು ಕೊಂಬುಗಳನ್ನು ಗಮನಿಸಿ.",
          "कूबड़ और सींग देखिए।",
        ),
      ),
      Lanchhana(
        "ajitanatha",
        2,
        ("Ajitanatha", "ಅಜಿತನಾಥರು", "अजितनाथ"),
        ("Elephant", "ಆನೆ", "हाथी"),
        (
          "The long trunk makes this emblem easy to recognize.",
          "ಉದ್ದ ಸೊಂಡಿಲಿನಿಂದ ಈ ಲಾಂಛನವನ್ನು ಗುರುತಿಸಬಹುದು.",
          "लंबी सूँड़ से इस लांछन को पहचानिए।",
        ),
      ),
      Lanchhana(
        "sambhavanatha",
        3,
        ("Sambhavanatha", "ಸಂಭವನಾಥರು", "संभवनाथ"),
        ("Horse", "ಕುದುರೆ", "घोड़ा"),
        (
          "Notice the mane and hooves.",
          "ಕೇಸರ ಮತ್ತು ಗೊರಸುಗಳನ್ನು ಗಮನಿಸಿ.",
          "अयाल और खुर देखिए।",
        ),
      ),
      Lanchhana(
        "abhinandana",
        4,
        ("Abhinandananatha", "ಅಭಿನಂದನನಾಥರು", "अभिनंदननाथ"),
        ("Monkey", "ಕೋತಿ", "बंदर"),
        (
          "Look for the curved tail and grasping hands.",
          "ಬಾಗಿದ ಬಾಲ ಮತ್ತು ಹಿಡಿಯುವ ಕೈಗಳನ್ನು ಗಮನಿಸಿ.",
          "मुड़ी पूँछ और पकड़ने वाले हाथ देखिए।",
        ),
      ),
      Lanchhana(
        "sumatinatha",
        5,
        ("Sumatinatha", "ಸುಮತಿನಾಥ", "सुमतिनाथ"),
        ("Chakva (ruddy shelduck)", "ಚಕ್ರವಾಕ ಪಕ್ಷಿ", "चकवा (चक्रवाक)"),
        (
          "The chakva has a pale head and an orange-brown body.",
          "ಚಕ್ರವಾಕದ ತಲೆ ತಿಳಿ ಬಣ್ಣದಲ್ಲಿದ್ದು, ಮೈ ಕಿತ್ತಳೆ-ಕಂದು ಬಣ್ಣದಲ್ಲಿರುತ್ತದೆ.",
          "चकवे का सिर हल्का और शरीर नारंगी-भूरा होता है।",
        ),
      ),
      Lanchhana(
        "padmaprabha",
        6,
        ("Padmaprabha", "ಪದ್ಮಪ್ರಭ", "पद्मप्रभ"),
        ("Red lotus", "ಕೆಂಪು ಕಮಲ", "लाल कमल"),
        (
          "Notice the upright petals of the red lotus.",
          "ಕೆಂಪು ಕಮಲದ ಮೇಲ್ಮುಖ ದಳಗಳನ್ನು ಗಮನಿಸಿ.",
          "लाल कमल की ऊपर उठी पंखुड़ियाँ देखिए।",
        ),
      ),
      Lanchhana(
        "suparshvanatha",
        7,
        ("Suparshvanatha", "ಸುಪಾರ್ಶ್ವನಾಥರು", "सुपार्श्वनाथ"),
        ("Jain swastika", "ಜೈನ ಸ್ವಸ್ತಿಕ", "जैन स्वस्तिक"),
        (
          "Notice the four evenly bent arms of the sacred Jain Swastika.",
          "ಪವಿತ್ರ ಜೈನ ಸ್ವಸ್ತಿಕದ ನಾಲ್ಕು ಸಮವಾಗಿ ಬಾಗಿದ ಭುಜಗಳನ್ನು ಗಮನಿಸಿ.",
          "पवित्र जैन स्वस्तिक की चारों बराबर मुड़ी हुई भुजाएँ देखिए।",
        ),
      ),
      Lanchhana(
        "chandraprabha",
        8,
        ("Chandraprabha", "ಚಂದ್ರಪ್ರಭ", "चंद्रप्रभ"),
        ("Crescent moon", "ಚಂದ್ರಕಲೆ", "अर्धचंद्र"),
        (
          "The moon is shown as a curved crescent.",
          "ಚಂದ್ರನನ್ನು ಬಾಗಿದ ಕಲೆಯ ರೂಪದಲ್ಲಿ ತೋರಿಸಲಾಗಿದೆ.",
          "चंद्रमा यहाँ पतली, मुड़ी हुई कला के रूप में दिखता है।",
        ),
      ),
      Lanchhana(
        "pushpadanta",
        9,
        (
          "Pushpadanta (Suvidhinatha)",
          "ಪುಷ್ಪದಂತ (ಸುವಿಧಿನಾಥ)",
          "पुष्पदंत (सुविधिनाथ)",
        ),
        ("Crocodile", "ಮೊಸಳೆ", "मगरमच्छ"),
        (
          "Look for the long jaws and low body.",
          "ಉದ್ದ ದವಡೆ ಮತ್ತು ನೆಲಕ್ಕೆ ಹತ್ತಿರದ ಮೈಯನ್ನು ಗಮನಿಸಿ.",
          "लंबे जबड़े और ज़मीन के पास झुका शरीर देखिए।",
        ),
      ),
      Lanchhana(
        "shitalanatha",
        10,
        ("Shitalanatha", "ಶೀತಲನಾಥ", "शीतलनाथ"),
        ("Kalpavriksha (wish-bearing tree)", "ಕಲ್ಪವೃಕ್ಷ", "कल्पवृक्ष"),
        (
          "The tree has a broad crown and spreading branches.",
          "ಕಲ್ಪವೃಕ್ಷದ ಕೊಂಬೆಗಳು ಹರಡಿ ವಿಶಾಲವಾದ ಚಪ್ಪರದಂತಿವೆ.",
          "कल्पवृक्ष की शाखाएँ फैलकर घनी छतरी बनाती हैं।",
        ),
      ),
      Lanchhana(
        "shreyansanatha",
        11,
        ("Shreyansanatha", "ಶ್ರೇಯಾಂಸನಾಥ", "श्रेयांसनाथ"),
        ("Rhinoceros", "ಘೇಂಡಾಮೃಗ", "गैंडा"),
        (
          "Notice the horn on the nose and folds of skin.",
          "ಮೂಗಿನ ಮೇಲಿನ ಕೊಂಬು ಮತ್ತು ಚರ್ಮದ ಮಡಿಕೆಗಳನ್ನು ಗಮನಿಸಿ.",
          "नाक पर सींग और खाल की सिलवटें देखिए।",
        ),
      ),
      Lanchhana(
        "vasupujya",
        12,
        ("Vasupujya", "ವಾಸುಪೂಜ್ಯ", "वासुपूज्य"),
        ("Water buffalo", "ಎಮ್ಮೆ", "भैंसा"),
        (
          "The broad, sweeping horns distinguish this buffalo.",
          "ಅಗಲವಾಗಿ ಬಾಗಿದ ಕೊಂಬುಗಳು ಎಮ್ಮೆಯ ಗುರುತು.",
          "चौड़े, बाहर की ओर मुड़े सींग भैंसे की पहचान हैं।",
        ),
      ),
      Lanchhana(
        "vimalanatha",
        13,
        ("Vimalanatha", "ವಿಮಲನಾಥ", "विमलनाथ"),
        ("Wild boar", "ಕಾಡು ಹಂದಿ", "जंगली सूअर"),
        (
          "Notice the long snout and the tusks near its mouth.",
          "ಉದ್ದ ಮೂತಿ ಮತ್ತು ಬಾಯಿಯ ಬಳಿಯ ಕೋರೆಹಲ್ಲುಗಳನ್ನು ಗಮನಿಸಿ.",
          "लंबी थूथन और मुँह के पास निकले नुकीले दाँत देखिए।",
        ),
      ),
      Lanchhana(
        "anantanatha",
        14,
        ("Anantanatha", "ಅನಂತನಾಥ", "अनंतनाथ"),
        ("Porcupine", "ಮುಳ್ಳುಹಂದಿ", "सेही (साही)"),
        (
          "Long, stiff quills distinguish the porcupine.",
          "ಉದ್ದವಾದ ಗಟ್ಟಿ ಮುಳ್ಳುಗಳು ಮುಳ್ಳುಹಂದಿಯ ಗುರುತು.",
          "लंबे, कड़े काँटे साही की पहचान हैं।",
        ),
      ),
      Lanchhana(
        "dharmanatha",
        15,
        ("Dharmanatha", "ಧರ್ಮನಾಥರು", "धर्मनाथ"),
        ("Vajra staff", "ವಜ್ರದಂಡ", "वज्रदंड"),
        (
          "The vajra-danda has a ringed central shaft and symmetrical diamond-shaped ends.",
          "ವಜ್ರದಂಡಕ್ಕೆ ಉಂಗುರಗಳಿರುವ ಮಧ್ಯದ ಹಿಡಿ ಮತ್ತು ಎರಡೂ ಕಡೆ ಸಮರೂಪದ ತುದಿಗಳಿವೆ.",
          "वज्रदंड की बीच की छड़ छल्लेदार है और दोनों सिरे एक-से हीराकार हैं।",
        ),
      ),
      Lanchhana(
        "shantinatha",
        16,
        ("Shantinatha", "ಶಾಂತಿನಾಥ", "शांतिनाथ"),
        ("Deer", "ಜಿಂಕೆ", "हिरण"),
        (
          "Notice the slender legs and branching antlers.",
          "ತೆಳುವಾದ ಕಾಲುಗಳು ಮತ್ತು ಕವಲೊಡೆದ ಕೊಂಬುಗಳನ್ನು ಗಮನಿಸಿ.",
          "पतले पैर और शाखाओं जैसे सींग देखिए।",
        ),
      ),
      Lanchhana(
        "kunthunatha",
        17,
        ("Kunthunatha", "ಕುಂಥುನಾಥ", "कुंथुनाथ"),
        ("Goat", "ಮೇಕೆ", "बकरा"),
        (
          "Look for the small beard and backward-curving horns.",
          "ಚಿಕ್ಕ ಗಡ್ಡ ಮತ್ತು ಹಿಂದಕ್ಕೆ ಬಾಗಿದ ಕೊಂಬುಗಳನ್ನು ಗಮನಿಸಿ.",
          "छोटी दाढ़ी और पीछे मुड़े सींग देखिए।",
        ),
      ),
      Lanchhana(
        "aranatha",
        18,
        ("Aranatha", "ಅರನಾಥ", "अरनाथ"),
        ("Fish", "ಮೀನು", "मछली"),
        (
          "Fins and a tail give the fish its familiar shape.",
          "ಈಜುರೆಕ್ಕೆಗಳು ಮತ್ತು ಬಾಲದಿಂದ ಮೀನನ್ನು ಗುರುತಿಸಬಹುದು.",
          "पंख और पूँछ से मछली का आकार पहचानिए।",
        ),
      ),
      Lanchhana(
        "mallinatha",
        19,
        ("Mallinatha", "ಮಲ್ಲಿನಾಥ", "मल्लिनाथ"),
        ("Water pot (kalasha)", "ಕಲಶ", "कलश"),
        (
          "The vessel has a rounded body and narrow neck.",
          "ಕಲಶಕ್ಕೆ ದುಂಡಾದ ಮೈ ಮತ್ತು ಕಿರಿದಾದ ಕತ್ತು ಇರುತ್ತದೆ.",
          "कलश का पेट गोल और गला सँकरा होता है।",
        ),
      ),
      Lanchhana(
        "munisuvrata",
        20,
        ("Munisuvrata", "ಮುನಿಸುವ್ರತ", "मुनिसुव्रत"),
        ("Tortoise", "ಆಮೆ", "कछुआ"),
        (
          "The high rounded shell distinguishes the tortoise.",
          "ಎತ್ತರದ ದುಂಡಾದ ಚಿಪ್ಪಿನಿಂದ ಆಮೆಯನ್ನು ಗುರುತಿಸಬಹುದು.",
          "ऊँचा, गोल कवच कछुए की पहचान है।",
        ),
      ),
      Lanchhana(
        "naminatha",
        21,
        ("Naminatha", "ನಮಿನಾಥ", "नमिनाथ"),
        ("Blue lotus", "ನೀಲಿ ಕಮಲ", "नीला कमल"),
        (
          "Notice the pointed blue petals fanning out above the water.",
          "ನೀರಿನ ಮೇಲೆ ಹರಡಿರುವ ಮೊನಚಾದ ನೀಲಿ ದಳಗಳನ್ನು ಗಮನಿಸಿ.",
          "पानी के ऊपर फैली नीली, नुकीली पंखुड़ियाँ देखिए।",
        ),
      ),
      Lanchhana(
        "neminatha",
        22,
        ("Neminatha", "ನೇಮಿನಾಥ", "नेमिनाथ"),
        ("Conch shell", "ಶಂಖ", "शंख"),
        (
          "Look for the spiral tip and the wider opening.",
          "ಸುರುಳಿಯ ತುದಿ ಮತ್ತು ಅಗಲವಾದ ಬಾಯಿಯನ್ನು ಗಮನಿಸಿ.",
          "घुमावदार सिरा और चौड़ा मुख देखिए।",
        ),
      ),
      Lanchhana(
        "parshvanatha",
        23,
        ("Parshvanatha", "ಪಾರ್ಶ್ವನಾಥ", "पार्श्वनाथ"),
        ("Snake", "ಹಾವು", "सर्प"),
        (
          "The long coiled body identifies the snake.",
          "ಸುರುಳಿಯಾಗಿ ಸುತ್ತಿದ ಉದ್ದ ಮೈ ಹಾವಿನ ಗುರುತು.",
          "कुंडली जैसा लिपटा लंबा शरीर सर्प की पहचान है।",
        ),
      ),
      Lanchhana(
        "mahavira",
        24,
        ("Mahavira (Vardhamana)", "ಮಹಾವೀರ (ವರ್ಧಮಾನ)", "महावीर (वर्धमान)"),
        ("Lion", "ಸಿಂಹ", "सिंह"),
        (
          "Look for the mane framing the face.",
          "ಮುಖದ ಸುತ್ತಲಿನ ಕೇಸರವನ್ನು ಗಮನಿಸಿ.",
          "चेहरे के चारों ओर अयाल देखिए।",
        ),
      ),
    ];
