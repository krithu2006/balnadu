import '../models/story.dart';

/// Detail-only copy. Scene numbers refer to the registered storybook.
/// The source description remains available to search, cards and readers.
const storyDetailPreviews = <String, ({String en, String kn, String hi})>{
  // Scenes 14
  'bahubali': (
    en: 'With a kingdom at stake, Bahubali faces a harder challenge than wrestling his brother.',
    kn: 'ರಾಜ್ಯಕ್ಕಾಗಿ ಅಣ್ಣನೊಂದಿಗೆ ಮಲ್ಲಯುದ್ಧ ಮಾಡುವುದಕ್ಕಿಂತಲೂ ಕಷ್ಟದ ಸವಾಲೊಂದು ಬಾಹುಬಲಿಯ ಮುಂದಿದೆ.',
    hi: 'राज्य के लिए बड़े भाई से कुश्ती लड़ने से भी कठिन एक चुनौती बाहुबली के सामने है।',
  ),
  // Scenes 9–11
  'shravanabelagola': (
    en: 'What can Gullakayajji offer Bahubali when she has only a little milk and a heart full of devotion?',
    kn: 'ಗುಲ್ಲಕಾಯಜ್ಜಿಯ ಬಳಿ ಇರುವುದೆಲ್ಲ ಸ್ವಲ್ಪ ಹಾಲು, ಮನದ ತುಂಬ ಭಕ್ತಿ. ಬಾಹುಬಲಿಗೆ ಆಕೆ ಏನು ಅರ್ಪಿಸಬಹುದು?',
    hi: 'गुल्लकायज्जी के पास थोड़ा सा दूध है और मन में अपार भक्ति। वे बाहुबली को क्या अर्पित करेंगी?',
  ),
  // Scenes 1–3
  'parshvanath': (
    en: 'Prince Parshvanath sees something hidden in a log meant for the fire. Can he help in time?',
    kn: 'ಬೆಂಕಿಗೆ ಹಾಕಲಿದ್ದ ಕಟ್ಟಿಗೆಯೊಳಗೆ ರಾಜಕುಮಾರ ಪಾರ್ಶ್ವನಾಥರಿಗೆ ಏನೋ ಕಾಣಿಸಿತು. ಅವರು ಸಮಯಕ್ಕೆ ಸರಿಯಾಗಿ ನೆರವಾಗಬಲ್ಲರೇ?',
    hi: 'आग में डाली जाने वाली लकड़ी के भीतर राजकुमार पार्श्वनाथ को कुछ दिखा। क्या वे समय रहते मदद कर पाएँगे?',
  ),
  // Scenes 25–27
  'chanakya_muni': (
    en: 'What could a wise minister like Chanakya learn from an elderly woman and a bowl of hot porridge?',
    kn: 'ಚಾಣಕ್ಯನಂಥ ಬುದ್ಧಿವಂತ ಮಂತ್ರಿಗೆ ಒಬ್ಬ ಅಜ್ಜಿ ಬಿಸಿ ಅಂಬಲಿ ಬಡಿಸುತ್ತಾ ಯಾವ ಪಾಠ ಕಲಿಸಬಹುದು?',
    hi: 'गरम अंबली परोसती एक बुज़ुर्ग महिला चाणक्य जैसे बुद्धिमान मंत्री को क्या सिखा सकती हैं?',
  ),
  // Scenes 2–5
  'vidyucchora': (
    en: 'A childhood dare brings King Vidyucchora to Mithila, where his friendship and honesty are put to the test.',
    kn: 'ಬಾಲ್ಯದ ಸವಾಲನ್ನು ನೆನೆದು ಮಿಥಿಲೆಗೆ ಬಂದ ರಾಜ ವಿದ್ಯುಚ್ಚೋರನ ಸ್ನೇಹಕ್ಕೂ ಪ್ರಾಮಾಣಿಕತೆಗೂ ಈಗ ಪರೀಕ್ಷೆ.',
    hi: 'बचपन की एक चुनौती राजा विद्युच्चोर को मिथिला ले आई। अब उनकी दोस्ती और ईमानदारी की परीक्षा है।',
  ),
  // Scenes 11–12
  'padmavathi_hombucha': (
    en: 'Prince Jinadatta must leave Mathura at once, carrying the image of Padmavathi Mathe. Where will he go?',
    kn: 'ಪದ್ಮಾವತಿ ಮಾತೆಯ ಮೂರ್ತಿಯನ್ನು ಹೊತ್ತು ರಾಜಕುಮಾರ ಜಿನದತ್ತ ಕೂಡಲೇ ಮಥುರೆಯಿಂದ ಹೊರಡಬೇಕು. ಅವನು ಎಲ್ಲಿಗೆ ಹೋಗುವನು?',
    hi: 'राजकुमार जिनदत्त को पद्मावती माता की प्रतिमा लेकर तुरंत मथुरा छोड़नी है। वे कहाँ जाएँगे?',
  ),
  // Scenes 3–4
  'namokara_mantra_mahime': (
    en: 'Beside an injured bull, Padmaruchi finds a way to show kindness through the Namokara Mantra.',
    kn: 'ಗಾಯಗೊಂಡ ಎತ್ತಿನ ಬಳಿ ನಿಂತ ಪದ್ಮರುಚಿ ಣಮೋಕಾರ ಮಂತ್ರದ ಮೂಲಕ ಹೇಗೆ ಕರುಣೆ ತೋರಿದನು?',
    hi: 'घायल बैल के पास खड़े पद्मरुचि ने णमोकार मंत्र के सहारे कैसे करुणा दिखाई?',
  ),
  // Scenes 7–8
  'bhaktamara_stotra': (
    en: 'Behind forty-eight locked gates, Acharya Manatunga turns his thoughts to the virtues of Shri Adinatha.',
    kn: 'ನಲವತ್ತೆಂಟು ಬಾಗಿಲುಗಳಿಗೆ ಬೀಗ ಹಾಕಿದ್ದರೂ ಆಚಾರ್ಯ ಮಾನತುಂಗರ ಮನಸ್ಸು ಶ್ರೀ ಆದಿನಾಥರ ಗುಣಗಳ ಚಿಂತನೆಯಲ್ಲಿ ತಲ್ಲೀನವಾಗಿದೆ.',
    hi: 'अड़तालीस दरवाज़ों पर ताले हैं, फिर भी आचार्य मानतुंग का मन श्री आदिनाथ के गुणों के चिंतन में लीन है।',
  ),
  // Scenes 5–8
  'danthikumara': (
    en: 'An elephant remembers the harm it once caused. What can it do about a past mistake?',
    kn: 'ತಾನು ಹಿಂದೆ ಎಸಗಿದ ಹಾನಿ ಆನೆಗೆ ನೆನಪಾಯಿತು. ಆ ತಪ್ಪಿಗಾಗಿ ಈಗ ಅದು ಏನು ಮಾಡಬಹುದು?',
    hi: 'एक हाथी को याद आया कि उससे कभी किसी को हानि पहुँची थी। अपनी भूल के लिए अब वह क्या कर सकता है?',
  ),
  // Scenes 3–5
  'maharakshasa_vidyadhara': (
    en: 'A bee inside a lotus leads King Maharakshasa to ask a muni about his past.',
    kn: 'ಕಮಲದೊಳಗಿನ ದುಂಬಿಯನ್ನು ಕಂಡ ರಾಜ ಮಹಾರಾಕ್ಷಸನು ತನ್ನ ಗತಕಾಲದ ಬಗ್ಗೆ ಮುನಿಗಳನ್ನು ಏನು ಕೇಳಿದನು?',
    hi: 'कमल में एक भौंरे को देखकर राजा महाराक्षस ने मुनि से अपने अतीत के बारे में क्या पूछा?',
  ),
};

String storyDetailPreview(Story story, String language) {
  final copy = storyDetailPreviews[story.id];
  if (copy == null) return story.description;
  return switch (language) {
    'kn' => copy.kn,
    'hi' => copy.hi,
    _ => copy.en,
  };
}
