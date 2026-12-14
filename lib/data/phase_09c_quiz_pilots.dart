import '../models/interactive_quiz.dart';
import 'review_quiz_question.dart';

// Adapted from the Bhaktamara integration review draft.
final bhaktamaraDraft = <ReviewQuizQuestion>[
  choice(
    "namamala",
    "Dhananjaya Mahakavi",
    "02 upper and 01 lower",
    (
      "Who wrote the Namamala?",
      "ನಾಮಮಾಲೆಯನ್ನು ರಚಿಸಿದವರು ಯಾರು?",
      "नाममाला किसने लिखी?",
    ),
    (
      "Dhananjaya wrote it to teach children.",
      "ಧನಂಜಯರು ಮಕ್ಕಳಿಗೆ ಕಲಿಸಲು ರಚಿಸಿದರು.",
      "धनंजय ने इसे बच्चों को पढ़ाने के लिए लिखा।",
    ),
    {
      "kalidasa": ("Kalidasa", "ಕಾಳಿದಾಸ", "कालिदास"),
      "dhananjaya": ("Dhananjaya", "ಧನಂಜಯ", "धनंजय"),
      "sudatta": ("Sudatta", "ಸುದತ್ತ", "सुदत्त"),
    },
    "dhananjaya",
  ),
  choice(
    "eq",
    "Forty-eight locks",
    null,
    (
      "What did the Acharya maintain in prison?",
      "ಬಂಧನದಲ್ಲಿದ್ದಾಗ ಆಚಾರ್ಯರು ಯಾವ ಗುಣವನ್ನು ಕಾಪಾಡಿದರು?",
      "आचार्य ने बंदी रहते हुए कौन-सा गुण बनाए रखा?",
    ),
    (
      "He remained even-minded in hardship.",
      "ಕಷ್ಟದಲ್ಲಿಯೂ ಸಮಭಾವ ಉಳಿಸಿಕೊಂಡರು.",
      "कष्ट में भी उन्होंने समभाव रखा।",
    ),
    {
      "equanimity": ("Equanimity", "ಸಮಭಾವ", "समभाव"),
      "envy": ("Envy", "ಅಸೂಯೆ", "ईर्ष्या"),
      "pride": ("Pride", "ಅಹಂಕಾರ", "अहंकार"),
    },
    "equanimity",
  ),
  choice(
    "adinatha",
    "The Bhaktamara Stotra",
    "04 upper",
    (
      "Whose qualities does the stotra praise?",
      "ಸ್ತೋತ್ರದಲ್ಲಿ ಯಾರ ಗುಣಗಳನ್ನು ಸ್ತುತಿಸಲಾಗಿದೆ?",
      "स्तोत्र में किसके गुणों की स्तुति है?",
    ),
    (
      "Shri Adinatha is the first Tirthankara.",
      "ಶ್ರೀ ಆದಿನಾಥರು ಪ್ರಥಮ ತೀರ್ಥಂಕರರು.",
      "श्री आदिनाथ प्रथम तीर्थंकर हैं।",
    ),
    {
      "bhoja": ("Bhoja", "ಭೋಜರಾಜ", "भोज"),
      "adinatha": ("Shri Adinatha", "ಶ್ರೀ ಆದಿನಾಥ", "श्री आदिनाथ"),
      "dhananjaya": ("Dhananjaya", "ಧನಂಜಯ", "धनंजय"),
    },
    "adinatha",
  ),
  choice(
    "ahimsa",
    "A lesson in ahimsa",
    "06 lower",
    (
      "What vow did Chakreshwari teach?",
      "ಚಕ್ರೇಶ್ವರಿ ಮಾತೆ ಯಾವ ವ್ರತವನ್ನು ಬೋಧಿಸಿದಳು?",
      "चक्रेश्वरी ने कौन-सा व्रत सिखाया?",
    ),
    (
      "She taught Kalika to refrain from harm.",
      "ಯಾರಿಗೂ ಹಾನಿ ಮಾಡದಿರಲು ಬೋಧಿಸಿದಳು.",
      "उन्होंने कालिका को हानि न पहुँचाने की शिक्षा दी।",
    ),
    {
      "ahimsa": ("Nonviolence", "ಅಹಿಂಸೆ", "अहिंसा"),
      "revenge": ("Revenge", "ಪ್ರತೀಕಾರ", "बदला"),
      "rivalry": ("Rivalry", "ಸ್ಪರ್ಧೆ", "होड़"),
    },
    "ahimsa",
  ),
  choice(
    "humility",
    "The moral",
    null,
    (
      "What should we cultivate when we have learning or power?",
      "ಕಥೆಯ ನೀತಿಯ ಪ್ರಕಾರ ವಿದ್ಯೆ ಮತ್ತು ಅಧಿಕಾರವಿದ್ದಾಗ ಏನು ಬೆಳೆಸಬೇಕು?",
      "विद्या या अधिकार मिलने पर कौन-सा गुण बढ़ाना चाहिए?",
    ),
    (
      "The moral asks us to practise humility.",
      "ಕಥೆಯ ನೀತಿ ವಿನಯವನ್ನು ಬೆಳೆಸಲು ಹೇಳುತ್ತದೆ.",
      "कथा की सीख विनम्रता बढ़ाने को कहती है।",
    ),
    {
      "pride": ("Pride", "ಅಹಂಕಾರ", "अहंकार"),
      "humility": ("Humility", "ವಿನಯ", "विनय"),
      "anger": ("Anger", "ಕೋಪ", "क्रोध"),
    },
    "humility",
    type: QuizQuestionType.value,
  ),
];

