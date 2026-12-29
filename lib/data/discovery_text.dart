import 'package:flutter/material.dart';
import 'package:get/get.dart';

typedef SearchCopy = (String, String, String);
String localizedSearch(SearchCopy copy) => switch (Get.locale?.languageCode) {
  'kn' => copy.$2,
  'hi' => copy.$3,
  _ => copy.$1,
};

enum DiscoveryText {
  discover(('Discover', 'ಅನ್ವೇಷಿಸಿ', 'खोजें')),
  intro((
    'Find a story that inspires you.',
    'ನಿಮಗೆ ಸ್ಫೂರ್ತಿ ನೀಡುವ ಕಥೆಯನ್ನು ಹುಡುಕಿ.',
    'प्रेरणा देने वाली कहानी खोजें।',
  )),
  search(('Search stories…', 'ಕಥೆಗಳನ್ನು ಹುಡುಕಿ…', 'कहानियाँ खोजें…')),
  explore((
    'Explore your way',
    'ನಿಮ್ಮ ರೀತಿಯಲ್ಲಿ ಅನ್ವೇಷಿಸಿ',
    'अपने तरीके से खोजें',
  )),
  library(('All Stories', 'ಎಲ್ಲ ಕಥೆಗಳು', 'सभी कहानियाँ')),
  libraryNote(('Explore the library', 'ಗ್ರಂಥಾಲಯ ನೋಡಿ', 'संग्रह देखें')),
  byValue(('Explore by Values', 'ಮೌಲ್ಯಗಳ ಮೂಲಕ ಹುಡುಕಿ', 'मूल्यों से खोजें')),
  valuesNote((
    'Discover life lessons',
    'ಜೀವನ ಪಾಠಗಳನ್ನು ಕಲಿಯಿರಿ',
    'जीवन की सीख पाएँ',
  )),
  choose((
    'Choose a value to find stories.',
    'ಕಥೆಗಳನ್ನು ಹುಡುಕಲು ಮೌಲ್ಯ ಆಯ್ಕೆಮಾಡಿ.',
    'कहानियाँ खोजने के लिए एक मूल्य चुनें।',
  )),
  unread(('Not Started', 'ಇನ್ನೂ ಆರಂಭಿಸಿಲ್ಲ', 'शुरू नहीं कीं')),
  unreadNote(('Find a new story', 'ಹೊಸ ಕಥೆಯನ್ನು ಹುಡುಕಿ', 'नई कहानी खोजें')),
  reading(('In Progress', 'ಓದುತ್ತಿರುವ ಕಥೆಗಳು', 'पढ़ना जारी है')),
  readingNote((
    'Continue your journey',
    'ನಿಮ್ಮ ಪಯಣ ಮುಂದುವರಿಸಿ',
    'अपनी यात्रा जारी रखें',
  )),
  finishedMode((
    'Completed in either mode',
    'ಯಾವುದಾದರೂ ಒಂದು ವಿಧಾನದಲ್ಲಿ ಪೂರ್ಣಗೊಂಡಿದೆ',
    'किसी एक मोड में पूरी हुई',
  )),
  completed(('Completed', 'ಪೂರ್ಣಗೊಂಡಿವೆ', 'पूरी हुईं')),
  any(('All', 'ಎಲ್ಲ ಸ್ಥಿತಿಗಳು', 'सभी स्थितियाँ')),
  recent(('Recent searches', 'ಇತ್ತೀಚಿನ ಹುಡುಕಾಟಗಳು', 'हाल की खोजें')),
  clearAll(('Clear all', 'ಎಲ್ಲವನ್ನೂ ತೆರವುಗೊಳಿಸಿ', 'सब हटाएँ')),
  remove(('Remove', 'ತೆಗೆದುಹಾಕಿ', 'हटाएँ')),
  filter(('Filters', 'ಕಥೆಗಳನ್ನು ಸೋಸಿ', 'कहानियाँ छाँटें')),
  status(('Reading status', 'ಓದಿನ ಸ್ಥಿತಿ', 'पठन स्थिति')),
  principles(('Jain values · match any', 'ಜೈನ ಮೌಲ್ಯಗಳು · ಯಾವುದಾದರೂ', 'जैन मूल्य · कोई भी')),
  sort(('Sort by', 'ವಿಂಗಡಿಸಿ', 'क्रम चुनें')),
  relevant(('Relevance', 'ಪ್ರಸ್ತುತತೆ', 'प्रासंगिकता')),
  alpha(('Alphabetical A–Z', 'ಅಕ್ಷರಕ್ರಮ', 'वर्णक्रम')),
  reset(('Reset', 'ಮರುಹೊಂದಿಸಿ', 'रीसेट करें')),
  show(('Show results', 'ಫಲಿತಾಂಶಗಳನ್ನು ತೋರಿಸಿ', 'परिणाम दिखाएँ')),
  clearFilters(('Clear filters', 'ಶೋಧಕಗಳನ್ನು ತೆರವುಗೊಳಿಸಿ', 'फ़िल्टर हटाएँ')),
  clearSearch(('Clear search', 'ಹುಡುಕಾಟ ತೆರವುಗೊಳಿಸಿ', 'खोज हटाएँ')),
  clearBoth((
    'Clear search and filters',
    'ಹುಡುಕಾಟ ಮತ್ತು ಶೋಧಕಗಳನ್ನು ತೆರವುಗೊಳಿಸಿ',
    'खोज और फ़िल्टर हटाएँ',
  )),
  back(('Back to Discover', 'ಅನ್ವೇಷಣೆಗೆ ಹಿಂತಿರುಗಿ', 'खोज पर लौटें')),
  matches(('Search results', 'ಹುಡುಕಾಟದ ಫಲಿತಾಂಶಗಳು', 'खोज परिणाम')),
  suggestions(('Suggestions', 'ಸಲಹೆಗಳು', 'सुझाव')),
  stories(('stories', 'ಕಥೆಗಳು', 'कहानियाँ')),
  story(('story', 'ಕಥೆ', 'कहानी')),
  prose(('Storybook', 'ಕಥೆಪುಸ್ತಕ', 'कहानी की किताब')),
  comic(('Comic Book', 'ಚಿತ್ರಕಥೆ', 'चित्रकथा')),
  empty(('No matching stories', 'ಹೊಂದುವ ಕಥೆಗಳಿಲ್ಲ', 'कोई कहानी नहीं मिली')),
  noUnread((
    'You’ve started every story',
    'ಎಲ್ಲ ಕಥೆಗಳನ್ನೂ ಆರಂಭಿಸಿದ್ದೀರಿ',
    'आपने सभी कहानियाँ शुरू कर दी हैं',
  )),
  noPartial((
    'No unfinished stories',
    'ಅಪೂರ್ಣ ಕಥೆಗಳಿಲ್ಲ',
    'कोई अधूरी कहानी नहीं है',
  )),
  noFinished((
    'No completed stories yet',
    'ಇನ್ನೂ ಕಥೆಯನ್ನು ಪೂರ್ಣಗೊಳಿಸಿಲ್ಲ',
    'अभी कोई कहानी पूरी नहीं हुई',
  )),
  noFilter((
    'No stories match these filters',
    'ಈ ಶೋಧಕಗಳಿಗೆ ಹೊಂದುವ ಕಥೆಗಳಿಲ್ಲ',
    'इन फ़िल्टरों से कोई कहानी नहीं मिली',
  )),
  unavailable((
    'The library is unavailable.',
    'ಗ್ರಂಥಾಲಯ ಲಭ್ಯವಿಲ್ಲ.',
    'संग्रह उपलब्ध नहीं है।',
  )),
  retry(('Try again', 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ', 'फिर कोशिश करें')),
  hint((
    'Try a different name or change the filters.',
    'ಬೇರೆ ಹೆಸರು ಅಥವಾ ಶೋಧಕಗಳನ್ನು ಪ್ರಯತ್ನಿಸಿ.',
    'दूसरा नाम या फ़िल्टर आज़माएँ।',
  )),
  close(('Close', 'ಮುಚ್ಚಿ', 'बंद करें'));

  const DiscoveryText(this.copy);
  final SearchCopy copy;
  String get label => localizedSearch(copy);
}

class StoryValue {
  const StoryValue(this.name, this.meaning, this.icon);
  final SearchCopy name, meaning;
  final IconData icon;
  String get label => localizedSearch(name);
  String get explanation => localizedSearch(meaning);
}

// Stable IDs used by filters. Each assignment below has a one-based scene
// reference in the published English story. Labels do not alter the narrative.
const searchValues = <String, StoryValue>{
  'Ahimsa': StoryValue(
    ('Ahimsa', 'ಅಹಿಂಸೆ', 'अहिंसा'),
    ('Non-violence', 'ಹಿಂಸೆ ಮಾಡದಿರುವುದು', 'हिंसा न करना'),
    Icons.volunteer_activism_outlined,
  ),
  'Forgiveness': StoryValue(
    ('Kshama', 'ಕ್ಷಮೆ', 'क्षमा'),
    ('Forgiveness', 'ಕ್ಷಮಿಸುವ ಗುಣ', 'क्षमा करना'),
    Icons.handshake_outlined,
  ),
  'Truth': StoryValue(
    ('Satya', 'ಸತ್ಯ', 'सत्य'),
    ('Truthfulness', 'ನಿಜ ಹೇಳುವುದು', 'सच बोलना'),
    Icons.lightbulb_outline,
  ),
  'Compassion': StoryValue(
    ('Daya', 'ದಯೆ', 'दया'),
    ('Compassion', 'ಕರುಣೆ', 'करुणा'),
    Icons.favorite_border,
  ),
  'Aparigraha': StoryValue(
    ('Aparigraha', 'ಅಪರಿಗ್ರಹ', 'अपरिग्रह'),
    ('Non-attachment', 'ಮೋಹ ಬಿಡುವುದು', 'मोह छोड़ना'),
    Icons.spa_outlined,
  ),
  'Tyaga': StoryValue(
    ('Tyaga', 'ತ್ಯಾಗ', 'त्याग'),
    ('Renunciation', 'ಬಿಟ್ಟುಕೊಡುವುದು', 'त्याग करना'),
    Icons.eco_outlined,
  ),
  'Bhakti': StoryValue(
    ('Bhakti', 'ಭಕ್ತಿ', 'भक्ति'),
    ('Devotion', 'ಶ್ರದ್ಧೆ', 'श्रद्धा'),
    Icons.local_florist_outlined,
  ),
  'SelfRestraint': StoryValue(
    ('Samyama', 'ಸಂಯಮ', 'संयम'),
    ('Self-control', 'ಆತ್ಮನಿಗ್ರಹ', 'आत्मसंयम'),
    Icons.self_improvement,
  ),
  'Humility': StoryValue(
    ('Vinaya', 'ವಿನಯ', 'विनय'),
    ('Humility', 'ನಮ್ರತೆ', 'नम्रता'),
    Icons.grass_outlined,
  ),
  'Repentance': StoryValue(
    ('Repentance', 'ಪಶ್ಚಾತ್ತಾಪ', 'पश्चात्ताप'),
    ('Recognizing a mistake', 'ತಪ್ಪನ್ನು ಅರಿಯುವುದು', 'भूल स्वीकारना'),
    Icons.history_rounded,
  ),
  'Anumodana': StoryValue(
    ('Anumodana', 'ಅನುಮೋದನೆ', 'अनुमोदना'),
    (
      'Joy in others’ good deeds',
      'ಇತರರ ಸತ್ಕಾರ್ಯಗಳಲ್ಲಿ ಸಂತೋಷ',
      'दूसरों के अच्छे कार्यों में आनंद',
    ),
    Icons.wb_sunny_outlined,
  ),
};
const valueScenes = <String, Map<String, int>>{
  'bahubali': {'Ahimsa': 10, 'Forgiveness': 16, 'Tyaga': 17, 'Humility': 22},
  'shravanabelagola': {'Humility': 13, 'Bhakti': 13},
  'parshvanath': {'Ahimsa': 15, 'Compassion': 3, 'Forgiveness': 11},
  'chanakya_muni': {'Forgiveness': 36, 'Aparigraha': 36, 'Tyaga': 36},
  'vidyucchora': {
    'Truth': 13,
    'Tyaga': 17,
    'Forgiveness': 20,
    'SelfRestraint': 20,
  },
  'padmavathi_hombucha': {'Humility': 15, 'Repentance': 15},
  'namokara_mantra_mahime': {'Compassion': 4},
  'bhaktamara_stotra': {'Bhakti': 8, 'Forgiveness': 14, 'SelfRestraint': 14},
  'danthikumara': {'Repentance': 8},
  'maharakshasa_vidyadhara': {'Anumodana': 10},
};
