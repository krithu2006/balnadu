import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'en_US': {
          'app_title': 'Thirtu Jain Stories',
          'home': 'Home',
          'search': 'Search',
          'profile': 'Profile',
          'read': 'Read',
          'close': 'Close',
          'next': 'Next',
          'previous': 'Previous',
          'finish': 'Finish',
          'take_quiz': 'Take the Quiz',
          'save': 'Save',
          'cancel': 'Cancel',
          'daily_moral': 'Daily Moral',
          'daily_quote':
              '"The heaviest weight we carry is our own pride; let it go, and your spirit will fly."',
          'bahubali_title': 'Bahubali - The Story of Shravanabelagola',
          'bahubali_desc':
              'The Prince Who Conquered His Pride — the tale of Bahubali and the towering statue at Shravanabelagola.',
          'scene1_title': 'Two Royal Brothers',
          'scene2_title': 'A Peaceful Challenge',
          'scene3_title': 'The Final Game',
          'scene4_title': 'A Change of Heart',
          'scene5_title': 'The Giant Statue',
          'bahubali_scene1':
              'Long ago, a wise king had two sons named Bharata and Bahubali. The king gave each son half of his kingdom. Bharata was greedy and wanted everything. Bahubali was happy with his own land.',
          'bahubali_scene2':
              "Bharata sent his army to take Bahubali's land. The wise elders did not want a war. They told the brothers to play three games instead. The winner would get the whole kingdom.",
          'bahubali_scene3':
              'Bahubali was very strong and won the first two games. The last game was a wrestling match. Bahubali easily lifted his brother high into the air. He was about to throw him down and win.',
          'bahubali_scene4':
              'Bahubali looked at his scared brother and felt sad. He realized fighting for land was foolish. He gently put his brother down safely. Bahubali left his crown behind and went to the forest.',
          'bahubali_scene5':
              'Bahubali stood perfectly still in Kayotsarga in the forest for a whole year. He let go of his pride and finally found true peace. Today, a giant statue of him stands in Shravanabelagola. It reminds people to be humble and peaceful.',
          // Story Reader
          'page_label': 'Page',
          'quiz_time_title': 'Quiz Time!',
          'quiz_time_subtitle': "Let's see what you remember!",
          'tap_to_continue': 'Tap to continue',
          // Home
          'story_meta_scenes': '5 Scenes',
          'story_meta_time': '5 min read',
          'virtue_ahimsa': 'Ahimsa',
          'virtue_humility': 'Humility',
          'virtue_forgiveness': 'Forgiveness',
          'virtue_peace': 'Peace',
          'virtue_truth': 'Truth',
          'virtue_nonattachment': 'Non-attachment',
          'more_stories_soon': 'More Stories Coming Soon',
          'locked': 'Locked',
          'coming_soon_1': 'Mahavira and the Cobra',
          'coming_soon_2': 'The Elephant Who Saved a Rabbit',
          // Search
          'search_placeholder': 'Search stories, characters, or virtues...',
          'search_virtues_label': 'VIRTUES',
          'search_characters_label': 'CHARACTERS',
          'search_festivals_label': 'FESTIVALS',
          'search_no_results':
              'No stories found — try another virtue or character!',
          'search_browse_by_virtue': 'Browse by Virtue',
          'char_bahubali': 'Bahubali',
          'char_bharata': 'Bharata',
          'char_rishabhanatha': 'Rishabhanatha',
          'char_brahmi': 'Brahmi',
          'char_sundari': 'Sundari',
          'char_chavundaraya': 'Chavundaraya',
          'char_gullakayajji': 'Gullakayajji',
          'festival_mahamastakabhisheka': 'Mahamastakabhisheka',
          'festival_paryushan': 'Paryushan',
          'festival_mahavir_jayanti': 'Mahavir Jayanti',
          'festival_diwali': 'Diwali',
          // Profile
          'profile_no_progress':
              "You haven't finished a story yet. Read one to see your progress here!",
          'back_to_home': 'Back to Home',
          'score_label': 'Score',
          'profile_edit_name': 'Edit Name',
          'profile_name_hint': 'Enter name',
          'default_child_name': 'Young Learner',
          'level_beginner_seeker': 'Beginner Seeker',
          'level_story_explorer': 'Story Explorer',
          'level_wisdom_keeper': 'Wisdom Keeper',
          'stat_stories_completed': 'Stories Completed',
          'stat_total_points': 'Total Points',
          'stat_current_streak': 'Current Streak',
          'badges_title': 'Badges',
          'history_title': 'Story History',
          'choose_avatar': 'Choose an Avatar',
          // Badges
          'badge_first_story_title': 'First Story',
          'badge_first_story_desc': 'Complete your first story and quiz.',
          'badge_perfect_score_title': 'Perfect Score',
          'badge_perfect_score_desc': 'Score full marks on any quiz.',
          'badge_streak_3_title': '3-Day Streak',
          'badge_streak_3_desc': 'Open the app 3 days in a row.',
          'badge_streak_7_title': '7-Day Streak',
          'badge_streak_7_desc': 'Open the app 7 days in a row.',
          'badge_quiz_master_title': 'Quiz Master',
          'badge_quiz_master_desc': 'Score full marks on 3 quizzes.',
          'badge_polyglot_title': 'Polyglot',
          'badge_polyglot_desc': 'Complete a story in all 3 languages.',
          'badge_early_bird_title': 'Early Bird',
          'badge_early_bird_desc': 'Read a story before 9 AM.',
          'badge_night_owl_title': 'Night Owl',
          'badge_night_owl_desc': 'Read a story after 8 PM.',
          'badge_unlocked': 'Badge Unlocked!',
          // Streak toast
          'streak_toast_title': 'Streak!',
          'streak_toast_message': '@days day streak! Keep it up!',
          // Settings
          'settings_title': 'Settings',
          'settings_language': 'Default Language',
          'settings_text_size': 'Reader Text Size',
          'text_size_small': 'Small',
          'text_size_medium': 'Medium',
          'text_size_large': 'Large',
          'settings_audio_narration': 'Audio Narration',
          'settings_autoplay': 'Autoplay on Page Turn',
          'settings_background_music': 'Background Music',
          'settings_reset_progress': 'Reset Progress',
          'settings_reset_confirm_title': 'Reset all progress?',
          'settings_reset_confirm_message':
              "This clears stories completed, points, badges, and your streak. This can't be undone.",
          'settings_reset_confirm_button': 'Reset',
          'settings_version': 'Version',
          'settings_credits': 'Made with care for young Jain learners.',
          // Glossary
          'words_learned_title': 'Words I Learned',
          'words_learned_empty':
              'Tap any underlined word while reading to learn what it means!',
          'words_learned_count': 'You have learned @count of @total words',
          // Narration
          'narration_unavailable_title': 'Narration coming soon',
          'narration_unavailable_message':
              'This story does not have a recorded voice yet.',
          // Share
          'share_button': 'Share My Result',
          'share_card_heading': 'Story Complete',
          'share_card_message':
              '@name scored @score/@total on Thirtu Jain Stories!',
          'share_failed_title': "Couldn't share",
          'share_failed_message':
              'Something went wrong making your card. Please try again.',
          // Parent zone
          'parent_zone': 'Parent Zone',
          'pin_setup_title': 'Create a Parent PIN',
          'pin_setup_subtitle':
              'Choose a 4-digit PIN to keep this area just for grown-ups.',
          'pin_enter_title': 'Enter Parent PIN',
          'pin_enter_subtitle': 'Enter your 4-digit PIN to continue.',
          'pin_label': 'PIN',
          'pin_new_label': 'New PIN',
          'pin_confirm_label': 'Confirm PIN',
          'pin_set_button': 'Set PIN',
          'pin_unlock_button': 'Unlock',
          'pin_error_length': 'Please enter 4 digits.',
          'pin_error_mismatch': 'Those PINs do not match.',
          'pin_error_wrong': 'Incorrect PIN. Please try again.',
          'pin_forgot_link': 'Forgot PIN?',
          'pin_forgot_title': 'Reset PIN?',
          'pin_forgot_message':
              'Clearing the PIN also resets all of the child\'s progress, so it cannot be used to bypass the lock. Continue?',
          'pin_forgot_confirm': 'Reset Everything',
          // Family dashboard
          'family_dashboard': 'Family Dashboard',
          'dash_overview': 'Overview',
          'dash_total_reading': 'Total reading',
          'dash_stories_completed': 'Stories completed',
          'dash_current_streak': 'Current streak',
          'dash_longest_streak': 'Longest streak',
          'dash_most_read_language': 'Reads most in',
          'dash_quiz_scores': 'Quiz scores over time',
          'dash_no_quizzes': 'No quizzes completed yet.',
          'dash_story_history': 'Stories completed',
          'dash_no_stories': 'No stories completed yet.',
          'dash_words_learned': 'Glossary words learned',
          'dash_no_words': 'No glossary words tapped yet.',
          'dash_controls': 'Parent controls',
          'dash_daily_limit': 'Daily reading target',
          'dash_daily_limit_off': 'No daily target set.',
          'dash_daily_limit_progress': '@done of @limit minutes read today',
          'dash_limit_none': 'Off',
          'dash_limit_minutes': '@m min',
          'dash_lock_language': 'Lock language',
          'dash_lock_language_hint':
              'Stops the child changing the reading language.',
          // Quiz
          'quiz_title': 'Story Quiz',
          'quiz_question_label': 'Question',
          'quiz_correct': 'Correct!',
          'quiz_wrong': 'Oops, not quite!',
          'quiz_your_score': 'Your Score',
          'quiz_great_job': 'Great job, little seeker!',
          'quiz_play_again': 'Play Again',
          'quiz_q1': 'Who were the two royal brothers in the story?',
          'quiz_q1_a': 'Rama and Lakshmana',
          'quiz_q1_b': 'Bharata and Bahubali',
          'quiz_q1_c': 'Ashoka and Chandragupta',
          'quiz_q1_d': 'Luv and Kush',
          'quiz_q2':
              'Instead of going to war, how did the brothers decide who was the greatest?',
          'quiz_q2_a': 'By playing three peaceful, bloodless games',
          'quiz_q2_b': 'By seeing who had the most gold',
          'quiz_q2_c': 'By running a long race',
          'quiz_q2_d': 'By asking their father to decide',
          'quiz_q3':
              'What did Bahubali do when he lifted Bharata high into the air during the wrestling match?',
          'quiz_q3_a': 'He threw him into a river',
          'quiz_q3_b': 'He shouted that he was the new emperor',
          'quiz_q3_c': 'He gently set him back on the ground',
          'quiz_q3_d': 'He asked the soldiers to cheer for him',
          'quiz_q4':
              'What did Bahubali do after he gently put his brother down?',
          'quiz_q4_a': 'He became the emperor of the world',
          'quiz_q4_b': 'He left his crown behind and went to the forest',
          'quiz_q4_c': 'He asked for half the kingdom',
          'quiz_q4_d': 'He went back to his palace to rest',
          'quiz_q5': 'Where does the giant statue of Bahubali stand today?',
          'quiz_q5_a': 'Ayodhya',
          'quiz_q5_b': 'Podanpur',
          'quiz_q5_c': 'Shravanabelagola',
          'quiz_q5_d': 'Delhi',
        },
        'hi_IN': {
          'app_title': 'थीर्तु जैन कथाएँ',
          'home': 'होम',
          'search': 'खोज',
          'profile': 'प्रोफ़ाइल',
          'read': 'पढ़ें',
          'close': 'बंद करें',
          'next': 'आगे',
          'previous': 'पीछे',
          'finish': 'समाप्त',
          'take_quiz': 'प्रश्नोत्तरी खेलें',
          'save': 'सेव करें',
          'cancel': 'रद्द करें',
          'daily_moral': 'आज की सीख',
          'daily_quote':
              '"सबसे भारी बोझ जो हम उठाते हैं वह हमारा अपना घमंड है; उसे छोड़ दो, और तुम्हारी आत्मा उड़ान भरेगी।"',
          'bahubali_title': 'बाहुबली - श्रवणबेलगोला की कथा',
          'bahubali_desc':
              'वह राजकुमार जिसने अपने घमंड को जीता — बाहुबली और श्रवणबेलगोला की विशाल प्रतिमा की कहानी।',
          'scene1_title': 'दो राजकुमार भाई',
          'scene2_title': 'एक शांतिपूर्ण चुनौती',
          'scene3_title': 'आखिरी खेल',
          'scene4_title': 'मन का बदलाव',
          'scene5_title': 'विशाल प्रतिमा',
          'bahubali_scene1':
              'बहुत समय पहले, एक बुद्धिमान राजा के दो पुत्र थे — भरत और बाहुबली। राजा ने अपना राज्य दोनों पुत्रों में आधा-आधा बाँट दिया। भरत लालची थे और सब कुछ अपने पास चाहते थे। बाहुबली अपनी भूमि में ही प्रसन्न थे।',
          'bahubali_scene2':
              'भरत ने बाहुबली की भूमि लेने के लिए अपनी सेना भेजी। बुद्धिमान बुज़ुर्ग युद्ध नहीं चाहते थे। उन्होंने भाइयों से कहा कि इसके बजाय वे तीन खेल खेलें। जो जीतेगा, उसे पूरा राज्य मिलेगा।',
          'bahubali_scene3':
              'बाहुबली बहुत बलशाली थे और उन्होंने पहले दोनों खेल जीत लिए। आखिरी खेल कुश्ती का था। बाहुबली ने आसानी से अपने भाई को हवा में ऊँचा उठा लिया। वे उन्हें नीचे पटककर जीत हासिल करने ही वाले थे।',
          'bahubali_scene4':
              'बाहुबली ने अपने डरे हुए भाई को देखा और उन्हें दुख हुआ। उन्हें एहसास हुआ कि ज़मीन के लिए लड़ना मूर्खता है। उन्होंने धीरे से अपने भाई को सुरक्षित नीचे उतार दिया। बाहुबली अपना मुकुट छोड़कर वन की ओर चले गए।',
          'bahubali_scene5':
              'बाहुबली पूरे एक साल तक वन में बिल्कुल स्थिर खड़े रहे। उन्होंने अपना अहंकार त्याग दिया और अंततः सच्ची शांति पाई। आज, श्रवणबेलगोला में उनकी एक विशाल प्रतिमा खड़ी है। यह लोगों को विनम्र और शांतिप्रिय बने रहने की याद दिलाती है।',
          // Story Reader
          'page_label': 'पृष्ठ',
          'quiz_time_title': 'प्रश्नोत्तरी का समय!',
          'quiz_time_subtitle': 'देखते हैं आपको कितना याद है!',
          'tap_to_continue': 'जारी रखने के लिए टैप करें',
          // Home
          'story_meta_scenes': '5 दृश्य',
          'story_meta_time': '5 मिनट',
          'virtue_ahimsa': 'अहिंसा',
          'virtue_humility': 'विनम्रता',
          'virtue_forgiveness': 'क्षमा',
          'virtue_peace': 'शांति',
          'virtue_truth': 'सत्य',
          'virtue_nonattachment': 'अपरिग्रह',
          'more_stories_soon': 'और कहानियाँ जल्द आ रही हैं',
          'locked': 'बंद',
          'coming_soon_1': 'महावीर और नाग',
          'coming_soon_2': 'हाथी जिसने खरगोश को बचाया',
          // Search
          'search_placeholder': 'कहानियाँ, पात्र या गुण खोजें...',
          'search_virtues_label': 'गुण',
          'search_characters_label': 'पात्र',
          'search_festivals_label': 'त्योहार',
          'search_no_results':
              'कोई कहानी नहीं मिली — कोई और गुण या पात्र आज़माएँ!',
          'search_browse_by_virtue': 'गुण के अनुसार देखें',
          'char_bahubali': 'बाहुबली',
          'char_bharata': 'भरत',
          'char_rishabhanatha': 'ऋषभनाथ',
          'char_brahmi': 'ब्राह्मी',
          'char_sundari': 'सुंदरी',
          'char_chavundaraya': 'चामुंडराय',
          'char_gullakayajji': 'गुल्लकायज्जि',
          'festival_mahamastakabhisheka': 'महामस्तकाभिषेक',
          'festival_paryushan': 'पर्युषण',
          'festival_mahavir_jayanti': 'महावीर जयंती',
          'festival_diwali': 'दीपावली',
          // Profile
          'profile_no_progress':
              'आपने अभी तक कोई कहानी पूरी नहीं की है। अपनी प्रगति यहाँ देखने के लिए एक कहानी पढ़ें!',
          'back_to_home': 'होम पर वापस जाएँ',
          'score_label': 'स्कोर',
          'profile_edit_name': 'नाम बदलें',
          'profile_name_hint': 'नाम लिखें',
          'default_child_name': 'नन्हा विद्यार्थी',
          'level_beginner_seeker': 'नया साधक',
          'level_story_explorer': 'कथा खोजी',
          'level_wisdom_keeper': 'ज्ञान रक्षक',
          'stat_stories_completed': 'पूरी की गई कहानियाँ',
          'stat_total_points': 'कुल अंक',
          'stat_current_streak': 'मौजूदा लगातार दिन',
          'badges_title': 'बैज',
          'history_title': 'कहानी इतिहास',
          'choose_avatar': 'एक अवतार चुनें',
          // Badges
          'badge_first_story_title': 'पहली कहानी',
          'badge_first_story_desc':
              'अपनी पहली कहानी और प्रश्नोत्तरी पूरी करें।',
          'badge_perfect_score_title': 'सम्पूर्ण अंक',
          'badge_perfect_score_desc':
              'किसी भी प्रश्नोत्तरी में पूरे अंक पाएँ।',
          'badge_streak_3_title': '3 दिन की लगातार पढ़ाई',
          'badge_streak_3_desc': 'लगातार 3 दिन ऐप खोलें।',
          'badge_streak_7_title': '7 दिन की लगातार पढ़ाई',
          'badge_streak_7_desc': 'लगातार 7 दिन ऐप खोलें।',
          'badge_quiz_master_title': 'प्रश्नोत्तरी विशेषज्ञ',
          'badge_quiz_master_desc': '3 प्रश्नोत्तरी में पूरे अंक पाएँ।',
          'badge_polyglot_title': 'बहुभाषी',
          'badge_polyglot_desc': 'तीनों भाषाओं में एक कहानी पूरी करें।',
          'badge_early_bird_title': 'जल्दी उठने वाला',
          'badge_early_bird_desc': 'सुबह 9 बजे से पहले एक कहानी पढ़ें।',
          'badge_night_owl_title': 'रात्रि जागरण',
          'badge_night_owl_desc': 'रात 8 बजे के बाद एक कहानी पढ़ें।',
          'badge_unlocked': 'बैज अनलॉक हुआ!',
          // Streak toast
          'streak_toast_title': 'लगातार दिन!',
          'streak_toast_message': '@days दिनों की लगातार पढ़ाई! ऐसे ही जारी रखें!',
          // Settings
          'settings_title': 'सेटिंग्स',
          'settings_language': 'डिफ़ॉल्ट भाषा',
          'settings_text_size': 'पढ़ने का टेक्स्ट आकार',
          'text_size_small': 'छोटा',
          'text_size_medium': 'मध्यम',
          'text_size_large': 'बड़ा',
          'settings_audio_narration': 'ऑडियो वाचन',
          'settings_autoplay': 'पन्ना पलटने पर ऑटोप्ले',
          'settings_background_music': 'पृष्ठभूमि संगीत',
          'settings_reset_progress': 'प्रगति रीसेट करें',
          'settings_reset_confirm_title': 'सारी प्रगति रीसेट करें?',
          'settings_reset_confirm_message':
              'इससे पूरी की गई कहानियाँ, अंक, बैज और लगातार दिन मिट जाएंगे। इसे वापस नहीं किया जा सकता।',
          'settings_reset_confirm_button': 'रीसेट करें',
          'settings_version': 'संस्करण',
          'settings_credits': 'युवा जैन विद्यार्थियों के लिए प्रेम से बनाया गया।',
          // Glossary
          'words_learned_title': 'मैंने सीखे शब्द',
          'words_learned_empty':
              'पढ़ते समय किसी भी रेखांकित शब्द पर टैप करें और उसका अर्थ जानें!',
          'words_learned_count': 'आपने @total में से @count शब्द सीखे हैं',
          // Narration
          'narration_unavailable_title': 'वाचन जल्द आ रहा है',
          'narration_unavailable_message':
              'इस कहानी की आवाज़ अभी रिकॉर्ड नहीं हुई है।',
          // Share
          'share_button': 'मेरा नतीजा साझा करें',
          'share_card_heading': 'कहानी पूरी हुई',
          'share_card_message':
              '@name ने थीर्तु जैन कथाएँ में @total में से @score अंक पाए!',
          'share_failed_title': 'साझा नहीं हो सका',
          'share_failed_message':
              'आपका कार्ड बनाने में कुछ गड़बड़ हुई। कृपया फिर कोशिश करें।',
          // Parent zone
          'parent_zone': 'अभिभावक क्षेत्र',
          'pin_setup_title': 'अभिभावक पिन बनाएँ',
          'pin_setup_subtitle':
              'यह हिस्सा सिर्फ बड़ों के लिए रखने हेतु 4 अंकों का पिन चुनें।',
          'pin_enter_title': 'अभिभावक पिन डालें',
          'pin_enter_subtitle': 'आगे बढ़ने के लिए अपना 4 अंकों का पिन डालें।',
          'pin_label': 'पिन',
          'pin_new_label': 'नया पिन',
          'pin_confirm_label': 'पिन दोबारा डालें',
          'pin_set_button': 'पिन सेट करें',
          'pin_unlock_button': 'खोलें',
          'pin_error_length': 'कृपया 4 अंक डालें।',
          'pin_error_mismatch': 'दोनों पिन मेल नहीं खाते।',
          'pin_error_wrong': 'गलत पिन। कृपया फिर कोशिश करें।',
          'pin_forgot_link': 'पिन भूल गए?',
          'pin_forgot_title': 'पिन रीसेट करें?',
          'pin_forgot_message':
              'पिन हटाने पर बच्चे की सारी प्रगति भी मिट जाएगी, ताकि इसे ताला खोलने का रास्ता न बनाया जा सके। आगे बढ़ें?',
          'pin_forgot_confirm': 'सब कुछ रीसेट करें',
          // Family dashboard
          'family_dashboard': 'परिवार डैशबोर्ड',
          'dash_overview': 'सारांश',
          'dash_total_reading': 'कुल पढ़ाई',
          'dash_stories_completed': 'पूरी हुई कहानियाँ',
          'dash_current_streak': 'मौजूदा लगातार दिन',
          'dash_longest_streak': 'सबसे लंबे लगातार दिन',
          'dash_most_read_language': 'सबसे ज़्यादा पढ़ी भाषा',
          'dash_quiz_scores': 'समय के साथ प्रश्नोत्तरी अंक',
          'dash_no_quizzes': 'अभी तक कोई प्रश्नोत्तरी पूरी नहीं हुई।',
          'dash_story_history': 'पूरी हुई कहानियाँ',
          'dash_no_stories': 'अभी तक कोई कहानी पूरी नहीं हुई।',
          'dash_words_learned': 'सीखे गए शब्दकोश शब्द',
          'dash_no_words': 'अभी तक कोई शब्द टैप नहीं किया गया।',
          'dash_controls': 'अभिभावक नियंत्रण',
          'dash_daily_limit': 'रोज़ाना पढ़ने का लक्ष्य',
          'dash_daily_limit_off': 'कोई रोज़ाना लक्ष्य तय नहीं है।',
          'dash_daily_limit_progress': 'आज @limit में से @done मिनट पढ़ा',
          'dash_limit_none': 'बंद',
          'dash_limit_minutes': '@m मिनट',
          'dash_lock_language': 'भाषा लॉक करें',
          'dash_lock_language_hint':
              'बच्चे को पढ़ने की भाषा बदलने से रोकता है।',
          // Quiz
          'quiz_title': 'कहानी प्रश्नोत्तरी',
          'quiz_question_label': 'प्रश्न',
          'quiz_correct': 'सही जवाब!',
          'quiz_wrong': 'अरे, यह नहीं!',
          'quiz_your_score': 'आपका स्कोर',
          'quiz_great_job': 'शाबाश, नन्हे साधक!',
          'quiz_play_again': 'फिर से खेलें',
          'quiz_q1': 'कहानी में दो राजकुमार भाई कौन थे?',
          'quiz_q1_a': 'राम और लक्ष्मण',
          'quiz_q1_b': 'भरत और बाहुबली',
          'quiz_q1_c': 'अशोक और चंद्रगुप्त',
          'quiz_q1_d': 'लव और कुश',
          'quiz_q2':
              'युद्ध करने के बजाय, भाइयों ने कैसे तय किया कि सबसे महान कौन है?',
          'quiz_q2_a': 'तीन शांतिपूर्ण, रक्तहीन खेल खेलकर',
          'quiz_q2_b': 'यह देखकर कि किसके पास सबसे ज़्यादा सोना है',
          'quiz_q2_c': 'लंबी दौड़ लगाकर',
          'quiz_q2_d': 'अपने पिता से फैसला करवाकर',
          'quiz_q3':
              'कुश्ती में भरत को हवा में ऊँचा उठाने के बाद बाहुबली ने क्या किया?',
          'quiz_q3_a': 'उन्हें नदी में फेंक दिया',
          'quiz_q3_b': 'चिल्लाकर कहा कि अब वे नए सम्राट हैं',
          'quiz_q3_c': 'उन्हें धीरे से ज़मीन पर उतार दिया',
          'quiz_q3_d': 'सैनिकों से अपनी जय-जयकार करने को कहा',
          'quiz_q4':
              'अपने भाई को धीरे से नीचे उतारने के बाद बाहुबली ने क्या किया?',
          'quiz_q4_a': 'वे दुनिया के सम्राट बन गए',
          'quiz_q4_b': 'वे अपना मुकुट छोड़कर वन चले गए',
          'quiz_q4_c': 'उन्होंने आधा राज्य माँगा',
          'quiz_q4_d': 'वे आराम करने अपने महल लौट गए',
          'quiz_q5': 'आज बाहुबली की विशाल प्रतिमा कहाँ खड़ी है?',
          'quiz_q5_a': 'अयोध्या',
          'quiz_q5_b': 'पोदनपुर',
          'quiz_q5_c': 'श्रवणबेलगोला',
          'quiz_q5_d': 'दिल्ली',
        },
        'kn_IN': {
          'app_title': 'ಥೀರ್ತು ಜೈನ ಕಥೆಗಳು',
          'home': 'ಮುಖಪುಟ',
          'search': 'ಹುಡುಕಿ',
          'profile': 'ಪ್ರೊಫೈಲ್',
          'read': 'ಓದಿ',
          'close': 'ಮುಚ್ಚಿ',
          'next': 'ಮುಂದೆ',
          'previous': 'ಹಿಂದೆ',
          'finish': 'ಮುಗಿಸಿ',
          'take_quiz': 'ರಸಪ್ರಶ್ನೆ ಆಡಿ',
          'save': 'ಉಳಿಸಿ',
          'cancel': 'ರದ್ದುಮಾಡಿ',
          'daily_moral': 'ಇಂದಿನ ನೀತಿ',
          'daily_quote':
              '"ನಾವು ಹೊರುವ ಅತ್ಯಂತ ಭಾರವಾದ ಹೊರೆ ನಮ್ಮ ಸ್ವಂತ ಅಹಂಕಾರ; ಅದನ್ನು ಬಿಟ್ಟುಬಿಡಿ, ನಿಮ್ಮ ಆತ್ಮ ಹಾರುತ್ತದೆ."',
          'bahubali_title': 'ಬಾಹುಬಲಿ - ಶ್ರವಣಬೆಳಗೊಳದ ಕಥೆ',
          'bahubali_desc':
              'ತನ್ನ ಅಹಂಕಾರವನ್ನು ಗೆದ್ದ ರಾಜಕುಮಾರ — ಬಾಹುಬಲಿ ಮತ್ತು ಶ್ರವಣಬೆಳಗೊಳದ ಬೃಹತ್ ಪ್ರತಿಮೆಯ ಕಥೆ.',
          'scene1_title': 'ಇಬ್ಬರು ರಾಜಕುಮಾರ ಸಹೋದರರು',
          'scene2_title': 'ಒಂದು ಶಾಂತಿಯುತ ಸವಾಲು',
          'scene3_title': 'ಕೊನೆಯ ಆಟ',
          'scene4_title': 'ಮನಸ್ಸಿನ ಬದಲಾವಣೆ',
          'scene5_title': 'ಬೃಹತ್ ಪ್ರತಿಮೆ',
          'bahubali_scene1':
              'ಬಹಳ ಹಿಂದೆ, ಒಬ್ಬ ಜ್ಞಾನಿ ರಾಜನಿಗೆ ಭರತ ಮತ್ತು ಬಾಹುಬಲಿ ಎಂಬ ಇಬ್ಬರು ಮಕ್ಕಳಿದ್ದರು. ರಾಜನು ತನ್ನ ರಾಜ್ಯವನ್ನು ಇಬ್ಬರಿಗೂ ಅರ್ಧರ್ಧ ಹಂಚಿದನು. ಭರತ ದುರಾಸೆಯವನಾಗಿದ್ದು ಎಲ್ಲವನ್ನೂ ಬಯಸಿದನು. ಬಾಹುಬಲಿ ತನ್ನ ಭೂಮಿಯಲ್ಲೇ ಸಂತೋಷವಾಗಿದ್ದನು.',
          'bahubali_scene2':
              'ಭರತನು ಬಾಹುಬಲಿಯ ಭೂಮಿಯನ್ನು ಕಸಿದುಕೊಳ್ಳಲು ತನ್ನ ಸೈನ್ಯವನ್ನು ಕಳುಹಿಸಿದನು. ಜ್ಞಾನಿ ಹಿರಿಯರಿಗೆ ಯುದ್ಧ ಬೇಡವಾಗಿತ್ತು. ಅವರು ಸಹೋದರರಿಗೆ ಬದಲಾಗಿ ಮೂರು ಆಟಗಳನ್ನು ಆಡಲು ಹೇಳಿದರು. ಗೆದ್ದವನಿಗೆ ಇಡೀ ರಾಜ್ಯ ಸಿಗುತ್ತಿತ್ತು.',
          'bahubali_scene3':
              'ಬಾಹುಬಲಿ ಬಹಳ ಬಲಶಾಲಿಯಾಗಿದ್ದು ಮೊದಲ ಎರಡು ಆಟಗಳನ್ನು ಗೆದ್ದನು. ಕೊನೆಯ ಆಟ ಕುಸ್ತಿಯಾಗಿತ್ತು. ಬಾಹುಬಲಿ ಸುಲಭವಾಗಿ ತನ್ನ ಅಣ್ಣನನ್ನು ಎತ್ತರಕ್ಕೆ ಎತ್ತಿದನು. ಅವನನ್ನು ಕೆಳಗೆ ಎಸೆದು ಗೆಲ್ಲುವುದರಲ್ಲಿದ್ದನು.',
          'bahubali_scene4':
              'ಬಾಹುಬಲಿ ಹೆದರಿದ ತನ್ನ ಅಣ್ಣನನ್ನು ನೋಡಿ ದುಃಖಿತನಾದನು. ಭೂಮಿಗಾಗಿ ಹೋರಾಡುವುದು ಮೂರ್ಖತನ ಎಂದು ಅವನಿಗೆ ಅರಿವಾಯಿತು. ಅವನು ನಿಧಾನವಾಗಿ ಅಣ್ಣನನ್ನು ಸುರಕ್ಷಿತವಾಗಿ ಕೆಳಗಿಳಿಸಿದನು. ಬಾಹುಬಲಿ ತನ್ನ ಕಿರೀಟವನ್ನು ಬಿಟ್ಟು ಕಾಡಿಗೆ ಹೊರಟನು.',
          'bahubali_scene5':
              'ಬಾಹುಬಲಿ ಕಾಡಿನಲ್ಲಿ ಇಡೀ ಒಂದು ವರ್ಷ ಸಂಪೂರ್ಣ ನಿಶ್ಚಲನಾಗಿ ನಿಂತನು. ಅವನು ತನ್ನ ಅಹಂಕಾರವನ್ನು ಬಿಟ್ಟು ಕೊನೆಗೆ ನಿಜವಾದ ಶಾಂತಿಯನ್ನು ಕಂಡುಕೊಂಡನು. ಇಂದು, ಶ್ರವಣಬೆಳಗೊಳದಲ್ಲಿ ಅವನ ಬೃಹತ್ ಪ್ರತಿಮೆ ನಿಂತಿದೆ. ಅದು ಜನರಿಗೆ ವಿನಮ್ರರಾಗಿ ಮತ್ತು ಶಾಂತಿಯಿಂದ ಇರಲು ನೆನಪಿಸುತ್ತದೆ.',
          // Story Reader
          'page_label': 'ಪುಟ',
          'quiz_time_title': 'ರಸಪ್ರಶ್ನೆ ಸಮಯ!',
          'quiz_time_subtitle': 'ನಿಮಗೆ ಎಷ್ಟು ನೆನಪಿದೆ ನೋಡೋಣ!',
          'tap_to_continue': 'ಮುಂದುವರಿಸಲು ಟ್ಯಾಪ್ ಮಾಡಿ',
          // Home
          'story_meta_scenes': '5 ದೃಶ್ಯಗಳು',
          'story_meta_time': '5 ನಿಮಿಷ',
          'virtue_ahimsa': 'ಅಹಿಂಸೆ',
          'virtue_humility': 'ವಿನಮ್ರತೆ',
          'virtue_forgiveness': 'ಕ್ಷಮೆ',
          'virtue_peace': 'ಶಾಂತಿ',
          'virtue_truth': 'ಸತ್ಯ',
          'virtue_nonattachment': 'ಅಪರಿಗ್ರಹ',
          'more_stories_soon': 'ಇನ್ನಷ್ಟು ಕಥೆಗಳು ಶೀಘ್ರದಲ್ಲಿ',
          'locked': 'ಲಾಕ್ ಆಗಿದೆ',
          'coming_soon_1': 'ಮಹಾವೀರ ಮತ್ತು ನಾಗರಹಾವು',
          'coming_soon_2': 'ಮೊಲವನ್ನು ಕಾಪಾಡಿದ ಆನೆ',
          // Search
          'search_placeholder': 'ಕಥೆಗಳು, ಪಾತ್ರಗಳು ಅಥವಾ ಸದ್ಗುಣಗಳನ್ನು ಹುಡುಕಿ...',
          'search_virtues_label': 'ಸದ್ಗುಣಗಳು',
          'search_characters_label': 'ಪಾತ್ರಗಳು',
          'search_festivals_label': 'ಹಬ್ಬಗಳು',
          'search_no_results':
              'ಯಾವುದೇ ಕಥೆಗಳು ಸಿಗಲಿಲ್ಲ — ಬೇರೆ ಸದ್ಗುಣ ಅಥವಾ ಪಾತ್ರವನ್ನು ಪ್ರಯತ್ನಿಸಿ!',
          'search_browse_by_virtue': 'ಸದ್ಗುಣದ ಮೂಲಕ ಬ್ರೌಸ್ ಮಾಡಿ',
          'char_bahubali': 'ಬಾಹುಬಲಿ',
          'char_bharata': 'ಭರತ',
          'char_rishabhanatha': 'ಋಷಭನಾಥ',
          'char_brahmi': 'ಬ್ರಾಹ್ಮಿ',
          'char_sundari': 'ಸುಂದರಿ',
          'char_chavundaraya': 'ಚಾಮುಂಡರಾಯ',
          'char_gullakayajji': 'ಗುಳ್ಳಕಾಯಜ್ಜಿ',
          'festival_mahamastakabhisheka': 'ಮಹಾಮಸ್ತಕಾಭಿಷೇಕ',
          'festival_paryushan': 'ಪರ್ಯುಷಣ',
          'festival_mahavir_jayanti': 'ಮಹಾವೀರ ಜಯಂತಿ',
          'festival_diwali': 'ದೀಪಾವಳಿ',
          // Profile
          'profile_no_progress':
              'ನೀವು ಇನ್ನೂ ಯಾವುದೇ ಕಥೆಯನ್ನು ಮುಗಿಸಿಲ್ಲ. ನಿಮ್ಮ ಪ್ರಗತಿಯನ್ನು ಇಲ್ಲಿ ನೋಡಲು ಒಂದು ಕಥೆ ಓದಿ!',
          'back_to_home': 'ಮುಖಪುಟಕ್ಕೆ ಹಿಂತಿರುಗಿ',
          'score_label': 'ಅಂಕ',
          'profile_edit_name': 'ಹೆಸರು ಬದಲಿಸಿ',
          'profile_name_hint': 'ಹೆಸರು ನಮೂದಿಸಿ',
          'default_child_name': 'ಎಳೆಯ ಕಲಿಕಾರ',
          'level_beginner_seeker': 'ಹೊಸ ಸಾಧಕ',
          'level_story_explorer': 'ಕಥಾ ಅನ್ವೇಷಕ',
          'level_wisdom_keeper': 'ಜ್ಞಾನ ಪಾಲಕ',
          'stat_stories_completed': 'ಪೂರ್ಣಗೊಂಡ ಕಥೆಗಳು',
          'stat_total_points': 'ಒಟ್ಟು ಅಂಕಗಳು',
          'stat_current_streak': 'ಪ್ರಸ್ತುತ ಸ್ಟ್ರೀಕ್',
          'badges_title': 'ಬ್ಯಾಡ್ಜ್‌ಗಳು',
          'history_title': 'ಕಥೆಯ ಇತಿಹಾಸ',
          'choose_avatar': 'ಅವತಾರ ಆಯ್ಕೆಮಾಡಿ',
          // Badges
          'badge_first_story_title': 'ಮೊದಲ ಕಥೆ',
          'badge_first_story_desc':
              'ನಿಮ್ಮ ಮೊದಲ ಕಥೆ ಮತ್ತು ರಸಪ್ರಶ್ನೆಯನ್ನು ಪೂರ್ಣಗೊಳಿಸಿ.',
          'badge_perfect_score_title': 'ಪರಿಪೂರ್ಣ ಅಂಕ',
          'badge_perfect_score_desc': 'ಯಾವುದೇ ರಸಪ್ರಶ್ನೆಯಲ್ಲಿ ಪೂರ್ಣ ಅಂಕ ಗಳಿಸಿ.',
          'badge_streak_3_title': '3 ದಿನಗಳ ಸ್ಟ್ರೀಕ್',
          'badge_streak_3_desc': 'ಸತತ 3 ದಿನಗಳ ಕಾಲ ಆ್ಯಪ್ ತೆರೆಯಿರಿ.',
          'badge_streak_7_title': '7 ದಿನಗಳ ಸ್ಟ್ರೀಕ್',
          'badge_streak_7_desc': 'ಸತತ 7 ದಿನಗಳ ಕಾಲ ಆ್ಯಪ್ ತೆರೆಯಿರಿ.',
          'badge_quiz_master_title': 'ರಸಪ್ರಶ್ನೆ ಪರಿಣತ',
          'badge_quiz_master_desc': '3 ರಸಪ್ರಶ್ನೆಗಳಲ್ಲಿ ಪೂರ್ಣ ಅಂಕ ಗಳಿಸಿ.',
          'badge_polyglot_title': 'ಬಹುಭಾಷಾ ಪರಿಣತ',
          'badge_polyglot_desc': 'ಎಲ್ಲಾ 3 ಭಾಷೆಗಳಲ್ಲಿ ಒಂದು ಕಥೆಯನ್ನು ಪೂರ್ಣಗೊಳಿಸಿ.',
          'badge_early_bird_title': 'ಬೆಳಗಿನ ಹಕ್ಕಿ',
          'badge_early_bird_desc': 'ಬೆಳಿಗ್ಗೆ 9 ಗಂಟೆಯ ಮೊದಲು ಒಂದು ಕಥೆ ಓದಿ.',
          'badge_night_owl_title': 'ರಾತ್ರಿ ಹಕ್ಕಿ',
          'badge_night_owl_desc': 'ರಾತ್ರಿ 8 ಗಂಟೆಯ ನಂತರ ಒಂದು ಕಥೆ ಓದಿ.',
          'badge_unlocked': 'ಬ್ಯಾಡ್ಜ್ ಅನ್‌ಲಾಕ್ ಆಗಿದೆ!',
          // Streak toast
          'streak_toast_title': 'ಸ್ಟ್ರೀಕ್!',
          'streak_toast_message': '@days ದಿನಗಳ ಸ್ಟ್ರೀಕ್! ಮುಂದುವರಿಸಿ!',
          // Settings
          'settings_title': 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
          'settings_language': 'ಡೀಫಾಲ್ಟ್ ಭಾಷೆ',
          'settings_text_size': 'ಓದುಗ ಪಠ್ಯ ಗಾತ್ರ',
          'text_size_small': 'ಚಿಕ್ಕದು',
          'text_size_medium': 'ಮಧ್ಯಮ',
          'text_size_large': 'ದೊಡ್ಡದು',
          'settings_audio_narration': 'ಆಡಿಯೋ ನಿರೂಪಣೆ',
          'settings_autoplay': 'ಪುಟ ತಿರುಗಿಸಿದಾಗ ಸ್ವಯಂ ಪ್ಲೇ',
          'settings_background_music': 'ಹಿನ್ನೆಲೆ ಸಂಗೀತ',
          'settings_reset_progress': 'ಪ್ರಗತಿ ಮರುಹೊಂದಿಸಿ',
          'settings_reset_confirm_title': 'ಎಲ್ಲಾ ಪ್ರಗತಿಯನ್ನು ಮರುಹೊಂದಿಸುವುದೇ?',
          'settings_reset_confirm_message':
              'ಇದು ಪೂರ್ಣಗೊಂಡ ಕಥೆಗಳು, ಅಂಕಗಳು, ಬ್ಯಾಡ್ಜ್‌ಗಳು ಮತ್ತು ನಿಮ್ಮ ಸ್ಟ್ರೀಕ್ ಅನ್ನು ಅಳಿಸುತ್ತದೆ. ಇದನ್ನು ಹಿಂತಿರುಗಿಸಲಾಗುವುದಿಲ್ಲ.',
          'settings_reset_confirm_button': 'ಮರುಹೊಂದಿಸಿ',
          'settings_version': 'ಆವೃತ್ತಿ',
          'settings_credits': 'ಎಳೆಯ ಜೈನ ಕಲಿಕಾರ್ಥಿಗಳಿಗಾಗಿ ಪ್ರೀತಿಯಿಂದ ರಚಿಸಲಾಗಿದೆ.',
          // Glossary
          'words_learned_title': 'ನಾನು ಕಲಿತ ಪದಗಳು',
          'words_learned_empty':
              'ಓದುವಾಗ ಯಾವುದೇ ಅಡಿಗೆರೆ ಇರುವ ಪದವನ್ನು ಟ್ಯಾಪ್ ಮಾಡಿ ಅದರ ಅರ್ಥ ತಿಳಿಯಿರಿ!',
          'words_learned_count': 'ನೀವು @total ರಲ್ಲಿ @count ಪದಗಳನ್ನು ಕಲಿತಿದ್ದೀರಿ',
          // Narration
          'narration_unavailable_title': 'ನಿರೂಪಣೆ ಶೀಘ್ರದಲ್ಲಿ',
          'narration_unavailable_message':
              'ಈ ಕಥೆಗೆ ಇನ್ನೂ ಧ್ವನಿ ಮುದ್ರಣ ಆಗಿಲ್ಲ.',
          // Share
          'share_button': 'ನನ್ನ ಫಲಿತಾಂಶ ಹಂಚಿಕೊಳ್ಳಿ',
          'share_card_heading': 'ಕಥೆ ಪೂರ್ಣಗೊಂಡಿದೆ',
          'share_card_message':
              '@name ಅವರು ಥೀರ್ತು ಜೈನ ಕಥೆಗಳಲ್ಲಿ @total ರಲ್ಲಿ @score ಅಂಕ ಗಳಿಸಿದ್ದಾರೆ!',
          'share_failed_title': 'ಹಂಚಿಕೊಳ್ಳಲಾಗಲಿಲ್ಲ',
          'share_failed_message':
              'ನಿಮ್ಮ ಕಾರ್ಡ್ ಮಾಡುವಾಗ ತೊಂದರೆಯಾಯಿತು. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
          // Parent zone
          'parent_zone': 'ಪೋಷಕರ ವಲಯ',
          'pin_setup_title': 'ಪೋಷಕರ ಪಿನ್ ರಚಿಸಿ',
          'pin_setup_subtitle':
              'ಈ ಭಾಗವನ್ನು ದೊಡ್ಡವರಿಗಷ್ಟೇ ಇರಿಸಲು 4 ಅಂಕಿಯ ಪಿನ್ ಆಯ್ಕೆಮಾಡಿ.',
          'pin_enter_title': 'ಪೋಷಕರ ಪಿನ್ ನಮೂದಿಸಿ',
          'pin_enter_subtitle': 'ಮುಂದುವರಿಯಲು ನಿಮ್ಮ 4 ಅಂಕಿಯ ಪಿನ್ ನಮೂದಿಸಿ.',
          'pin_label': 'ಪಿನ್',
          'pin_new_label': 'ಹೊಸ ಪಿನ್',
          'pin_confirm_label': 'ಪಿನ್ ಖಚಿತಪಡಿಸಿ',
          'pin_set_button': 'ಪಿನ್ ಹೊಂದಿಸಿ',
          'pin_unlock_button': 'ಅನ್‌ಲಾಕ್ ಮಾಡಿ',
          'pin_error_length': 'ದಯವಿಟ್ಟು 4 ಅಂಕಿ ನಮೂದಿಸಿ.',
          'pin_error_mismatch': 'ಆ ಪಿನ್‌ಗಳು ಹೊಂದಿಕೆಯಾಗುತ್ತಿಲ್ಲ.',
          'pin_error_wrong': 'ತಪ್ಪಾದ ಪಿನ್. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
          'pin_forgot_link': 'ಪಿನ್ ಮರೆತಿರಾ?',
          'pin_forgot_title': 'ಪಿನ್ ಮರುಹೊಂದಿಸುವುದೇ?',
          'pin_forgot_message':
              'ಪಿನ್ ಅಳಿಸಿದರೆ ಮಗುವಿನ ಎಲ್ಲಾ ಪ್ರಗತಿಯೂ ಅಳಿಸಿಹೋಗುತ್ತದೆ, ಹಾಗಾಗಿ ಇದನ್ನು ಬೀಗ ತೆರೆಯುವ ದಾರಿಯಾಗಿ ಬಳಸಲಾಗದು. ಮುಂದುವರಿಯುವುದೇ?',
          'pin_forgot_confirm': 'ಎಲ್ಲವನ್ನೂ ಮರುಹೊಂದಿಸಿ',
          // Family dashboard
          'family_dashboard': 'ಕುಟುಂಬ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್',
          'dash_overview': 'ಅವಲೋಕನ',
          'dash_total_reading': 'ಒಟ್ಟು ಓದು',
          'dash_stories_completed': 'ಪೂರ್ಣಗೊಂಡ ಕಥೆಗಳು',
          'dash_current_streak': 'ಪ್ರಸ್ತುತ ಸ್ಟ್ರೀಕ್',
          'dash_longest_streak': 'ಅತಿ ಉದ್ದದ ಸ್ಟ್ರೀಕ್',
          'dash_most_read_language': 'ಹೆಚ್ಚು ಓದುವ ಭಾಷೆ',
          'dash_quiz_scores': 'ಕಾಲಕ್ರಮೇಣ ರಸಪ್ರಶ್ನೆ ಅಂಕಗಳು',
          'dash_no_quizzes': 'ಇನ್ನೂ ಯಾವುದೇ ರಸಪ್ರಶ್ನೆ ಪೂರ್ಣಗೊಂಡಿಲ್ಲ.',
          'dash_story_history': 'ಪೂರ್ಣಗೊಂಡ ಕಥೆಗಳು',
          'dash_no_stories': 'ಇನ್ನೂ ಯಾವುದೇ ಕಥೆ ಪೂರ್ಣಗೊಂಡಿಲ್ಲ.',
          'dash_words_learned': 'ಕಲಿತ ಶಬ್ದಕೋಶ ಪದಗಳು',
          'dash_no_words': 'ಇನ್ನೂ ಯಾವುದೇ ಪದವನ್ನು ಟ್ಯಾಪ್ ಮಾಡಿಲ್ಲ.',
          'dash_controls': 'ಪೋಷಕರ ನಿಯಂತ್ರಣಗಳು',
          'dash_daily_limit': 'ದೈನಂದಿನ ಓದಿನ ಗುರಿ',
          'dash_daily_limit_off': 'ಯಾವುದೇ ದೈನಂದಿನ ಗುರಿ ಇಲ್ಲ.',
          'dash_daily_limit_progress': 'ಇಂದು @limit ರಲ್ಲಿ @done ನಿಮಿಷ ಓದಲಾಗಿದೆ',
          'dash_limit_none': 'ಆಫ್',
          'dash_limit_minutes': '@m ನಿಮಿಷ',
          'dash_lock_language': 'ಭಾಷೆ ಲಾಕ್ ಮಾಡಿ',
          'dash_lock_language_hint':
              'ಮಗು ಓದುವ ಭಾಷೆಯನ್ನು ಬದಲಾಯಿಸದಂತೆ ತಡೆಯುತ್ತದೆ.',
          // Quiz
          'quiz_title': 'ಕಥೆಯ ರಸಪ್ರಶ್ನೆ',
          'quiz_question_label': 'ಪ್ರಶ್ನೆ',
          'quiz_correct': 'ಸರಿ ಉತ್ತರ!',
          'quiz_wrong': 'ಅಯ್ಯೋ, ಸರಿಯಲ್ಲ!',
          'quiz_your_score': 'ನಿಮ್ಮ ಅಂಕ',
          'quiz_great_job': 'ಭೇಷ್, ಪುಟ್ಟ ಸಾಧಕ!',
          'quiz_play_again': 'ಮತ್ತೆ ಆಡಿ',
          'quiz_q1': 'ಕಥೆಯಲ್ಲಿ ಇಬ್ಬರು ರಾಜಕುಮಾರ ಸಹೋದರರು ಯಾರು?',
          'quiz_q1_a': 'ರಾಮ ಮತ್ತು ಲಕ್ಷ್ಮಣ',
          'quiz_q1_b': 'ಭರತ ಮತ್ತು ಬಾಹುಬಲಿ',
          'quiz_q1_c': 'ಅಶೋಕ ಮತ್ತು ಚಂದ್ರಗುಪ್ತ',
          'quiz_q1_d': 'ಲವ ಮತ್ತು ಕುಶ',
          'quiz_q2':
              'ಯುದ್ಧ ಮಾಡುವ ಬದಲು, ಯಾರು ಶ್ರೇಷ್ಠ ಎಂದು ಸಹೋದರರು ಹೇಗೆ ನಿರ್ಧರಿಸಿದರು?',
          'quiz_q2_a': 'ಮೂರು ಶಾಂತಿಯುತ, ರಕ್ತರಹಿತ ಆಟಗಳನ್ನು ಆಡಿ',
          'quiz_q2_b': 'ಯಾರ ಬಳಿ ಹೆಚ್ಚು ಚಿನ್ನವಿದೆ ಎಂದು ನೋಡಿ',
          'quiz_q2_c': 'ಉದ್ದದ ಓಟ ಓಡಿ',
          'quiz_q2_d': 'ತಂದೆಯನ್ನು ನಿರ್ಧರಿಸಲು ಕೇಳಿ',
          'quiz_q3':
              'ಕುಸ್ತಿಯಲ್ಲಿ ಭರತನನ್ನು ಎತ್ತರಕ್ಕೆ ಎತ್ತಿದಾಗ ಬಾಹುಬಲಿ ಏನು ಮಾಡಿದನು?',
          'quiz_q3_a': 'ಅವನನ್ನು ನದಿಗೆ ಎಸೆದನು',
          'quiz_q3_b': 'ತಾನೇ ಹೊಸ ಚಕ್ರವರ್ತಿ ಎಂದು ಕೂಗಿದನು',
          'quiz_q3_c': 'ಅವನನ್ನು ನಿಧಾನವಾಗಿ ನೆಲಕ್ಕೆ ಇಳಿಸಿದನು',
          'quiz_q3_d': 'ಸೈನಿಕರಿಗೆ ಜಯಕಾರ ಹಾಕಲು ಹೇಳಿದನು',
          'quiz_q4': 'ತನ್ನ ಅಣ್ಣನನ್ನು ನಿಧಾನವಾಗಿ ಕೆಳಗಿಳಿಸಿದ ನಂತರ ಬಾಹುಬಲಿ ಏನು ಮಾಡಿದನು?',
          'quiz_q4_a': 'ಅವನು ಜಗತ್ತಿನ ಚಕ್ರವರ್ತಿಯಾದನು',
          'quiz_q4_b': 'ಅವನು ತನ್ನ ಕಿರೀಟವನ್ನು ಬಿಟ್ಟು ಕಾಡಿಗೆ ಹೋದನು',
          'quiz_q4_c': 'ಅವನು ಅರ್ಧ ರಾಜ್ಯವನ್ನು ಕೇಳಿದನು',
          'quiz_q4_d': 'ಅವನು ವಿಶ್ರಾಂತಿಗಾಗಿ ಅರಮನೆಗೆ ಮರಳಿದನು',
          'quiz_q5': 'ಇಂದು ಬಾಹುಬಲಿಯ ಬೃಹತ್ ಪ್ರತಿಮೆ ಎಲ್ಲಿ ನಿಂತಿದೆ?',
          'quiz_q5_a': 'ಅಯೋಧ್ಯೆ',
          'quiz_q5_b': 'ಪೋದನಪುರ',
          'quiz_q5_c': 'ಶ್ರವಣಬೆಳಗೊಳ',
          'quiz_q5_d': 'ದೆಹಲಿ',
        },
      };
}