// Adapted from the Danthikumara integration review draft.
final danthikumaraDraft = <ReviewQuizQuestion>[
  choice(
    "unaware",
    "The forest catches fire",
    "01 lower",
    (
      "What did Darunavila fail to realize before lighting the fire?",
      "ಬೆಂಕಿ ಹಚ್ಚುವಾಗ ದಾರುಣವಿಲನಿಗೆ ಏನು ತಿಳಿದಿರಲಿಲ್ಲ?",
      "आग लगाने से पहले दारुणविल क्या नहीं जानता था?",
    ),
    (
      "He did not know Sudharma was there.",
      "ಸುಧರ್ಮ ಮುನಿಗಳು ಅಲ್ಲಿರುವುದು ಅವನಿಗೆ ಗೊತ್ತಿರಲಿಲ್ಲ.",
      "उसे नहीं पता था कि मुनि सुधर्म वहाँ थे।",
    ),
    {
      "rain": ("The rain had stopped", "ಮಳೆ ನಿಂತಿತ್ತು", "बारिश रुक गई थी"),
      "muni": (
        "The muni was in the forest",
        "ಮುನಿಗಳು ವನದಲ್ಲಿದ್ದರು",
        "मुनि वन में थे",
      ),
      "name": ("The forest’s name", "ವನದ ಹೆಸರು", "वन का नाम"),
    },
    "muni",
  ),
  choice(
    "achyuta",
    "Sudharma’s new birth",
    "02 upper",
    (
      "Where was Sudharma’s soul born after the fire?",
      "ಬೆಂಕಿಯ ನಂತರ ಸುಧರ್ಮರ ಜೀವ ಎಲ್ಲಿ ಜನ್ಮ ತಾಳಿತು?",
      "आग के बाद सुधर्म का जीव कहाँ जन्मा?",
    ),
    (
      "Achyuta was the next birth of Sudharma.",
      "ಅಚ್ಯುತದಲ್ಲಿ ಜನಿಸಿದ್ದು ಸುಧರ್ಮರ ಜೀವ.",
      "अच्युत स्वर्ग सुधर्म का अगला जन्म था।",
    ),
    {
      "elephant": (
        "As a forest elephant",
        "ವನದಲ್ಲಿ ಆನೆಯಾಗಿ",
        "वन के हाथी के रूप में",
      ),
      "prince": (
        "As a king’s son",
        "ರಾಜನ ಮಗನಾಗಿ",
        "एक राजा के पुत्र के रूप में",
      ),
      "achyuta": (
        "As a deity in Achyuta heaven",
        "ಅಚ್ಯುತ ಸ್ವರ್ಗದಲ್ಲಿ ದೇವನಾಗಿ",
        "अच्युत स्वर्ग में देव के रूप में",
      ),
    },
    "achyuta",
  ),
  choice(
    "remembers",
    "The elephant remembers",
    "04 lower and 05 upper",
    (
      "What made the elephant remember its previous birth?",
      "ಆನೆಗೆ ಹಿಂದಿನ ಜನ್ಮ ಯಾವಾಗ ನೆನಪಾಯಿತು?",
      "हाथी को अपना पिछला जन्म कब याद आया?",
    ),
    (
      "The posture brought back the elephant’s memory of what it had done.",
      "ದೇವನನ್ನು ಆ ಭಂಗಿಯಲ್ಲಿ ಕಂಡಾಗ ತನ್ನ ಹಿಂದಿನ ಕೃತ್ಯ ನೆನಪಾಯಿತು.",
      "देव की ध्यानमुद्रा देखकर हाथी को अपना पिछला काम याद आया।",
    ),
    {
      "fruit": ("Eating fruit", "ಹಣ್ಣು ತಿಂದಾಗ", "फल खाते समय"),
      "meditation": (
        "Seeing the deity sitting in meditation",
        "ದೇವನು ಧ್ಯಾನದಲ್ಲಿ ಕುಳಿತಿರುವುದನ್ನು ಕಂಡಾಗ",
        "देव को ध्यान करते देखकर",
      ),
      "rain": ("The rain", "ಮಳೆ ಬಂದಾಗ", "बारिश होने पर"),
    },
    "meditation",
    type: QuizQuestionType.comicScene,
    scene: 'assets/stories/danthikumara/story/06.jpg',
    sceneLabel: (
      'An elephant watches a seated deity in the forest.',
      'ಕಾಡಿನಲ್ಲಿ ಕುಳಿತ ದೇವನನ್ನು ಆನೆಯೊಂದು ನೋಡುತ್ತಿದೆ.',
      'वन में एक हाथी बैठे हुए देव को देख रहा है।',
    ),
  ),
  choice(
    "vows",
    "The elephant takes vows",
    "05 lower",
    (
      "What did the elephant do after hearing the deity’s teaching?",
      "ದೇವನ ಉಪದೇಶ ಕೇಳಿ ಆನೆ ಏನು ಮಾಡಿತು?",
      "देव की शिक्षा सुनकर हाथी ने क्या किया?",
    ),
    (
      "After repenting, the elephant listened and took vows.",
      "ಪಶ್ಚಾತ್ತಾಪದ ಬಳಿಕ ಆನೆ ಉಪದೇಶವನ್ನು ಕೇಳಿ ವ್ರತಗಳನ್ನು ಸ್ವೀಕರಿಸಿತು.",
      "पश्चात्ताप के बाद हाथी ने शिक्षा सुनी और व्रत लिए।",
    ),
    {
      "ran": ("Ran away", "ಓಡಿಹೋಯಿತು", "भाग गया"),
      "slept": ("Went to sleep", "ಮಲಗಿತು", "सो गया"),
      "vows": (
        "Took vows with right faith",
        "ಸಮ್ಯಗ್ದರ್ಶನದಿಂದ ವ್ರತಗಳನ್ನು ಸ್ವೀಕರಿಸಿತು",
        "सम्यग्दर्शन के साथ व्रत लिए",
      ),
    },
    "vows",
  ),
  choice(
    "remorse",
    "The moral",
    "Closing plaque",
    (
      "What does the story teach about harm caused by mistake?",
      "ತಿಳಿಯದೆ ಕೆಡುಕಾದಾಗ ಕಥೆಯ ನೀತಿ ಏನು?",
      "अनजाने में हानि होने पर कहानी क्या सिखाती है?",
    ),
    (
      "Sincere remorse can lead to good.",
      "ನಿಜವಾದ ಪಶ್ಚಾತ್ತಾಪ ಒಳಿತಿಗೆ ದಾರಿಯಾಗಬಹುದು.",
      "सच्चा पश्चात्ताप भलाई की ओर ले जा सकता है।\r",
    ),
    {
      "hide": ("Hide the mistake", "ತಪ್ಪನ್ನು ಮರೆಮಾಡು", "भूल छिपाओ"),
      "remorse": (
        "Feel sincere remorse",
        "ಮನಸ್ಸಿನಿಂದ ಪಶ್ಚಾತ್ತಾಪಪಡು",
        "सच्चे मन से पश्चात्ताप करो",
      ),
      "blame": (
        "Blame someone else",
        "ಬೇರೆಯವರನ್ನು ದೂಷಿಸು",
        "किसी और को दोष दो",
      ),
    },
    "remorse",
    type: QuizQuestionType.value,
  ),
];

// Adapted from the Maharakshasa integration review draft.
final maharakshasaDraft = <ReviewQuizQuestion>[
  choice(
    "question",
    "The king’s question",
    "02 lower",
    (
      "What did the king ask the muni?",
      "ರಾಜನು ಮುನಿಗಳಿಗೆ ಏನು ಕೇಳಿದನು?",
      "राजा ने मुनि से क्या पूछा?",
    ),
    (
      "He wanted to understand the deed behind his good fortune.",
      "ರಾಜನು ತನ್ನ ರಾಜ್ಯವೈಭವಕ್ಕೆ ಕಾರಣವಾದ ಪುಣ್ಯವನ್ನು ತಿಳಿಯಲು ಬಯಸಿದನು.",
      "वे अपने राजवैभव का कारण जानना चाहते थे।",
    ),
    {
      "lake": (
        "How deep is the lake?",
        "ಸರೋವರ ಎಷ್ಟು ಆಳ?",
        "सरोवर कितना गहरा है?",
      ),
      "merit": (
        "What merit brought me this royal splendour?",
        "ಯಾವ ಪುಣ್ಯದಿಂದ ರಾಜ್ಯವೈಭವ ಸಿಕ್ಕಿತು?",
        "किस पुण्य से मुझे राजवैभव मिला?",
      ),
      "garden": ("Where is the garden?", "ಉದ್ಯಾನ ಎಲ್ಲಿ?", "उद्यान कहाँ है?"),
    },
    "merit",
  ),
  choice(
    "rejoicing",
    "Rejoicing in Jina worship",
    "03 lower",
    (
      "What did he sincerely rejoice in at Paudanapura?",
      "ಪೌದನಪುರದಲ್ಲಿ ಅವನು ಯಾವ ಕೆಲಸಕ್ಕೆ ಅನುಮೋದನೆ ನೀಡಿದನು?",
      "पौदनपुर में उन्होंने किसकी अनुमोदना की?",
    ),
    (
      "Sincere joy in another’s devotion brought merit.",
      "ಅರಸನ ಜಿನಪೂಜೆಗೆ ಮನಸ್ಸಿನಿಂದ ಅನುಮೋದನೆ ನೀಡಿ ಪುಣ್ಯ ಗಳಿಸಿದನು.",
      "दूसरे की भक्ति की सच्ची अनुमोदना से पुण्य मिला।",
    ),
    {
      "trade": ("Trading", "ವ್ಯಾಪಾರಕ್ಕೆ", "व्यापार की"),
      "play": ("Playing in water", "ಜಲಕ್ರೀಡೆಗೆ", "जलक्रीड़ा की"),
      "worship": (
        "A king’s Jina worship",
        "ಅರಸನ ಜಿನಪೂಜೆಗೆ",
        "एक राजा की जिनपूजा की",
      ),
    },
    "worship",
  ),
  choice(
    "guardianship",
    "The yaksha and the forest fire",
    "04 upper",
    (
      "Whom did the yaksha protect in Pundarika forest?",
      "ಯಕ್ಷನು ಪುಂಡರೀಕವನದಲ್ಲಿ ಯಾರನ್ನು ಕಾಪಾಡಿದನು?",
      "यक्ष ने पुंडरीक वन में किसकी रक्षा की?",
    ),
    (
      "The yaksha ended the danger posed by the forest fire.",
      "ಕಾಡ್ಗಿಚ್ಚಿನಿಂದ ಮುನಿಸಂಘಕ್ಕೆ ಬಂದ ಅಪಾಯವನ್ನು ಯಕ್ಷನು ನಿವಾರಿಸಿದನು.",
      "यक्ष ने वन की आग से मुनिसंघ पर आया संकट दूर किया।",
    ),
    {
      "munis": ("A group of munis", "ಮುನಿಸಂಘವನ್ನು", "मुनिसंघ की"),
      "sons": ("His sons", "ತನ್ನ ಮಕ್ಕಳನ್ನು", "अपने पुत्रों की"),
      "guards": (
        "Palace guards",
        "ಅರಮನೆಯ ಕಾವಲುಗಾರರನ್ನು",
        "महल के पहरेदारों की",
      ),
    },
    "munis",
  ),
  choice(
    "renunciation",
    "From the throne to liberation",
    "05 lower and closing plaque",
    (
      "What did the king do after hearing the muni?",
      "ಮುನಿಯ ಮಾತು ಕೇಳಿದ ಬಳಿಕ ರಾಜನು ಏನು ಮಾಡಿದನು?",
      "मुनि की बात सुनकर राजा ने क्या किया?",
    ),
    (
      "He entrusted the kingdom to Amararakshasa and Bhanurakshasa.",
      "ರಾಜ್ಯವನ್ನು ಅಮರರಾಕ್ಷಸ ಮತ್ತು ಭಾನುರಾಕ್ಷಸರಿಗೆ ಒಪ್ಪಿಸಿದನು.",
      "उन्होंने अमरराक्षस और भानुराक्षस को राज्य सौंपा।",
    ),
    {
      "initiation": (
        "Entrusted the kingdom to his sons and took initiation",
        "ಮಕ್ಕಳಿಗೆ ರಾಜ್ಯ ಒಪ್ಪಿಸಿ ಮುನಿದೀಕ್ಷೆ ಪಡೆದನು",
        "पुत्रों को राज्य सौंपकर मुनिदीक्षा ली",
      ),
      "palace": ("Built a palace", "ಅರಮನೆ ಕಟ್ಟಿದನು", "महल बनवाया"),
      "water": (
        "Returned to play in the water",
        "ಜಲಕ್ರೀಡೆಗೆ ಮರಳಿದನು",
        "जलक्रीड़ा करने लौटे",
      ),
    },
    "initiation",
  ),
  choice(
    "moral",
    "The moral",
    "Closing plaque",
    (
      "What attitude does the moral praise?",
      "ಕಥೆಯ ನೀತಿ ಯಾವ ಭಾವವನ್ನು ಮೆಚ್ಚುತ್ತದೆ?",
      "सीख किस भाव की प्रशंसा करती है?",
    ),
    (
      "The story values sincere approval and also affirms Jina worship with eight substances.",
      "ಕಥೆ ಅನುಮೋದನೆಯ ಫಲವನ್ನೂ ಅಷ್ಟದ್ರವ್ಯಗಳಿಂದ ಜಿನಪೂಜೆಯ ಮಹತ್ವವನ್ನೂ ತಿಳಿಸುತ್ತದೆ.",
      "कथा अनुमोदना और आठ द्रव्यों से जिनपूजा का महत्त्व बताती है।\r",
    ),
    {
      "envy": ("Envy of others", "ಇತರರ ಮೇಲೆ ಅಸೂಯೆ", "ईर्ष्या"),
      "anumodana": (
        "Sincere joy in another’s Jina worship",
        "ಪರರ ಜಿನಪೂಜೆಗೆ ಶುದ್ಧ ಮನಸ್ಸಿನಿಂದ ಅನುಮೋದನೆ",
        "दूसरे की जिनपूजा की सच्ची अनुमोदना",
      ),
      "splendour": ("Longing for splendour", "ವೈಭವದ ಆಸೆ", "वैभव की लालसा"),
    },
    "anumodana",
    type: QuizQuestionType.value,
  ),
];