class LanguageService extends GetxService {
  static const Locale english = Locale('en', 'US');
  static const Locale hindi = Locale('hi', 'IN');
  static const Locale kannada = Locale('kn', 'IN');
  static const _keyLocaleCode = 'settings_locale_code';

  /// Cycle order for the language toggle, and the order shown in its menu.
  static const List<Locale> supported = [english, hindi, kannada];

  static const Map<String, String> labels = {
    'en': 'English',
    'hi': 'हिंदी',
    'kn': 'ಕನ್ನಡ',
  };

  late SharedPreferences _prefs;
  final Rx<Locale> currentLocale = english.obs;

  Future<LanguageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    final storedCode = _prefs.getString(_keyLocaleCode);
    if (storedCode != null) {
      currentLocale.value = supported.firstWhere(
        (l) => l.languageCode == storedCode,
        orElse: () => english,
      );
    }
    return this;
  }

  bool get isHindi => currentLocale.value.languageCode == 'hi';
  bool get isKannada => currentLocale.value.languageCode == 'kn';

  String get currentLabel =>
      labels[currentLocale.value.languageCode] ?? 'English';

  /// Advances English → Hindi → Kannada → English.
  void cycleLanguage() {
    final index = supported.indexWhere(
      (l) => l.languageCode == currentLocale.value.languageCode,
    );
    setLanguage(supported[(index + 1) % supported.length]);
  }

  /// Kept as an alias so existing callers keep working.
  void toggleLanguage() => cycleLanguage();

  void setLanguage(Locale locale) {
    currentLocale.value = locale;
    Get.updateLocale(locale);
    _prefs.setString(_keyLocaleCode, locale.languageCode);
  }
}