const _bhakta = 'assets/stories/bhaktamara_stotra/story';
const _danthi = 'assets/stories/danthikumara/story';
const _maha = 'assets/stories/maharakshasa_vidyadhara/story';

final bhaktamaraQuestions = [
  choice(
    'hymn_picture',
    'The Bhaktamara Stotra; Dhananjaya Mahakavi',
    '04 upper and 01 lower',
    (
      'Which picture shows the Acharya praising Adinatha?',
      'ಆಚಾರ್ಯರು ಆದಿನಾಥರನ್ನು ಸ್ತುತಿಸುವ ಚಿತ್ರ ಯಾವುದು?',
      'किस चित्र में आचार्य आदिनाथ की स्तुति कर रहे हैं?',
    ),
    (
      'Acharya Manatunga recited the hymn in praise of Adinatha.',
      'ಆಚಾರ್ಯ ಮಾನತುಂಗರು ಆದಿನಾಥರನ್ನು ಸ್ತುತಿಸಿ ಸ್ತೋತ್ರವನ್ನು ಪಠಿಸಿದರು.',
      'आचार्य मानतुंग ने आदिनाथ की स्तुति में स्तोत्र पढ़ा।',
    ),
    {
      'manatunga': (
        'The Acharya before Adinatha',
        'ಆದಿನಾಥರ ಮುಂದೆ ಆಚಾರ್ಯರು',
        'आदिनाथ के सामने आचार्य',
      ),
      'scholar': (
        'Dhananjaya with his book',
        'ಗ್ರಂಥದೊಂದಿಗೆ ಧನಂಜಯರು',
        'पुस्तक के साथ धनंजय',
      ),
    },
    'manatunga',
    artwork: {'manatunga': '$_bhakta/07.jpg', 'scholar': '$_bhakta/02.jpg'},
  ),
  bhaktamaraDraft[0],
  statement(
    'pardon',
    'Raja Bhoja repents',
    '07 upper',
    (
      'Bhoja asked for forgiveness after he realized his mistake.',
      'ತನ್ನ ತಪ್ಪನ್ನು ಅರಿತ ಭೋಜನು ಕ್ಷಮೆ ಕೇಳಿದನು.',
      'भोज ने अपनी भूल समझकर क्षमा माँगी।',
    ),
    (
      'Bhoja understood that he had wronged the Acharya and asked his forgiveness.',
      'ಆಚಾರ್ಯರಿಗೆ ಅನ್ಯಾಯ ಮಾಡಿದ್ದನ್ನು ಭೋಜನು ಅರಿತು ಕ್ಷಮೆ ಕೇಳಿದನು.',
      'भोज ने समझा कि उन्होंने आचार्य के साथ अन्याय किया था और क्षमा माँगी।',
    ),
    true,
  ),
  matching(
    'Dhananjaya Mahakavi; The Bhaktamara Stotra; A lesson in ahimsa',
    '01 lower; 04 upper; 06 lower',
    matchPeople,
    (
      'Manohara knew verses from the Namamala by heart, Manatunga praised Adinatha, and Kalika promised nonviolence.',
      'ಮನೋಹರನಿಗೆ ನಾಮಮಾಲೆಯ ಪದ್ಯಗಳು ಕಂಠಪಾಠವಾಗಿದ್ದವು, ಮಾನತುಂಗರು ಆದಿನಾಥರನ್ನು ಸ್ತುತಿಸಿದರು ಮತ್ತು ಕಾಲಿಕಾ ಅಹಿಂಸೆಯ ವಚನ ನೀಡಿದಳು.',
      'मनोहर को नाममाला के पद याद थे, मानतुंग ने आदिनाथ की स्तुति की और कालिका ने अहिंसा का वचन दिया।',
    ),
    {
      'child': ('Manohara', 'ಮನೋಹರ', 'मनोहर'),
      'acharya': ('Manatunga', 'ಮಾನತುಂಗ', 'मानतुंग'),
      'kalika': ('Kalika', 'ಕಾಲಿಕಾ', 'कालिका'),
    },
    {
      'book': (
        'Knew Namamala verses by heart',
        'ನಾಮಮಾಲೆಯ ಪದ್ಯಗಳು ಕಂಠಪಾಠವಾಗಿದ್ದವು',
        'नाममाला के पद याद थे',
      ),
      'praise': (
        'Praised Adinatha in a hymn',
        'ಸ್ತೋತ್ರದಲ್ಲಿ ಆದಿನಾಥರನ್ನು ಸ್ತುತಿಸಿದರು',
        'स्तोत्र में आदिनाथ की स्तुति की',
      ),
      'vow': (
        'Promised nonviolence',
        'ಅಹಿಂಸೆಯ ವಚನ ನೀಡಿದಳು',
        'अहिंसा का वचन दिया',
      ),
    },
    {'child': 'book', 'acharya': 'praise', 'kalika': 'vow'},
    artwork: {
      'child': '$_bhakta/02.jpg',
      'acharya': '$_bhakta/04.jpg',
      'kalika': '$_bhakta/10.jpg',
    },
  ),
  chronology(
    'Kalidasa and Dhananjaya debate; The Bhaktamara Stotra; Raja Bhoja repents',
    '02 upper; 04 upper; 07 upper',
    (
      'The debate came first. Later the Acharya recited the hymn, and finally Bhoja sought forgiveness.',
      'ಮೊದಲು ವಾದ ನಡೆಯಿತು. ನಂತರ ಆಚಾರ್ಯರು ಸ್ತೋತ್ರವನ್ನು ಪಠಿಸಿದರು. ಕೊನೆಗೆ ಭೋಜನು ಕ್ಷಮೆ ಕೇಳಿದನು.',
      'पहले वाद हुआ। फिर आचार्य ने स्तोत्र पढ़ा और अंत में भोज ने क्षमा माँगी।',
    ),
    {
      'debate': (
        'The scholars debate',
        'ವಿದ್ವಾಂಸರು ವಾದಿಸುತ್ತಾರೆ',
        'विद्वान वाद करते हैं',
      ),
      'hymn': (
        'The Acharya recites the hymn',
        'ಆಚಾರ್ಯರು ಸ್ತೋತ್ರವನ್ನು ಪಠಿಸುತ್ತಾರೆ',
        'आचार्य स्तोत्र पढ़ते हैं',
      ),
      'pardon': (
        'Bhoja seeks forgiveness',
        'ಭೋಜನು ಕ್ಷಮೆ ಕೇಳುತ್ತಾನೆ',
        'भोज क्षमा माँगते हैं',
      ),
    },
    {
      'debate': '$_bhakta/03.jpg',
      'hymn': '$_bhakta/07.jpg',
      'pardon': '$_bhakta/12.jpg',
    },
  ),
  ...bhaktamaraDraft.skip(1),
  choice(
    'prison_scene',
    'Forty-eight locks',
    '03 lower',
    (
      'What happened to the Acharya before he recited the hymn?',
      'ಸ್ತೋತ್ರ ಪಠಿಸುವ ಮೊದಲು ಆಚಾರ್ಯರಿಗೆ ಏನಾಯಿತು?',
      'स्तोत्र पढ़ने से पहले आचार्य के साथ क्या हुआ?',
    ),
    (
      'The king’s men held the Acharya behind locked gates. He recited the hymn while there.',
      'ರಾಜನ ಸೇವಕರು ಆಚಾರ್ಯರನ್ನು ಬೀಗ ಹಾಕಿದ ದ್ವಾರಗಳ ಹಿಂದೆ ಬಂಧಿಸಿದರು. ಅಲ್ಲಿಯೇ ಅವರು ಸ್ತೋತ್ರವನ್ನು ಪಠಿಸಿದರು.',
      'राजा के सेवकों ने आचार्य को बंद फाटकों के पीछे रखा। वहीं उन्होंने स्तोत्र पढ़ा।',
    ),
    {
      'imprisoned': (
        'He was put in prison.',
        'ಅವರನ್ನು ಸೆರೆಮನೆಗೆ ಹಾಕಿದರು.',
        'उन्हें बंदी बनाया गया।',
      ),
      'study': (
        'He welcomed children to a lesson.',
        'ಅವರು ಪಾಠಕ್ಕೆ ಮಕ್ಕಳನ್ನು ಸ್ವಾಗತಿಸಿದರು.',
        'उन्होंने बच्चों को पढ़ने के लिए बुलाया।',
      ),
      'garden': (
        'He went to a garden with Bhoja.',
        'ಅವರು ಭೋಜನೊಂದಿಗೆ ಉದ್ಯಾನಕ್ಕೆ ಹೋದರು.',
        'वे भोज के साथ बगीचे में गए।',
      ),
    },
    'imprisoned',
    type: QuizQuestionType.comicScene,
    scene: '$_bhakta/06.jpg',
    sceneLabel: (
      'Guards stand before a long row of locked gates.',
      'ಬೀಗ ಹಾಕಿದ ದ್ವಾರಗಳ ಸಾಲಿನ ಮುಂದೆ ಕಾವಲುಗಾರರು ನಿಂತಿದ್ದಾರೆ.',
      'बंद फाटकों की लंबी कतार के सामने पहरेदार खड़े हैं।',
    ),
  ),
];

final danthikumaraQuestions = [
  choice(
    'forest_picture',
    'The forest catches fire; The elephant remembers',
    '01 lower; 04 lower and 05 upper',
    (
      'Which picture shows the forest fire?',
      'ಕಾಡ್ಗಿಚ್ಚು ಕಾಣಿಸುವ ಚಿತ್ರ ಯಾವುದು?',
      'किस चित्र में जंगल की आग दिखती है?',
    ),
    (
      'Darunavila lit the fire without knowing Sudharma was in the forest.',
      'ಸುಧರ್ಮರು ಕಾಡಿನಲ್ಲಿದ್ದದ್ದು ಗೊತ್ತಿಲ್ಲದೆ ದಾರುಣವಿಲನು ಬೆಂಕಿ ಹಚ್ಚಿದನು.',
      'दारुणविल ने बिना जाने आग लगाई कि सुधर्म वन में थे।',
    ),
    {
      'fire': (
        'Flames among the trees',
        'ಮರಗಳ ನಡುವೆ ಜ್ವಾಲೆಗಳು',
        'पेड़ों के बीच लपटें',
      ),
      'memory': (
        'The elephant and the meditating deity',
        'ಆನೆ ಮತ್ತು ಧ್ಯಾನದಲ್ಲಿರುವ ದೇವ',
        'हाथी और ध्यान करते देव',
      ),
    },
    'fire',
    artwork: {'fire': '$_danthi/02.jpg', 'memory': '$_danthi/06.jpg'},
  ),
  danthikumaraDraft[0],
  statement(
    'noticed',
    'The deity sees the elephant',
    '04 upper',
    (
      'The deity saw the elephant on his way to pay homage at a Jina temple.',
      'ಜಿನಾಲಯಕ್ಕೆ ವಂದಿಸಲು ಹೋಗುವ ದಾರಿಯಲ್ಲಿ ದೇವನು ಆನೆಯನ್ನು ಕಂಡನು.',
      'जिन मंदिर में वंदना करने जाते हुए देव ने हाथी को देखा।',
    ),
    (
      'On his journey to Nandishvara, the deity who had been Sudharma saw the elephant.',
      'ನಂದೀಶ್ವರಕ್ಕೆ ಹೋಗುವಾಗ ಹಿಂದೆ ಸುಧರ್ಮರಾಗಿದ್ದ ದೇವನು ಆನೆಯನ್ನು ಕಂಡನು.',
      'नंदीश्वर जाते समय, पहले सुधर्म रहे देव ने हाथी को देखा।',
    ),
    true,
  ),
  matching(
    'The Daruna Forest; The forest catches fire; The elephant takes vows',
    '01 upper and lower; 05 lower',
    matchPeople,
    (
      'Sudharma meditated, Darunavila lit the fire, and the elephant took vows.',
      'ಸುಧರ್ಮರು ಧ್ಯಾನ ಮಾಡಿದರು, ದಾರುಣವಿಲನು ಬೆಂಕಿ ಹಚ್ಚಿದನು ಮತ್ತು ಆನೆ ವ್ರತಗಳನ್ನು ಸ್ವೀಕರಿಸಿತು.',
      'सुधर्म ने ध्यान किया, दारुणविल ने आग लगाई और हाथी ने व्रत लिए।',
    ),
    {
      'muni': ('Muni Sudharma', 'ಸುಧರ್ಮ ಮುನಿಗಳು', 'मुनि सुधर्म'),
      'deity': ('Darunavila', 'ದಾರುಣವಿಲ', 'दारुणविल'),
      'elephant': ('The elephant', 'ಆನೆ', 'हाथी'),
    },
    {
      'austerity': (
        'Meditated in the forest',
        'ಕಾಡಿನಲ್ಲಿ ಧ್ಯಾನ ಮಾಡಿದರು',
        'वन में ध्यान किया',
      ),
      'fire': (
        'Lit the forest fire',
        'ಕಾಡಿಗೆ ಬೆಂಕಿ ಹಚ್ಚಿದನು',
        'वन में आग लगाई',
      ),
      'vows': (
        'Took vows after hearing the teaching',
        'ಉಪದೇಶ ಕೇಳಿ ವ್ರತ ಸ್ವೀಕರಿಸಿತು',
        'शिक्षा सुनकर व्रत लिए',
      ),
    },
    {'muni': 'austerity', 'deity': 'fire', 'elephant': 'vows'},
    artwork: {
      'muni': '$_danthi/01.jpg',
      'deity': '$_danthi/04.jpg',
      'elephant': '$_danthi/06.jpg',
    },
  ),
  chronology(
    'The forest catches fire; The deity sees the elephant; The elephant remembers',
    '01 lower; 04 upper and lower; 05 upper',
    (
      'The fire came first. In his new life as a deity, Sudharma saw the elephant. The meditation then brought back the elephant’s memory.',
      'ಮೊದಲು ಬೆಂಕಿ ಹತ್ತಿತು. ದೇವನಾಗಿ ಹುಟ್ಟಿದ ಸುಧರ್ಮರು ಆನೆಯನ್ನು ಕಂಡರು. ನಂತರ ಧ್ಯಾನವನ್ನು ಕಂಡ ಆನೆಗೆ ಹಿಂದಿನ ಜನ್ಮ ನೆನಪಾಯಿತು.',
      'पहले आग लगी। देव के रूप में जन्म लेने के बाद सुधर्म ने हाथी को देखा। फिर ध्यान देखकर हाथी को पिछला जन्म याद आया।',
    ),
    {
      'fire': (
        'The forest catches fire',
        'ಕಾಡಿಗೆ ಬೆಂಕಿ ಹತ್ತುತ್ತದೆ',
        'वन में आग लगती है',
      ),
      'sighting': (
        'The deity sees the elephant from above',
        'ದೇವನು ಮೇಲಿನಿಂದ ಆನೆಯನ್ನು ಕಾಣುತ್ತಾನೆ',
        'देव ऊपर से हाथी को देखते हैं',
      ),
      'memory': (
        'The elephant sees the deity meditate',
        'ದೇವನು ಧ್ಯಾನ ಮಾಡುವುದನ್ನು ಆನೆ ಕಾಣುತ್ತದೆ',
        'हाथी देव को ध्यान करते देखता है',
      ),
    },
    {
      'fire': '$_danthi/02.jpg',
      'sighting': '$_danthi/05.jpg',
      'memory': '$_danthi/06.jpg',
    },
  ),
  ...danthikumaraDraft.skip(1),
];

final maharakshasaQuestions = [
  choice(
    'lotus_picture',
    'The bee in the lotus; Rejoicing in Jina worship',
    '01 lower; 03 lower',
    (
      'Which picture shows what made the king think about how life changes?',
      'ಬದುಕು ಬದಲಾಗುತ್ತದೆ ಎಂದು ರಾಜನಿಗೆ ಯೋಚನೆ ಮೂಡಿಸಿದ ಚಿತ್ರ ಯಾವುದು?',
      'किस चित्र में वह चीज़ है जिसे देखकर राजा को जीवन के बदलने का विचार आया?',
    ),
    (
      'Seeing the dead bee inside the lotus stirred detachment in the king.',
      'ಕಮಲದೊಳಗಿನ ಸತ್ತ ದುಂಬಿಯನ್ನು ಕಂಡು ರಾಜನಿಗೆ ವೈರಾಗ್ಯ ಮೂಡಿತು.',
      'कमल में मरा भँवरा देखकर राजा के मन में वैराग्य जागा।',
    ),
    {
      'lotus': ('A bee inside a lotus', 'ಕಮಲದೊಳಗೆ ದುಂಬಿ', 'कमल के अंदर भँवरा'),
      'worship': (
        'Worship before a Jina idol',
        'ಜಿನಬಿಂಬದ ಮುಂದೆ ಪೂಜೆ',
        'जिन प्रतिमा के सामने पूजा',
      ),
    },
    'lotus',
    artwork: {'lotus': '$_maha/02.jpg', 'worship': '$_maha/04.jpg'},
  ),
  maharakshasaDraft[0],
  statement(
    'fire',
    'The yaksha and the forest fire',
    '04 upper',
    (
      'The yaksha walked away when the munis were in danger from the fire.',
      'ಬೆಂಕಿಯಿಂದ ಮುನಿಗಳು ಅಪಾಯದಲ್ಲಿದ್ದಾಗ ಯಕ್ಷನು ಅಲ್ಲಿಂದ ಹೊರಟುಹೋದನು.',
      'आग से मुनि संकट में थे तो यक्ष वहाँ से चला गया।',
    ),
    (
      'The yaksha helped the munis by ending the danger from the fire.',
      'ಯಕ್ಷನು ಬೆಂಕಿಯ ಅಪಾಯವನ್ನು ನಿವಾರಿಸಿ ಮುನಿಗಳಿಗೆ ನೆರವಾದನು.',
      'यक्ष ने आग का संकट दूर करके मुनियों की सहायता की।',
    ),
    false,
  ),
  matching(
    'The king’s question; Rejoicing in Jina worship; The birth of Mudita',
    '02 lower; 03 lower; 04 lower',
    matchPeople,
    (
      'The earlier worshipper rejoiced in another king’s worship. Mudita took initiation. King Maharakshasa asked the muni about his merit.',
      'ಹಿಂದಿನ ಜನ್ಮದಲ್ಲಿ ಅವನು ಇನ್ನೊಬ್ಬ ರಾಜನ ಪೂಜೆಗೆ ಅನುಮೋದನೆ ನೀಡಿದನು. ಮುದಿತ ದೀಕ್ಷೆ ಪಡೆದನು. ಮಹಾರಾಕ್ಷಸ ರಾಜನು ತನ್ನ ಪುಣ್ಯದ ಬಗ್ಗೆ ಮುನಿಗಳನ್ನು ಕೇಳಿದನು.',
      'पहले जन्म में उन्होंने दूसरे राजा की पूजा की अनुमोदना की। मुदित ने दीक्षा ली। राजा महाराक्षस ने मुनि से अपने पुण्य के बारे में पूछा।',
    ),
    {
      'observer': (
        'The person in Paudanapura',
        'ಪೌದನಪುರದ ವ್ಯಕ್ತಿ',
        'पौदनपुर का व्यक्ति',
      ),
      'mudita': ('Mudita', 'ಮುದಿತ', 'मुदित'),
      'king': (
        'King Maharakshasa in the garden',
        'ಉದ್ಯಾನದಲ್ಲಿದ್ದ ಮಹಾರಾಕ್ಷಸ ರಾಜ',
        'बगीचे में राजा महाराक्षस',
      ),
    },
    {
      'rejoice': (
        'Rejoiced in another king’s worship',
        'ಬೇರೊಬ್ಬ ರಾಜನ ಪೂಜೆಗೆ ಅನುಮೋದನೆ ನೀಡಿದನು',
        'दूसरे राजा की पूजा की अनुमोदना की',
      ),
      'initiation': (
        'Took initiation in the life after the yaksha',
        'ಯಕ್ಷನ ಜನ್ಮದ ನಂತರದ ಬದುಕಿನಲ್ಲಿ ದೀಕ್ಷೆ ಪಡೆದನು',
        'यक्ष के बाद वाले जन्म में दीक्षा ली',
      ),
      'ask': (
        'Asked a muni about his own merit',
        'ತನ್ನ ಪುಣ್ಯದ ಬಗ್ಗೆ ಮುನಿಗಳನ್ನು ಕೇಳಿದನು',
        'अपने पुण्य के बारे में मुनि से पूछा',
      ),
    },
    {'observer': 'rejoice', 'mudita': 'initiation', 'king': 'ask'},
    artwork: {
      'observer': '$_maha/04.jpg',
      'mudita': '$_maha/06.jpg',
      'king': '$_maha/01.jpg',
    },
  ),
  chronology(
    'Rejoicing in Jina worship; The yaksha and the forest fire; The birth of Mudita',
    '03 lower; 04 upper and lower',
    (
      'In the muni’s account, the joy in worship came first, the yaksha life next, and the birth as Mudita followed.',
      'ಮುನಿಯವರ ಕಥೆಯಲ್ಲಿ ಮೊದಲು ಪೂಜೆಗೆ ಅನುಮೋದನೆ, ಆಮೇಲೆ ಯಕ್ಷನ ಜನ್ಮ, ನಂತರ ಮುದಿತನ ಜನ್ಮ ಬಂದವು.',
      'मुनि के वर्णन में पहले पूजा की अनुमोदना हुई, फिर यक्ष का जीवन आया और फिर मुदित का जन्म हुआ।',
    ),
    {
      'worship': (
        'Rejoicing in Jina worship',
        'ಜಿನಪೂಜೆಗೆ ಅನುಮೋದನೆ',
        'जिनपूजा की अनुमोदना',
      ),
      'rescue': (
        'The yaksha helps the munis',
        'ಯಕ್ಷನು ಮುನಿಗಳಿಗೆ ನೆರವಾಗುತ್ತಾನೆ',
        'यक्ष मुनियों की रक्षा करता है',
      ),
      'mudita': (
        'Mudita is born',
        'ಮುದಿತ ಹುಟ್ಟುತ್ತಾನೆ',
        'मुदित का जन्म होता है',
      ),
    },
    {
      'worship': '$_maha/04.jpg',
      'rescue': '$_maha/05.jpg',
      'mudita': '$_maha/06.jpg',
    },
  ),
  ...maharakshasaDraft.skip(1),
];
