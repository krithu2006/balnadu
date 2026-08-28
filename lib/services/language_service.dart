import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_service.dart';
import '../data/parshvanath_translations.dart';

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
    'en_US': {
      ...parshvanathEnglish,
      'app_title': 'Balnadu',
      'profile_switch_title': 'Switch Profile',
      'profile_add_new': 'Add New Profile',
      'profile_limit_reached': 'Profile limit reached',
      'profile_active': 'Active profile',
      'profile_create_title': 'Create New Profile',
      'profile_create_name': 'Child\'s name',
      'profile_create_action': 'Create Profile',
      'profile_switch_hint': 'Double-tap your avatar to switch profiles',
      'profile_switched_title': 'Profile switched',
      'profile_quick_switch_single':
          'Create another profile to switch quickly.',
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
      'bahubali_title': 'Bahubali — The Prince Who Conquered His Pride',
      'bahubali_short_title': 'Bahubali',
      'bahubali_subtitle': 'The Prince Who Conquered His Pride',
      'bahubali_desc':
          'Two brothers, three peaceful contests, and the towering statue at Shravanabelagola.',
      'bahubali_story_desc':
          'Rishabhadeva, two brothers, three peaceful contests, and the victory over pride.',
      'shravanabelagola_title': 'Shravanabelagola',
      'shravanabelagola_subtitle': 'The Story of the Great Statue',
      'shravanabelagola_desc':
          'A mother’s wish, a divine sign, and the miracle of the great statue.',
      // Chapters
      'chapter1_title': 'The Kingdom Divided',
      'chapter2_title': 'Two Brothers, One Choice',
      'chapter3_title': 'The Three Peaceful Contests',
      'chapter4_title': 'The Change of Heart',
      'chapter5_title': 'The Path to Peace',
      'chapter6_title': 'The Giant of Shravanabelagola',
      'shravanabelagola_chapter1_title': 'The Dream and the Hill',
      'shravanabelagola_chapter2_title': 'The Milk Miracle',
      // Scene titles
      'scene1_title': 'The Dance That Ended',
      'scene2_title': "A Father's Farewell",
      'scene3_title': 'The Wheel That Stopped',
      'scene4_title': 'The Message to the Brothers',
      'scene5_title': "Bahubali's Answer",
      'scene6_title': 'A Wiser Way — The Staring Contest',
      'scene7_title': 'The Water Fight',
      'scene8_title': 'The Wrestling Match',
      'scene9_title': '"What Am I Doing?"',
      'scene10_title': 'The Chakra That Would Not Strike',
      'scene11_title': 'A Year of Stillness',
      'scene12_title': 'Step Down from the Elephant',
      'scene13_title': "Bharata's Ring",
      'scene14_title': "Chavundaraya's Search",
      'scene15_title': 'The Arrow and the Hill',
      'scene16_title': 'Twelve Years of Carving',
      'scene17_title': "The Grandmother's Little Pot",
      // Scene text
      'bahubali_scene1':
          'Long ago in the city of Ayodhya, there lived a great king named Rishabhadeva. One day he invited a famous dancer named Neelanjana to perform in his court. She danced beautifully — but suddenly, in the middle of her dance, she fell down and died. The king sat very still. "If life can end so quickly," he thought, "then what am I really holding on to?"',
      'bahubali_scene2':
          'King Rishabhadeva decided to give up his throne and become a monk. He became Rishabhanatha, the very first Tirthankara of Jainism. Before leaving, he divided his kingdom among his children. His eldest son Bharata received Ayodhya in the north. His strong son Bahubali received Podanapura in the south. His other ninety-eight sons each received smaller lands. His daughters, Brahmi and Sundari, chose to follow their father\'s path.',
      'bahubali_scene3':
          'Bharata was a brave warrior, but he wanted more and more. One day a magical spinning wheel called the Ratna Chakra appeared in his armoury. Whichever king Bharata pointed it at, that king was defeated. Bharata conquered land after land until he was the greatest emperor of all. But when he returned home in victory, the Chakra suddenly stopped at his palace gate and refused to enter.',
      'bahubali_scene4':
          'The ministers explained, "Great King, you are not yet a complete emperor. Your own brothers still rule their own lands." So Bharata sent a message to all his brothers: "Bow to me and accept me as your king — or prepare for war." Ninety-eight brothers read the message and felt sad. They thought, "Why fight our own brother for a kingdom that will not last?" They gave up their lands and went to join their father as monks.',
      'bahubali_scene5':
          'The same message reached Bahubali in Podanapura. He read it and stood tall. "If my brother had asked me with love, I would have given him my whole kingdom happily," he said. "But he asks with pride, not love. If he says bow down or fight — then I am ready to fight." Soon two great armies stood facing each other, ready for battle.',
      'bahubali_scene6':
          'The ministers of both kingdoms met and worried. "If these two mighty brothers fight, thousands of innocent soldiers will die for nothing." So they made a wise plan: three contests between the brothers alone, with no weapons at all. The winner would win everything. The first was Drishti Yuddha — a staring contest. They stared into each other\'s eyes without blinking. Bahubali\'s gaze never wavered, and Bharata blinked first.',
      'bahubali_scene7':
          "Next came Jala Yuddha — the water fight. Standing deep in a lake, each brother splashed water at the other's face. Whoever gave up first would lose. The water Bharata threw only reached Bahubali's chest and hardly touched his face. But when Bahubali splashed, the water came with such force that Bharata sank down into the lake. Bahubali had won again.",
      'bahubali_scene8':
          "The last contest was Malla Yuddha — wrestling. At first the two brothers were evenly matched. But then Bahubali remembered how his ninety-eight brothers had lost their kingdoms because of Bharata's pride, and he fought with all his might. Bharata grew tired. Bahubali lifted his elder brother high above his head with both arms. The watching crowd gasped — surely this was the end for Bharata.",
      'bahubali_scene9':
          'Holding his brother in the air, a thought suddenly struck Bahubali. What am I doing? He thought: "My father gave up this kingdom willingly. My brothers gave it up too. And I am about to kill my own elder brother — for land that none of them even wanted." Filled with sorrow, Bahubali gently lowered Bharata safely to the ground. Then he stood completely still, lost in thought.',
      'bahubali_scene10':
          'Bharata felt ashamed and angry at losing in front of everyone. Breaking the rule of no weapons, he hurled his magical Ratna Chakra at Bahubali, who was still lost in thought. But the Chakra could never harm someone of its master\'s own blood. It circled Bahubali three times and came to rest quietly beside him. Bharata finally understood his mistake and apologised. Bahubali said, "I do not want this worldly life any more." He gave his kingdom to Bharata, removed his royal clothes, and walked into the forest.',
      'bahubali_scene11':
          'Bahubali wanted to reach true wisdom. But he did not go to his father\'s ashram, because there he would have to bow to his ninety-eight younger brothers, who had become monks before him. That thought sat quietly inside him. So he stood alone in one place and meditated. He stood so still, for a whole year, that creepers grew up around his legs and anthills rose around his feet. Still, true wisdom did not come.',
      'bahubali_scene12':
          'Rishabhanatha saw all this from far away and sent Bahubali\'s sisters, Brahmi and Sundari. They came and said gently, "Brother, step down from the elephant, and wisdom will come to you." Bahubali opened his eyes and looked down to see what elephant he stood upon. Then he understood. The elephant was his own pride — his refusal to bow to his younger brothers, and his belief that he stood on Bharata\'s land. The moment he let that pride go, pure wisdom filled him at last.',
      'bahubali_scene13':
          'Bharata ruled as emperor for many years. One day, while dressing in his room, a ring slipped from his finger. He looked at that bare finger and thought it looked plain and ugly. So he removed his ornaments one by one — and saw his own ageing body underneath. He realised that it was only the jewels that had made him look beautiful, and that his body was slowly fading like everything else. Bharata too gave up his kingdom, became a monk, and found peace.',
      'bahubali_scene14':
          'Thousands of years later, in Karnataka, there lived a minister named Chavundaraya. One day his mother Kalaladevi heard a monk tell Bahubali\'s story, and how a great golden statue of him once stood in Podanapura. She longed to see such a statue with her own eyes. To honour his mother\'s wish, Chavundaraya set out to find it, and one night he camped at a place called Shravanabelagola.',
      'bahubali_scene15':
          'That night, both mother and son had the same dream. The Jain goddess Padmavati appeared and told Chavundaraya, "Shoot an arrow from where you stand. Where it lands, you will find Bahubali." In the morning he shot his arrow. It flew across the valley and struck the great hill of Vindhyagiri — and in that moment, Chavundaraya saw a vision of Bahubali standing tall in the rock itself.',
      'bahubali_scene16':
          'Chavundaraya began the great work at once. Under a master sculptor named Arishtanemi, many skilled artists carved the hill for twelve long years. In the year 981, the statue was finished — fifty-seven feet tall, carved from a single stone, standing peacefully with vines curling around its legs. But when Chavundaraya saw the beautiful statue he had built, his heart filled with pride.',
      'bahubali_scene17':
          'A grand ceremony called Mahamastakabhisheka began. Priests poured pot after pot of milk over the statue — but not a drop flowed past Bahubali\'s waist. Then a poor old grandmother named Gullakayajji stepped forward with one tiny pot of milk. People laughed at her. But when she poured it, the milk flowed all the way down and bathed Bahubali\'s feet. Chavundaraya understood at once: it was his pride that had blocked the milk. Even today, this great ceremony is held once every twelve years.',
      // Comic Reader captions & dialogue — English only for now. Hindi and
      // Kannada can be added later by populating those locale maps with
      // these same keys; until then `.tr` falls back to English here.
      //
      // Keys read comic_p<page>_<zone>_<slot>, where zone is t/m/b for the
      // top, middle and bottom panel of that page. 14 pages x 3 panels.
      // ---- Chapter 1: The Kingdom Divided ----
      'comic_p1_t_c1':
          'Long ago, in the golden court of Ayodhya, a dancer named Neelanjana began to dance.',
      'comic_p1_t_b1_name': 'King Rishabhadeva',
      'comic_p1_t_b1_line': 'Beautiful! Let the music play on.',
      'comic_p1_m_c1': 'Mid-step... she went still. Forever.',
      'comic_p1_b_c1':
          'The whole court gasped. But the king could not look away.',
      'comic_p1_b_b1_name': 'King Rishabhadeva',
      'comic_p1_b_b1_line':
          'If a life can end that quickly... what am I really holding on to?',
      'comic_p2_t_c1': 'That very day, King Rishabhadeva made his choice.',
      'comic_p2_t_b1_name': 'Rishabhadeva',
      'comic_p2_t_b1_line':
          'I have ruled a kingdom. Now I will conquer something harder — myself.',
      'comic_p2_m_c1':
          'He laid down his crown and became the monk Rishabhanatha.',
      'comic_p2_b_c1':
          'But first he divided his lands — Ayodhya for Bharata, Podanapura for mighty Bahubali.',
      'comic_p2_b_b1_name': 'Rishabhanatha',
      'comic_p2_b_b1_line': 'Rule with wisdom, my sons.',
      'comic_p3_t_c1':
          "Years passed. Bharata's magical Ratna Chakra rolled ahead of his army, and kingdom after kingdom bowed.",
      'comic_p3_m_c1':
          'Six great campaigns. Not one army could stand against the glowing wheel.',
      'comic_p3_b_c1':
          'Then, at his own palace gate, the Chakra stopped dead — and would not go in.',
      'comic_p3_b_b1_name': 'Bharata',
      'comic_p3_b_b1_line': 'Why do you defy me NOW, of all moments?',
      // ---- Chapter 2: Two Brothers, One Choice ----
      'comic_p4_t_c1': 'His ministers knew exactly why.',
      'comic_p4_t_b1_name': 'Royal Minister',
      'comic_p4_t_b1_line':
          'No wheel will enter, great king, while your ninety-nine brothers still rule as kings.',
      'comic_p4_m_c1': 'So Bharata sent the same message to every one of them.',
      'comic_p4_m_b1_name': 'Bharata',
      'comic_p4_m_b1_line': 'Bow to me as your emperor — or prepare for war!',
      'comic_p4_b_c1':
          'Ninety-eight brothers laid down their crowns rather than fight their own family.',
      'comic_p5_t_c1': 'One brother did not.',
      'comic_p5_m_c1':
          "In Podanapura, Bahubali read his brother's message twice.",
      'comic_p5_m_b1_name': 'Bahubali',
      'comic_p5_m_b1_line':
          "Ask me with love, and I'd give you everything. Demand it with pride — and I will not kneel.",
      'comic_p5_b_c1':
          'Two enormous armies gathered on the plain, waiting for the order to charge.',
      // ---- Chapter 3: The Three Peaceful Contests ----
      'comic_p6_t_c1':
          'Then the ministers of both armies stepped into the space between them.',
      'comic_p6_t_b1_name': 'Royal Minister',
      'comic_p6_t_b1_line':
          'Why should thousands die for two brothers? Let them settle it themselves!',
      'comic_p6_m_c1':
          'So it was agreed — three contests, no weapons, no armies. First: the staring contest.',
      'comic_p6_b_c1':
          "Bharata's eyes stung, watered, and blinked. Bahubali's never did. One to Bahubali.",
      'comic_p6_b_b1_name': 'Crowd',
      'comic_p6_b_b1_line': 'Not one blink! How does he DO that?',
      'comic_p7_t_c1':
          'Next — the water fight, both brothers waist-deep in the lake.',
      'comic_p7_m_c1':
          "One mighty sweep of Bahubali's arm sent a wave crashing over Bharata.",
      'comic_p7_m_b1_name': 'Bharata',
      'comic_p7_m_b1_line': 'Enough — ENOUGH! You win!',
      'comic_p7_b_c1': 'Two to Bahubali. Now the last contest: wrestling.',
      'comic_p7_b_b1_name': 'Crowd',
      'comic_p7_b_b1_line': 'Whoever wins this one wins the whole empire!',
      // ---- Chapter 4: The Change of Heart ----
      'comic_p8_t_c1':
          'The brothers locked arms — and Bahubali lifted Bharata clean off the ground.',
      'comic_p8_t_b1_name': 'Crowd',
      'comic_p8_t_b1_line': "He's got him — it's OVER!",
      'comic_p8_m_c1':
          'High overhead, the emperor hung helpless. One throw would end everything.',
      'comic_p8_b_c1':
          'And there, with victory already in his hands, Bahubali stopped.',
      'comic_p8_b_b1_name': 'Bahubali',
      'comic_p8_b_b1_line':
          'What am I doing? Even Father walked away from this throne...',
      'comic_p9_t_c1':
          'Gently — so gently — he set his elder brother back down on his feet.',
      'comic_p9_m_c1':
          'But Bharata burned with shame, and hurled the sacred Ratna Chakra at his own brother.',
      'comic_p9_b_c1':
          "The wheel circled Bahubali once... and stopped. It would never strike its master's own blood.",
      'comic_p9_b_b1_name': 'Bahubali',
      'comic_p9_b_b1_line': 'Keep the kingdom, brother. I want no more of it.',
      // ---- Chapter 5: The Path to Peace ----
      'comic_p10_t_c1': 'Bahubali walked away from everything he had just won.',
      'comic_p10_m_c1':
          'He would not bow even to his younger brothers — so he stood alone, and meditated.',
      'comic_p10_b_c1':
          'A whole year passed. Vines curled up his legs and anthills rose around his feet.',
      'comic_p11_t_c1':
          'Then his sisters Brahmi and Sundari came to him with one gentle sentence.',
      'comic_p11_t_b1_name': 'Brahmi & Sundari',
      'comic_p11_t_b1_line':
          'Brother — step down from the elephant, and wisdom will come.',
      'comic_p11_m_c1':
          'The moment he let his pride go, true wisdom filled him at last.',
      'comic_p11_b_c1':
          "Years later, a ring slipped from Emperor Bharata's finger — and he saw a plain, ageing hand.",
      'comic_p11_b_b1_name': 'Bharata',
      'comic_p11_b_b1_line': 'It was never me they admired... only the gold.',
      // ---- Chapter 6: The Giant of Shravanabelagola ----
      'comic_p12_t_c1':
          'Centuries later, a minister named Chavundaraya sat with his mother, Kalaladevi.',
      'comic_p12_t_b1_name': 'Kalaladevi',
      'comic_p12_t_b1_line':
          'I wish, just once, to see Bahubali with my own eyes.',
      'comic_p12_m_c1':
          'So he set out to find a statue his mother had only ever heard of in stories.',
      'comic_p12_b_c1':
          'One night, the search brought them to a quiet hill town called Shravanabelagola.',
      'comic_p13_t_c1':
          'That night, mother and son dreamed the very same dream.',
      'comic_p13_t_b1_name': 'Goddess Padmavati',
      'comic_p13_t_b1_line':
          'Shoot an arrow from where you stand. There you will find Bahubali.',
      'comic_p13_m_c1':
          "At dawn, Chavundaraya's arrow flew — and struck the great hill of Vindhyagiri.",
      'comic_p13_b_c1':
          'For twelve years, master sculptor Arishtanemi and his artisans carved the living rock.',
      'comic_p14_t_c1':
          'In the year 981 it stood finished — fifty-seven feet tall, carved from a single stone.',
      'comic_p14_t_b1_name': 'Chavundaraya',
      'comic_p14_t_b1_line': 'Look... look what I have built.',
      'comic_p14_m_c1':
          "At the great ceremony, pot after pot of milk was poured — yet not a drop flowed past Bahubali's waist.",
      'comic_p14_m_c2':
          'Then a poor grandmother, Gullakayajji, stepped up with one tiny pot.',
      'comic_p14_m_b1_name': 'Crowd',
      'comic_p14_m_b1_line': 'Ha! What good will THAT little pot do?',
      'comic_p14_b_c1':
          "Her milk flowed all the way down, and bathed Bahubali's feet.",
      'comic_p14_b_b1_name': 'Chavundaraya',
      'comic_p14_b_b1_line': 'It was my own pride blocking the way, all along.',
      // Story Reader
      'page_label': 'Page',
      'chapter_complete_title': 'Chapter Complete!',
      'quiz_time_title': 'Quiz Time!',
      'quiz_time_subtitle': "Let's see what you remember!",
      'tap_to_continue': 'Tap to continue',
      // Home
      'story_meta_scenes': '@count Scenes',
      'story_meta_time': '@minutes min read',
      'story_meta_chapters': '@count Chapters',
      'stories_section': 'Stories',
      'streak_label': 'Streak',
      'chapters': 'Chapters',
      'scenes': 'Scenes',
      'min_read': 'min read',
      'comic_pages': 'Comic Pages',
      'story_detail_description':
          'Two brothers. Three peaceful contests. One great realization. And a statue that still inspires millions.',
      'read_story': 'Read Story',
      'read_story_description':
          'Experience the story in a traditional way with chapters and narration.',
      'read_comic': 'Read Comic',
      'read_comic_description':
          'Enjoy the story in comic book style with vivid artwork.',
      'continue_reading': 'Continue Reading',
      'resume_at_scene': 'Scene @n of @total',
      'start_over': 'Start Over',
      'comic_button': 'Comic',
      'continue_comic': 'Continue',
      'comic_page_progress': 'Page @n of @total',
      'comic_zoom_open': 'Open comic magnifier',
      'comic_zoom_close': 'Close comic magnifier',
      'comic_zoom_in': 'Zoom in',
      'comic_zoom_out': 'Zoom out',
      'story_progress_detail': 'Chapter @n • @percent%',
      'comic_progress_detail': 'Page @n • @percent%',
      'virtue_ahimsa': 'Ahimsa',
      'virtue_humility': 'Humility',
      'virtue_forgiveness': 'Forgiveness',
      'virtue_peace': 'Peace',
      'virtue_truth': 'Truth',
      'virtue_nonattachment': 'Non-attachment',
      'virtue_egoconquest': 'Conquering Ego',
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
      'char_rishabhadeva': 'Rishabhadeva',
      'char_brahmi': 'Brahmi',
      'char_sundari': 'Sundari',
      'char_chavundaraya': 'Chavundaraya',
      'char_gullakayajji': 'Gullakayajji',
      'char_neelanjana': 'Neelanjana',
      'char_kalaladevi': 'Kalaladevi',
      'char_padmavati': 'Padmavati',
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
      'badges_earned_count': 'Earned: @count of @total',
      'badges_empty':
          'No badges yet — read a story, finish a quiz, or open a comic to win your first one!',
      'view_all_badges': 'View All Badges',
      'all_badges_title': 'All Badges',
      'history_title': 'Story History',
      // Profile — journey redesign
      'profile_journey_title': 'Your Journey',
      'profile_journey_subtitle': 'Every step makes you grow!',
      'milestone_first_story': 'First Story',
      'milestone_first_quiz': 'First Quiz',
      'milestone_streak_3': '3-Day Streak',
      'milestone_first_badge': 'First Badge',
      'milestone_five_stories': '5 Stories',
      'profile_week_title': 'This Week',
      'profile_week_days': '@count / @goal reading days',
      'profile_week_start': 'Read today to start your week!',
      'profile_week_keep_going': 'Keep it up! You are doing great!',
      'profile_week_done': 'Weekly goal reached — wonderful!',
      'profile_next_goal_title': 'Next Goal',
      'goal_first_story': 'Finish your first story',
      'goal_streak_3': 'Build a 3-day streak',
      'goal_first_badge': 'Unlock your first badge',
      'goal_five_stories': 'Read five stories',
      'goal_all_badges': 'Collect every badge',
      'goal_all_done': 'Every goal complete — wonderful!',
      'profile_badge_shelf_title': 'Badge Shelf',
      'profile_badge_shelf_subtitle':
          'Collect badges and show your achievements!',
      'profile_badges_more': '+@count more',
      'view_all': 'View All',
      'profile_level': 'Level @level',
      'profile_xp': '@current / @total XP',
      'profile_words_subtitle': 'Jain words you have discovered.',
      'profile_words_count': '@count words',
      'profile_history_title': 'Reading History',
      'profile_history_subtitle': 'Your completed and recently read stories.',
      'profile_history_empty': 'No stories yet',
      'profile_history_reading': 'Reading now',
      'day_letter_1': 'M',
      'day_letter_2': 'T',
      'day_letter_3': 'W',
      'day_letter_4': 'T',
      'day_letter_5': 'F',
      'day_letter_6': 'S',
      'day_letter_7': 'S',
      'choose_avatar': 'Choose an Avatar',
      'avatar_upload': 'Upload from Gallery',
      'avatar_permission_title': 'Gallery access needed',
      'avatar_permission_message':
          'Allow photo access in your device settings to use your own picture.',
      'avatar_upload_failed_title': "Couldn't use that photo",
      'avatar_upload_failed_message': 'Please try another picture.',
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
      'badge_comic_explorer_title': 'Comic Explorer',
      'badge_comic_explorer_desc': 'Complete a comic in all 3 languages.',
      'badge_first_comic_title': 'First Comic',
      'badge_first_comic_desc': 'Read a comic all the way to the end.',
      'badge_page_turner_title': 'Page Turner',
      'badge_page_turner_desc': 'Turn 25 comic pages.',
      'badge_comic_fan_title': 'Comic Fan',
      'badge_comic_fan_desc': 'Finish a comic 3 times.',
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
      'settings_appearance': 'Appearance',
      'theme_light': 'Light',
      'theme_dark': 'Dark',
      'theme_system': 'System',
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
      // Settings — notifications
      'settings_notifications': 'Notifications',
      'settings_daily_reminder': 'Daily Reading Reminder',
      'settings_streak_risk_warning': 'Streak Risk Warning',
      'settings_notifications_hint':
          "Not turned on yet — these will send reminders once notifications are set up. Your choice is saved for then.",
      // Settings — reading preferences
      'settings_line_spacing': 'Line Spacing',
      'line_spacing_compact': 'Compact',
      'line_spacing_normal': 'Normal',
      'line_spacing_relaxed': 'Relaxed',
      'settings_dyslexia_font': 'Dyslexia-Friendly Font',
      'settings_dyslexia_font_hint':
          'Uses a typeface with wider, more distinct letters.',
      'settings_reading_preview_label': 'Preview',
      'settings_reading_preview_text':
          'The lotus opens petal by petal, patient and unhurried.',
      // Settings — data management
      'settings_data_management': 'Data Management',
      'settings_clear_cache': 'Clear Cache',
      'settings_clear_cache_hint':
          'Removes temporary files such as generated share images.',
      'settings_clear_cache_done': '@count temporary files removed.',
      'settings_clear_cache_empty': 'Cache was already empty.',
      'settings_export_data': 'Export My Data',
      'settings_export_data_hint':
          "Saves a copy of this child's progress as a JSON file you can keep.",
      'settings_export_data_failed': "Couldn't export your data",
      // Settings — help
      'settings_help_title': 'Help & FAQ',
      'settings_faq_q1': 'How do I switch languages?',
      'settings_faq_a1':
          'Open Settings and tap a language under Default Language, or use the language toggle inside a story.',
      'settings_faq_q2': 'How does the reading streak work?',
      'settings_faq_a2':
          'Open the app on consecutive days to build your streak. Missing a day resets it back to 1.',
      'settings_faq_q3': 'How do I set a daily reading limit?',
      'settings_faq_a3':
          'Open Parent Zone from the Profile tab, enter your PIN, then choose a daily reading target on the Family Dashboard.',
      'settings_faq_q4': 'I forgot my Parent PIN — what do I do?',
      'settings_faq_a4':
          'Tap "Forgot PIN?" on the Parent Zone screen. This resets the PIN, but it also clears the child\'s progress, so it can\'t be used to bypass the lock.',
      'settings_feedback': 'Send Feedback',
      'settings_feedback_hint': 'Email us your thoughts or report a problem.',
      'settings_feedback_subject': 'Balnadu Feedback',
      'settings_feedback_failed': "Couldn't open your email app",
      'settings_action_failed_message':
          'Something went wrong. Please try again.',
      // Glossary
      'words_learned_title': 'Words I Learned',
      'words_learned_empty':
          'Tap any underlined word while reading to learn what it means!',
      'words_learned_count': 'You have learned @count of @total words',
      // Narration
      'narration_start': 'Read this page aloud',
      'narration_stop': 'Stop reading aloud',
      'narration_unavailable_title': 'Narration unavailable',
      'narration_unavailable_message':
          'Narration voice unavailable for this language on your device.',
      // Share
      'share_button': 'Share My Result',
      'share_card_heading': 'Story Complete',
      'share_card_message': '@name scored @score/@total on Balnadu!',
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
      // Family dashboard — per-story breakdown
      'dash_by_story': 'By Story',
      'dash_reading_time': 'Reading time',
      'dash_status_label': 'Status',
      'dash_status_completed': 'Completed',
      'dash_status_in_progress': 'In progress',
      'dash_status_not_started': 'Not started yet',
      'dash_final_quiz_label': 'Final quiz',
      'dash_final_quiz_not_taken': 'Not taken yet',
      // Family dashboard — weekly activity
      'dash_weekly_activity_title': 'This Week',
      'dash_weekly_activity_hint':
          'Days the app was opened, most recent on the right.',
      'day_short_1': 'Mon',
      'day_short_2': 'Tue',
      'day_short_3': 'Wed',
      'day_short_4': 'Thu',
      'day_short_5': 'Fri',
      'day_short_6': 'Sat',
      'day_short_7': 'Sun',
      // Family dashboard — chapter quiz performance
      // Family dashboard — badges
      'dash_badges_title': 'Badges Earned',
      'dash_badges_none': 'No badges earned yet.',
      'dash_badge_earned_unknown': 'Earned',
      'dash_badge_earned_on': 'Earned @date',
      // Family dashboard — share report
      'dash_share_report_button': 'Share Progress Report',
      'dash_share_report_subject': 'Balnadu Progress Report',
      'dash_share_report_failed_title': "Couldn't create the report",
      'dash_share_report_footer': 'Shared from Balnadu',
      'dash_report_for': 'Progress report for @name',
      'dash_report_generated_on': 'Generated on @date',
      // Quiz
      'quiz_title': 'Story Quiz',
      'quiz_question_label': 'Question',
      'quiz_correct': 'Correct!',
      'quiz_wrong': 'Oops, not quite!',
      'quiz_your_score': 'Your Score',
      'quiz_great_job': 'Great job, little seeker!',
      'quiz_play_again': 'Play Again',
      'quiz_q1': 'Why did King Rishabhadeva decide to give up his kingdom?',
      'quiz_q1_a': 'He lost a war',
      'quiz_q1_b': 'He saw a dancer suddenly die and realised life is short',
      'quiz_q1_c': 'He was very old and tired',
      'quiz_q1_d': 'His sons asked him to',
      'quiz_q2': "What was the name of Bharata's magical spinning weapon?",
      'quiz_q2_a': 'Ratna Chakra',
      'quiz_q2_b': 'Sudarshan',
      'quiz_q2_c': 'Vajra',
      'quiz_q2_d': 'Trishul',
      'quiz_q3': "What did Bahubali's ninety-eight brothers decide to do?",
      'quiz_q3_a': 'They fought Bharata together',
      'quiz_q3_b': 'They ran away and hid',
      'quiz_q3_c': 'They gave up their kingdoms and became monks',
      'quiz_q3_d': 'They asked Bahubali for help',
      'quiz_q4': 'Instead of a war, how did the brothers settle their dispute?',
      'quiz_q4_a': 'By three peaceful contests with no weapons',
      'quiz_q4_b': 'By flipping a coin',
      'quiz_q4_c': 'By asking their father to decide',
      'quiz_q4_d': 'By dividing the land again',
      'quiz_q5': 'What happened during the water fight (Jala Yuddha)?',
      'quiz_q5_a': 'Both brothers gave up',
      'quiz_q5_b': 'Bharata sank into the water and lost',
      'quiz_q5_c': 'Bahubali fell first',
      'quiz_q5_d': 'It ended in a tie',
      'quiz_q6':
          'What did Bahubali do when he lifted Bharata high into the air?',
      'quiz_q6_a': 'He threw him down',
      'quiz_q6_b': 'He shouted that he had won',
      'quiz_q6_c': 'He gently set him back down safely',
      'quiz_q6_d': 'He carried him away',
      'quiz_q7':
          'What happened when Bharata threw the Ratna Chakra at Bahubali?',
      'quiz_q7_a': 'It circled him three times and stopped peacefully',
      'quiz_q7_b': 'It injured Bahubali',
      'quiz_q7_c': 'It flew away into the sky',
      'quiz_q7_d': 'It broke into pieces',
      'quiz_q8':
          'What did Bahubali\'s sisters mean by "step down from the elephant"?',
      'quiz_q8_a': 'He should get off a real elephant',
      'quiz_q8_b': 'He should stop meditating',
      'quiz_q8_c': 'He should let go of his pride',
      'quiz_q8_d': 'He should go home to his kingdom',
      'quiz_q9': 'How long did it take to carve the Gomateshwara statue?',
      'quiz_q9_a': 'One year',
      'quiz_q9_b': 'Five years',
      'quiz_q9_c': 'Twelve years',
      'quiz_q9_d': 'Fifty years',
      'quiz_q10': 'Why did the milk finally flow down the statue?',
      'quiz_q10_a': 'The priests brought more milk',
      'quiz_q10_b':
          'A humble old woman poured her small pot with pure devotion',
      'quiz_q10_c': 'The sculptors fixed a mistake',
      'quiz_q10_d': 'It rained heavily',
      'cq_b5_q1': 'Why did Bahubali not go to his father’s ashram?',
      'cq_b5_q1_a':
          'He would have to bow to his younger brothers who were monks',
      'cq_b5_q1_b': 'He could not find the way',
      'cq_b5_q1_c': 'The ashram was too far away',
      'cq_b5_q1_d': 'He wanted to return to his palace',
      'cq_b5_q2': 'How long did Bahubali stand and meditate?',
      'cq_b5_q2_a': 'One day',
      'cq_b5_q2_b': 'One month',
      'cq_b5_q2_c': 'A whole year',
      'cq_b5_q2_d': 'Twelve years',
      'cq_s2c1_q1': 'Who appeared in Chavundaraya’s dream?',
      'cq_s2c1_q1_a': 'A monk',
      'cq_s2c1_q1_b': 'Chavundaraya’s father',
      'cq_s2c1_q1_c': 'Bharata',
      'cq_s2c1_q1_d': 'The Jain goddess Padmavati',
      'cq_s2c1_q2': 'Which hill did Chavundaraya’s arrow strike?',
      'cq_s2c1_q2_a': 'Ayodhya Hill',
      'cq_s2c1_q2_b': 'Vindhyagiri Hill',
      'cq_s2c1_q2_c': 'Podanapura Hill',
      'cq_s2c1_q2_d': 'The forest hill',
      'cq_s2c2_q2': 'What was the grand ceremony called?',
      'cq_s2c2_q2_a': 'Mahamastakabhisheka',
      'cq_s2c2_q2_b': 'Jala Yuddha',
      'cq_s2c2_q2_c': 'Ratna Chakra',
      'cq_s2c2_q2_d': 'Drishti Yuddha',
      'cq_s2c2_q3': 'Who stepped forward with one tiny pot of milk?',
      'cq_s2c2_q3_a': 'Gullakayajji',
      'cq_s2c2_q3_b': 'Brahmi',
      'cq_s2c2_q3_c': 'Sundari',
      'cq_s2c2_q3_d': 'Padmavati',
      'final_s2_q7': 'How tall was the completed Gomateshwara statue?',
      'final_s2_q7_a': 'Twelve feet',
      'final_s2_q7_b': 'Thirty feet',
      'final_s2_q7_c': 'Fifty-seven feet',
      'final_s2_q7_d': 'Ninety-eight feet',
      'final_s2_q8': 'How often is the great ceremony held even today?',
      'final_s2_q8_a': 'Every year',
      'final_s2_q8_b': 'Once every twelve years',
      'final_s2_q8_c': 'Once every fifty years',
      'final_s2_q8_d': 'It is never held again',
      'final_s2_q9': 'Where did Chavundaraya find the hidden image?',
      'final_s2_q9_a': 'In Ayodhya',
      'final_s2_q9_b': 'In the hill of Vindhyagiri',
      'final_s2_q9_c': 'In Podanapura’s palace',
      'final_s2_q9_d': 'In his mother’s room',
      'final_s2_q10': 'Who was the master sculptor guiding the artists?',
      'final_s2_q10_a': 'Chavundaraya',
      'final_s2_q10_b': 'Rishabhadeva',
      'final_s2_q10_c': 'Gullakayajji',
      'final_s2_q10_d': 'Arishtanemi',
    },
    'hi_IN': {
      ...parshvanathHindi,
      'app_title': 'Balnadu',
      'profile_switch_title': 'प्रोफ़ाइल बदलें',
      'profile_add_new': 'नई प्रोफ़ाइल जोड़ें',
      'profile_limit_reached': 'प्रोफ़ाइल सीमा पूरी हो गई',
      'profile_active': 'सक्रिय प्रोफ़ाइल',
      'profile_create_title': 'नई प्रोफ़ाइल बनाएँ',
      'profile_create_name': 'बच्चे का नाम',
      'profile_create_action': 'प्रोफ़ाइल बनाएँ',
      'profile_switch_hint': 'प्रोफ़ाइल बदलने के लिए अवतार पर दो बार टैप करें',
      'profile_switched_title': 'प्रोफ़ाइल बदल गई',
      'profile_quick_switch_single':
          'जल्दी बदलने के लिए एक और प्रोफ़ाइल बनाएँ।',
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
      'bahubali_title': 'बाहुबली — वह राजकुमार जिसने घमंड को जीता',
      'bahubali_short_title': 'बाहुबली',
      'bahubali_subtitle': 'वह राजकुमार जिसने घमंड को जीता',
      'bahubali_desc':
          'दो भाई, तीन शांतिपूर्ण प्रतियोगिताएँ, और श्रवणबेलगोला की विशाल प्रतिमा की कहानी।',
      'bahubali_story_desc':
          'ऋषभदेव, दो भाई, तीन शांतिपूर्ण प्रतियोगिताएँ और घमंड पर विजय की कहानी।',
      'shravanabelagola_title': 'श्रवणबेलगोला',
      'shravanabelagola_subtitle': 'विशाल प्रतिमा की कहानी',
      'shravanabelagola_desc':
          'एक माँ की इच्छा, एक दिव्य संकेत और विशाल प्रतिमा का चमत्कार।',
      // Chapters
      'chapter1_title': 'बँटा हुआ राज्य',
      'chapter2_title': 'दो भाई, एक फैसला',
      'chapter3_title': 'तीन शांतिपूर्ण प्रतियोगिताएँ',
      'chapter4_title': 'मन का बदलाव',
      'chapter5_title': 'शांति का रास्ता',
      'chapter6_title': 'श्रवणबेलगोला का विशाल रूप',
      'shravanabelagola_chapter1_title': 'सपना और पहाड़ी',
      'shravanabelagola_chapter2_title': 'दूध का चमत्कार',
      // Scene titles
      'scene1_title': 'जो नृत्य थम गया',
      'scene2_title': 'पिता की विदाई',
      'scene3_title': 'जो चक्र रुक गया',
      'scene4_title': 'भाइयों को संदेश',
      'scene5_title': 'बाहुबली का उत्तर',
      'scene6_title': 'समझदार रास्ता — दृष्टि युद्ध',
      'scene7_title': 'जल युद्ध',
      'scene8_title': 'मल्ल युद्ध',
      'scene9_title': '"मैं यह क्या कर रहा हूँ?"',
      'scene10_title': 'जो चक्र वार न कर सका',
      'scene11_title': 'एक साल की स्थिरता',
      'scene12_title': 'हाथी से नीचे उतरो',
      'scene13_title': 'भरत की अंगूठी',
      'scene14_title': 'चामुंडराय की खोज',
      'scene15_title': 'तीर और पहाड़ी',
      'scene16_title': 'बारह साल की तराशी',
      'scene17_title': 'दादी की छोटी गिंडी',
      // Scene text
      'bahubali_scene1':
          'बहुत समय पहले अयोध्या नगरी में ऋषभदेव नाम के एक महान राजा रहते थे। एक दिन उन्होंने अपने दरबार में नीलांजना नाम की एक सुंदर नर्तकी को नृत्य के लिए बुलाया। वह बहुत सुंदर नाच रही थी, तभी अचानक नाचते-नाचते वह गिर पड़ी और उसकी मृत्यु हो गई। राजा चुपचाप बैठे रह गए। उन्होंने सोचा, "अगर जीवन इतनी जल्दी खत्म हो सकता है, तो मैं आखिर किस चीज़ को पकड़कर बैठा हूँ?"',
      'bahubali_scene2':
          'राजा ऋषभदेव ने अपना सिंहासन छोड़कर मुनि बनने का फैसला किया। वे जैन धर्म के सबसे पहले तीर्थंकर, ऋषभनाथ बने। जाने से पहले उन्होंने अपना राज्य अपने बच्चों में बाँट दिया। उनके सबसे बड़े बेटे भरत को उत्तर की अयोध्या मिली। उनके बलशाली बेटे बाहुबली को दक्षिण का पोदनपुर मिला। बाकी अट्ठानवे बेटों को छोटे-छोटे राज्य मिले। उनकी बेटियाँ ब्राह्मी और सुंदरी ने भी अपने पिता का रास्ता चुना।',
      'bahubali_scene3':
          'भरत एक वीर योद्धा थे, लेकिन उनकी इच्छाएँ बढ़ती ही जा रही थीं। एक दिन उनके शस्त्रागार में रत्न चक्र नाम का एक जादुई चक्र प्रकट हुआ। भरत जिस भी राजा की ओर उसे भेजते, वह राजा हार जाता। भरत एक के बाद एक राज्य जीतते चले गए और सबसे बड़े सम्राट बन गए। लेकिन जब वे विजय के बाद घर लौटे, तो चक्र अचानक महल के दरवाज़े पर रुक गया और अंदर जाने से मना कर दिया।',
      'bahubali_scene4':
          'मंत्रियों ने समझाया, "महाराज, आप अभी पूर्ण सम्राट नहीं बने हैं। आपके अपने भाई आज भी अपने राज्यों पर राज कर रहे हैं।" तब भरत ने अपने सभी भाइयों को संदेश भेजा: "मुझे अपना राजा मानकर झुक जाओ — नहीं तो युद्ध के लिए तैयार हो जाओ।" अट्ठानवे भाइयों ने यह संदेश पढ़ा और दुखी हो गए। उन्होंने सोचा, "जो राज्य टिकने वाला ही नहीं, उसके लिए अपने ही भाई से क्यों लड़ें?" उन्होंने अपने राज्य छोड़ दिए और अपने पिता के पास जाकर मुनि बन गए।',
      'bahubali_scene5':
          'वही संदेश पोदनपुर में बाहुबली तक पहुँचा। उन्होंने उसे पढ़ा और सीना तानकर खड़े हो गए। उन्होंने कहा, "अगर मेरे भाई ने प्यार से माँगा होता, तो मैं खुशी-खुशी उन्हें अपना पूरा राज्य दे देता। लेकिन वे प्यार से नहीं, घमंड से माँग रहे हैं। अगर वे कहते हैं कि झुको या लड़ो — तो मैं लड़ने के लिए तैयार हूँ।" जल्द ही दो विशाल सेनाएँ आमने-सामने युद्ध के लिए खड़ी हो गईं।',
      'bahubali_scene6':
          'दोनों राज्यों के मंत्री मिले और चिंतित हुए। "अगर ये दो बलशाली भाई लड़े, तो हज़ारों निर्दोष सैनिक बेवजह मारे जाएँगे।" इसलिए उन्होंने एक समझदारी भरी योजना बनाई: सिर्फ़ दोनों भाइयों के बीच तीन प्रतियोगिताएँ, बिना किसी हथियार के। जो जीतेगा, सब कुछ उसी का। पहली थी दृष्टि युद्ध — घूरने की प्रतियोगिता। दोनों बिना पलक झपकाए एक-दूसरे की आँखों में देखते रहे। बाहुबली की नज़र ज़रा भी नहीं हिली, और भरत ने पहले पलक झपका दी।',
      'bahubali_scene7':
          'इसके बाद आया जल युद्ध — पानी की लड़ाई। झील में गहरे खड़े होकर, दोनों भाई एक-दूसरे के चेहरे पर पानी उछालने लगे। जो पहले हार मान लेता, वह हार जाता। भरत का उछाला पानी बाहुबली की छाती तक ही पहुँचता था और उनके चेहरे को मुश्किल से छू पाता था। लेकिन जब बाहुबली ने पानी उछाला, तो वह इतने ज़ोर से आया कि भरत झील में ही बैठ गए। बाहुबली फिर से जीत गए।',
      'bahubali_scene8':
          'आखिरी प्रतियोगिता थी मल्ल युद्ध — कुश्ती। शुरुआत में दोनों भाइयों की बराबर की टक्कर थी। लेकिन फिर बाहुबली को याद आया कि भरत के घमंड की वजह से उनके अट्ठानवे भाइयों को अपने राज्य छोड़ने पड़े थे, और वे पूरी ताकत से लड़ने लगे। भरत थकने लगे। बाहुबली ने अपने बड़े भाई को दोनों हाथों से सिर के ऊपर उठा लिया। देख रही भीड़ की साँस थम गई — अब तो भरत का अंत निश्चित था।',
      'bahubali_scene9':
          'अपने भाई को हवा में उठाए हुए, अचानक बाहुबली के मन में एक विचार आया। मैं यह क्या कर रहा हूँ? उन्होंने सोचा, "मेरे पिता ने यह राज्य खुशी से छोड़ दिया। मेरे भाइयों ने भी छोड़ दिया। और मैं अपने ही बड़े भाई को मारने जा रहा हूँ — उस ज़मीन के लिए जो किसी को चाहिए ही नहीं थी।" गहरे दुख से भरकर, बाहुबली ने भरत को धीरे से सुरक्षित नीचे उतार दिया। फिर वे बिल्कुल चुपचाप, गहरी सोच में खड़े रह गए।',
      'bahubali_scene10':
          'सबके सामने हारने से भरत शर्मिंदा और गुस्से में थे। हथियार न चलाने का नियम तोड़कर, उन्होंने सोच में डूबे बाहुबली पर अपना जादुई रत्न चक्र फेंक दिया। लेकिन वह चक्र अपने मालिक के ही खून के किसी व्यक्ति को कभी नुकसान नहीं पहुँचा सकता था। उसने बाहुबली के तीन चक्कर लगाए और चुपचाप उनके पास आकर रुक गया। भरत को आखिरकार अपनी गलती समझ आ गई और उन्होंने माफी माँगी। बाहुबली ने कहा, "अब मुझे यह सांसारिक जीवन नहीं चाहिए।" उन्होंने अपना राज्य भरत को दे दिया, अपने राजसी कपड़े उतार दिए, और जंगल की ओर चल पड़े।',
      'bahubali_scene11':
          'बाहुबली सच्चा ज्ञान पाना चाहते थे। लेकिन वे अपने पिता के आश्रम नहीं गए, क्योंकि वहाँ उन्हें अपने उन अट्ठानवे छोटे भाइयों के सामने झुकना पड़ता जो उनसे पहले मुनि बन चुके थे। यह विचार चुपचाप उनके भीतर बैठा रहा। इसलिए वे अकेले एक ही जगह खड़े होकर ध्यान करने लगे। वे पूरे एक साल तक इतने स्थिर खड़े रहे कि उनके पैरों के चारों ओर लताएँ उग आईं और चींटियों ने बाँबियाँ बना लीं। फिर भी सच्चा ज्ञान नहीं आया।',
      'bahubali_scene12':
          'ऋषभनाथ ने यह सब दूर से देखा और बाहुबली की बहनों ब्राह्मी और सुंदरी को भेजा। उन्होंने आकर प्यार से कहा, "भैया, हाथी से नीचे उतर जाओ, तुम्हें ज्ञान मिल जाएगा।" बाहुबली ने आँखें खोलीं और नीचे देखा कि वे किस हाथी पर खड़े हैं। तब उन्हें समझ आया। वह हाथी उनका अपना घमंड था — छोटे भाइयों के सामने न झुकने की ज़िद, और यह सोच कि वे भरत की ज़मीन पर खड़े हैं। जिस पल उन्होंने वह घमंड छोड़ा, उसी पल उन्हें सच्चा ज्ञान प्राप्त हो गया।',
      'bahubali_scene13':
          'भरत ने कई सालों तक सम्राट बनकर राज किया। एक दिन अपने कमरे में तैयार होते समय उनकी उँगली से एक अंगूठी गिर गई। उन्होंने उस खाली उँगली को देखा और वह उन्हें फीकी और भद्दी लगी। तब उन्होंने एक-एक करके अपने सारे गहने उतार दिए — और नीचे अपना ढलता हुआ शरीर देखा। उन्हें समझ आया कि उन्हें सुंदर तो गहनों ने बनाया था, और उनका शरीर भी बाकी सब चीज़ों की तरह धीरे-धीरे ढल रहा है। भरत ने भी अपना राज्य छोड़ दिया, मुनि बन गए, और शांति पा ली।',
      'bahubali_scene14':
          'हज़ारों साल बाद, कर्नाटक में चामुंडराय नाम के एक मंत्री रहते थे। एक दिन उनकी माँ कलालादेवी ने एक मुनि से बाहुबली की कहानी सुनी, और यह भी कि कभी पोदनपुर में उनकी एक विशाल स्वर्ण प्रतिमा खड़ी थी। उनके मन में ऐसी प्रतिमा को अपनी आँखों से देखने की गहरी इच्छा जागी। माँ की इच्छा पूरी करने के लिए चामुंडराय उसे खोजने निकल पड़े, और एक रात वे श्रवणबेलगोला नाम की जगह पर रुके।',
      'bahubali_scene15':
          'उस रात माँ और बेटे दोनों ने एक ही सपना देखा। जैन देवी पद्मावती प्रकट हुईं और चामुंडराय से बोलीं, "जहाँ तुम खड़े हो, वहीं से एक तीर चलाओ। वह जहाँ गिरेगा, वहाँ तुम्हें बाहुबली मिलेंगे।" सुबह उन्होंने अपना तीर चलाया। वह घाटी के पार उड़ता हुआ विंध्यगिरि की विशाल पहाड़ी से जा टकराया — और उसी पल चामुंडराय को उस चट्टान में ही बाहुबली की भव्य छवि दिखाई दी।',
      'bahubali_scene16':
          'चामुंडराय ने तुरंत यह महान काम शुरू करवाया। अरिष्टनेमि नाम के एक कुशल शिल्पी के मार्गदर्शन में, कई निपुण कारीगरों ने पूरे बारह साल तक उस पहाड़ी को तराशा। सन् 981 में मूर्ति पूरी हुई — सत्तावन फुट ऊँची, एक ही पत्थर से बनी, शांत खड़ी, जिसके पैरों पर लताएँ लिपटी हुई थीं। लेकिन जब चामुंडराय ने अपनी बनवाई यह सुंदर मूर्ति देखी, तो उनका मन घमंड से भर गया।',
      'bahubali_scene17':
          'महामस्तकाभिषेक नाम का एक भव्य समारोह शुरू हुआ। पुजारियों ने मूर्ति पर घड़े-पर-घड़े दूध चढ़ाया — लेकिन एक बूँद भी बाहुबली की कमर से नीचे नहीं बही। तभी गुल्लकायज्जी नाम की एक गरीब बूढ़ी दादी एक छोटी-सी गिंडी में दूध लेकर आगे आईं। लोग उन पर हँसे। लेकिन जैसे ही उन्होंने वह दूध चढ़ाया, दूध नीचे तक बहता चला गया और बाहुबली के चरणों को नहला दिया। चामुंडराय तुरंत समझ गए: दूध को रोकने वाला उनका अपना घमंड ही था। आज भी यह भव्य समारोह हर बारह साल में एक बार होता है।',
      // Story Reader
      'page_label': 'पृष्ठ',
      'chapter_complete_title': 'अध्याय पूरा हुआ!',
      'quiz_time_title': 'प्रश्नोत्तरी का समय!',
      'quiz_time_subtitle': 'देखते हैं आपको कितना याद है!',
      'tap_to_continue': 'जारी रखने के लिए टैप करें',
      // Home
      'story_meta_scenes': '@count दृश्य',
      'story_meta_time': '@minutes मिनट',
      'story_meta_chapters': '@count अध्याय',
      'stories_section': 'कहानियाँ',
      'streak_label': 'लगातार दिन',
      'chapters': 'अध्याय',
      'scenes': 'दृश्य',
      'min_read': 'मिनट',
      'comic_pages': 'चित्रकथा पृष्ठ',
      'story_detail_description':
          'दो भाई। तीन शांतिपूर्ण प्रतियोगिताएँ। एक महान बोध। और एक ऐसी प्रतिमा, जो आज भी लाखों लोगों को प्रेरित करती है।',
      'read_story': 'कहानी पढ़ें',
      'read_story_description':
          'अध्यायों और कथावाचन के साथ कहानी को पारंपरिक रूप से पढ़ें।',
      'read_comic': 'चित्रकथा पढ़ें',
      'read_comic_description':
          'जीवंत चित्रों के साथ कहानी का आनंद चित्रकथा शैली में लें।',
      'continue_reading': 'पढ़ना जारी रखें',
      'resume_at_scene': '@total में से दृश्य @n',
      'start_over': 'शुरू से पढ़ें',
      'comic_button': 'चित्रकथा',
      'continue_comic': 'जारी रखें',
      'comic_page_progress': '@total में से पृष्ठ @n',
      'comic_zoom_open': 'चित्रकथा आवर्धक खोलें',
      'comic_zoom_close': 'चित्रकथा आवर्धक बंद करें',
      'comic_zoom_in': 'ज़ूम बढ़ाएँ',
      'comic_zoom_out': 'ज़ूम घटाएँ',
      'story_progress_detail': 'अध्याय @n • @percent%',
      'comic_progress_detail': 'पृष्ठ @n • @percent%',
      'virtue_ahimsa': 'अहिंसा',
      'virtue_humility': 'विनम्रता',
      'virtue_forgiveness': 'क्षमा',
      'virtue_peace': 'शांति',
      'virtue_truth': 'सत्य',
      'virtue_nonattachment': 'अपरिग्रह',
      'virtue_egoconquest': 'अहंकार पर विजय',
      'more_stories_soon': 'और कहानियाँ जल्द आ रही हैं',
      'locked': 'बंद',
      'coming_soon_1': 'महावीर और नाग',
      'coming_soon_2': 'हाथी जिसने खरगोश को बचाया',
      // Search
      'search_placeholder': 'कहानियाँ, पात्र या गुण खोजें...',
      'search_virtues_label': 'गुण',
      'search_characters_label': 'पात्र',
      'search_festivals_label': 'त्योहार',
      'search_no_results': 'कोई कहानी नहीं मिली — कोई और गुण या पात्र आज़माएँ!',
      'search_browse_by_virtue': 'गुण के अनुसार देखें',
      'char_bahubali': 'बाहुबली',
      'char_bharata': 'भरत',
      'char_rishabhanatha': 'ऋषभनाथ',
      'char_rishabhadeva': 'ऋषभदेव',
      'char_brahmi': 'ब्राह्मी',
      'char_sundari': 'सुंदरी',
      'char_chavundaraya': 'चामुंडराय',
      'char_gullakayajji': 'गुल्लकायज्जी',
      'char_neelanjana': 'नीलांजना',
      'char_kalaladevi': 'कलालादेवी',
      'char_padmavati': 'पद्मावती',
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
      'badges_earned_count': 'मिले: @total में से @count',
      'badges_empty':
          'अभी कोई बैज नहीं — कहानी पढ़ें, प्रश्नोत्तरी पूरी करें, या चित्रकथा खोलें और अपना पहला बैज जीतें!',
      'view_all_badges': 'सभी बैज देखें',
      'all_badges_title': 'सभी बैज',
      'history_title': 'कहानी इतिहास',
      // Profile — journey redesign
      'profile_journey_title': 'आपकी यात्रा',
      'profile_journey_subtitle': 'हर कदम आपको बढ़ाता है!',
      'milestone_first_story': 'पहली कहानी',
      'milestone_first_quiz': 'पहली प्रश्नोत्तरी',
      'milestone_streak_3': '3 दिन लगातार',
      'milestone_first_badge': 'पहला बैज',
      'milestone_five_stories': '5 कहानियाँ',
      'profile_week_title': 'इस सप्ताह',
      'profile_week_days': '@goal में से @count पढ़ने के दिन',
      'profile_week_start': 'आज पढ़कर सप्ताह की शुरुआत करें!',
      'profile_week_keep_going': 'बहुत बढ़िया! ऐसे ही पढ़ते रहें!',
      'profile_week_done': 'साप्ताहिक लक्ष्य पूरा — शाबाश!',
      'profile_next_goal_title': 'अगला लक्ष्य',
      'goal_first_story': 'अपनी पहली कहानी पूरी करें',
      'goal_streak_3': '3 दिन लगातार पढ़ें',
      'goal_first_badge': 'अपना पहला बैज पाएँ',
      'goal_five_stories': 'पाँच कहानियाँ पढ़ें',
      'goal_all_badges': 'सभी बैज इकट्ठा करें',
      'goal_all_done': 'सभी लक्ष्य पूरे — शानदार!',
      'profile_badge_shelf_title': 'बैज शेल्फ',
      'profile_badge_shelf_subtitle':
          'बैज इकट्ठा करें और अपनी उपलब्धियाँ दिखाएँ!',
      'profile_badges_more': '+@count और',
      'view_all': 'सभी देखें',
      'profile_level': 'स्तर @level',
      'profile_xp': '@total में से @current XP',
      'profile_words_subtitle': 'आपने जो जैन शब्द जाने।',
      'profile_words_count': '@count शब्द',
      'profile_history_title': 'पढ़ने का इतिहास',
      'profile_history_subtitle': 'आपकी पूरी की गई और हाल में पढ़ी कहानियाँ।',
      'profile_history_empty': 'अभी कोई कहानी नहीं',
      'profile_history_reading': 'अभी पढ़ रहे हैं',
      'day_letter_1': 'सो',
      'day_letter_2': 'मं',
      'day_letter_3': 'बु',
      'day_letter_4': 'गु',
      'day_letter_5': 'शु',
      'day_letter_6': 'श',
      'day_letter_7': 'र',
      'choose_avatar': 'एक अवतार चुनें',
      'avatar_upload': 'गैलरी से अपलोड करें',
      'avatar_permission_title': 'गैलरी की अनुमति चाहिए',
      'avatar_permission_message':
          'अपनी तस्वीर लगाने के लिए डिवाइस सेटिंग्स में फ़ोटो की अनुमति दें।',
      'avatar_upload_failed_title': 'यह तस्वीर उपयोग नहीं हो सकी',
      'avatar_upload_failed_message': 'कृपया कोई दूसरी तस्वीर चुनें।',
      // Badges
      'badge_first_story_title': 'पहली कहानी',
      'badge_first_story_desc': 'अपनी पहली कहानी और प्रश्नोत्तरी पूरी करें।',
      'badge_perfect_score_title': 'सम्पूर्ण अंक',
      'badge_perfect_score_desc': 'किसी भी प्रश्नोत्तरी में पूरे अंक पाएँ।',
      'badge_streak_3_title': '3 दिन की लगातार पढ़ाई',
      'badge_streak_3_desc': 'लगातार 3 दिन ऐप खोलें।',
      'badge_streak_7_title': '7 दिन की लगातार पढ़ाई',
      'badge_streak_7_desc': 'लगातार 7 दिन ऐप खोलें।',
      'badge_quiz_master_title': 'प्रश्नोत्तरी विशेषज्ञ',
      'badge_quiz_master_desc': '3 प्रश्नोत्तरी में पूरे अंक पाएँ।',
      'badge_polyglot_title': 'बहुभाषी',
      'badge_polyglot_desc': 'तीनों भाषाओं में एक कहानी पूरी करें।',
      'badge_comic_explorer_title': 'चित्रकथा खोजी',
      'badge_comic_explorer_desc': 'एक चित्रकथा तीनों भाषाओं में पूरी करें।',
      'badge_first_comic_title': 'पहली चित्रकथा',
      'badge_first_comic_desc': 'एक चित्रकथा अंत तक पढ़ें।',
      'badge_page_turner_title': 'पन्ना पलटने वाला',
      'badge_page_turner_desc': 'चित्रकथा के 25 पन्ने पलटें।',
      'badge_comic_fan_title': 'चित्रकथा प्रेमी',
      'badge_comic_fan_desc': 'एक चित्रकथा 3 बार पूरी करें।',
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
      'settings_appearance': 'दिखावट',
      'theme_light': 'हल्का',
      'theme_dark': 'गहरा',
      'theme_system': 'सिस्टम',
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
      // Settings — notifications
      'settings_notifications': 'सूचनाएं',
      'settings_daily_reminder': 'रोज़ाना पढ़ने की याद दिलाना',
      'settings_streak_risk_warning': 'लगातार दिन टूटने की चेतावनी',
      'settings_notifications_hint':
          'अभी चालू नहीं है — सूचनाएं सेट होने के बाद ये रिमाइंडर भेजेंगी। आपकी पसंद तब के लिए सेव कर ली गई है।',
      // Settings — reading preferences
      'settings_line_spacing': 'लाइन स्पेसिंग',
      'line_spacing_compact': 'सघन',
      'line_spacing_normal': 'सामान्य',
      'line_spacing_relaxed': 'ढीली',
      'settings_dyslexia_font': 'डिस्लेक्सिया-अनुकूल फ़ॉन्ट',
      'settings_dyslexia_font_hint':
          'चौड़े और अलग दिखने वाले अक्षरों वाला फ़ॉन्ट इस्तेमाल करता है।',
      'settings_reading_preview_label': 'पूर्वावलोकन',
      'settings_reading_preview_text':
          'कमल पंखुड़ी दर पंखुड़ी, धीरे-धीरे और बिना जल्दबाज़ी के खुलता है।',
      // Settings — data management
      'settings_data_management': 'डेटा प्रबंधन',
      'settings_clear_cache': 'कैश साफ़ करें',
      'settings_clear_cache_hint':
          'शेयर के लिए बनी अस्थायी छवियों जैसी फ़ाइलें हटाता है।',
      'settings_clear_cache_done': '@count अस्थायी फ़ाइलें हटाई गईं।',
      'settings_clear_cache_empty': 'कैश पहले से ही खाली था।',
      'settings_export_data': 'मेरा डेटा निर्यात करें',
      'settings_export_data_hint':
          'बच्चे की प्रगति की एक कॉपी JSON फ़ाइल के रूप में सेव करता है।',
      'settings_export_data_failed': 'आपका डेटा निर्यात नहीं हो सका',
      // Settings — help
      'settings_help_title': 'सहायता और सामान्य प्रश्न',
      'settings_faq_q1': 'मैं भाषा कैसे बदलूँ?',
      'settings_faq_a1':
          'सेटिंग्स खोलें और डिफ़ॉल्ट भाषा में से कोई भाषा चुनें, या कहानी के अंदर भाषा बदलने वाला बटन इस्तेमाल करें।',
      'settings_faq_q2': 'लगातार पढ़ने का सिलसिला (स्ट्रीक) कैसे काम करता है?',
      'settings_faq_a2':
          'लगातार दिनों तक ऐप खोलने से स्ट्रीक बढ़ती है। एक दिन छूटने पर यह वापस 1 पर आ जाती है।',
      'settings_faq_q3': 'रोज़ाना पढ़ने की सीमा कैसे तय करूँ?',
      'settings_faq_a3':
          'प्रोफ़ाइल टैब से अभिभावक क्षेत्र खोलें, अपना पिन डालें, फिर फैमिली डैशबोर्ड पर रोज़ाना पढ़ने का लक्ष्य चुनें।',
      'settings_faq_q4': 'मैं अपना अभिभावक पिन भूल गया — क्या करूँ?',
      'settings_faq_a4':
          'अभिभावक क्षेत्र स्क्रीन पर "पिन भूल गए?" पर टैप करें। इससे पिन रीसेट हो जाता है, लेकिन बच्चे की प्रगति भी मिट जाती है, ताकि इसे ताला खोलने का रास्ता न बनाया जा सके।',
      'settings_feedback': 'फ़ीडबैक भेजें',
      'settings_feedback_hint':
          'हमें अपने विचार ईमेल करें या कोई समस्या बताएं।',
      'settings_feedback_subject': 'Balnadu फ़ीडबैक',
      'settings_feedback_failed': 'आपका ईमेल ऐप नहीं खुल सका',
      'settings_action_failed_message': 'कुछ गड़बड़ हुई। कृपया फिर कोशिश करें।',
      // Glossary
      'words_learned_title': 'मैंने सीखे शब्द',
      'words_learned_empty':
          'पढ़ते समय किसी भी रेखांकित शब्द पर टैप करें और उसका अर्थ जानें!',
      'words_learned_count': 'आपने @total में से @count शब्द सीखे हैं',
      // Narration
      'narration_start': 'यह पृष्ठ ज़ोर से पढ़ें',
      'narration_stop': 'पढ़ना बंद करें',
      'narration_unavailable_title': 'वाचन उपलब्ध नहीं है',
      'narration_unavailable_message':
          'आपके डिवाइस पर इस भाषा की वाचन आवाज़ उपलब्ध नहीं है।',
      // Share
      'share_button': 'मेरा नतीजा साझा करें',
      'share_card_heading': 'कहानी पूरी हुई',
      'share_card_message':
          '@name ने Balnadu में @total में से @score अंक पाए!',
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
      'dash_lock_language_hint': 'बच्चे को पढ़ने की भाषा बदलने से रोकता है।',
      // Family dashboard — per-story breakdown
      'dash_by_story': 'कहानी अनुसार',
      'dash_reading_time': 'पढ़ने का समय',
      'dash_status_label': 'स्थिति',
      'dash_status_completed': 'पूरी हुई',
      'dash_status_in_progress': 'जारी है',
      'dash_status_not_started': 'अभी शुरू नहीं हुई',
      'dash_final_quiz_label': 'अंतिम प्रश्नोत्तरी',
      'dash_final_quiz_not_taken': 'अभी नहीं दी गई',
      // Family dashboard — weekly activity
      'dash_weekly_activity_title': 'इस सप्ताह',
      'dash_weekly_activity_hint':
          'जिन दिनों ऐप खोला गया, सबसे हाल का दिन दाईं ओर।',
      'day_short_1': 'सोम',
      'day_short_2': 'मंगल',
      'day_short_3': 'बुध',
      'day_short_4': 'गुरु',
      'day_short_5': 'शुक्र',
      'day_short_6': 'शनि',
      'day_short_7': 'रवि',
      // Family dashboard — chapter quiz performance
      // Family dashboard — badges
      'dash_badges_title': 'अर्जित बैज',
      'dash_badges_none': 'अभी तक कोई बैज अर्जित नहीं हुआ।',
      'dash_badge_earned_unknown': 'अर्जित',
      'dash_badge_earned_on': '@date को अर्जित',
      // Family dashboard — share report
      'dash_share_report_button': 'प्रगति रिपोर्ट साझा करें',
      'dash_share_report_subject': 'Balnadu प्रगति रिपोर्ट',
      'dash_share_report_failed_title': 'रिपोर्ट नहीं बन सकी',
      'dash_share_report_footer': 'Balnadu से साझा किया गया',
      'dash_report_for': '@name की प्रगति रिपोर्ट',
      'dash_report_generated_on': '@date को बनाई गई',
      // Quiz
      'quiz_title': 'कहानी प्रश्नोत्तरी',
      'quiz_question_label': 'प्रश्न',
      'quiz_correct': 'सही जवाब!',
      'quiz_wrong': 'अरे, यह नहीं!',
      'quiz_your_score': 'आपका स्कोर',
      'quiz_great_job': 'शाबाश, नन्हे साधक!',
      'quiz_play_again': 'फिर से खेलें',
      'quiz_q1': 'राजा ऋषभदेव ने अपना राज्य छोड़ने का फैसला क्यों किया?',
      'quiz_q1_a': 'वे युद्ध हार गए थे',
      'quiz_q1_b': 'एक नर्तकी की अचानक मृत्यु देखकर उन्हें लगा कि जीवन छोटा है',
      'quiz_q1_c': 'वे बहुत बूढ़े और थके हुए थे',
      'quiz_q1_d': 'उनके बेटों ने ऐसा कहा था',
      'quiz_q2': 'भरत के जादुई घूमते हथियार का नाम क्या था?',
      'quiz_q2_a': 'रत्न चक्र',
      'quiz_q2_b': 'सुदर्शन',
      'quiz_q2_c': 'वज्र',
      'quiz_q2_d': 'त्रिशूल',
      'quiz_q3': 'बाहुबली के अट्ठानवे भाइयों ने क्या करने का फैसला किया?',
      'quiz_q3_a': 'उन्होंने मिलकर भरत से युद्ध किया',
      'quiz_q3_b': 'वे भागकर छिप गए',
      'quiz_q3_c': 'उन्होंने अपने राज्य छोड़ दिए और मुनि बन गए',
      'quiz_q3_d': 'उन्होंने बाहुबली से मदद माँगी',
      'quiz_q4': 'युद्ध के बजाय भाइयों ने अपना झगड़ा कैसे सुलझाया?',
      'quiz_q4_a': 'बिना हथियार की तीन शांतिपूर्ण प्रतियोगिताओं से',
      'quiz_q4_b': 'सिक्का उछालकर',
      'quiz_q4_c': 'अपने पिता से फैसला करवाकर',
      'quiz_q4_d': 'ज़मीन दोबारा बाँटकर',
      'quiz_q5': 'जल युद्ध में क्या हुआ?',
      'quiz_q5_a': 'दोनों भाइयों ने हार मान ली',
      'quiz_q5_b': 'भरत पानी में बैठ गए और हार गए',
      'quiz_q5_c': 'बाहुबली पहले गिरे',
      'quiz_q5_d': 'मुकाबला बराबर रहा',
      'quiz_q6': 'भरत को हवा में ऊँचा उठाने के बाद बाहुबली ने क्या किया?',
      'quiz_q6_a': 'उन्हें नीचे पटक दिया',
      'quiz_q6_b': 'चिल्लाकर कहा कि वे जीत गए',
      'quiz_q6_c': 'उन्हें धीरे से सुरक्षित नीचे उतार दिया',
      'quiz_q6_d': 'उन्हें उठाकर ले गए',
      'quiz_q7': 'जब भरत ने बाहुबली पर रत्न चक्र फेंका तो क्या हुआ?',
      'quiz_q7_a': 'उसने उनके तीन चक्कर लगाए और शांति से रुक गया',
      'quiz_q7_b': 'उसने बाहुबली को घायल कर दिया',
      'quiz_q7_c': 'वह आसमान में उड़ गया',
      'quiz_q7_d': 'वह टुकड़ों में टूट गया',
      'quiz_q8':
          'बाहुबली की बहनों का "हाथी से नीचे उतरो" कहने का क्या मतलब था?',
      'quiz_q8_a': 'उन्हें सचमुच के हाथी से उतरना चाहिए',
      'quiz_q8_b': 'उन्हें ध्यान करना बंद कर देना चाहिए',
      'quiz_q8_c': 'उन्हें अपना घमंड छोड़ देना चाहिए',
      'quiz_q8_d': 'उन्हें अपने राज्य लौट जाना चाहिए',
      'quiz_q9': 'गोमटेश्वर की मूर्ति तराशने में कितना समय लगा?',
      'quiz_q9_a': 'एक साल',
      'quiz_q9_b': 'पाँच साल',
      'quiz_q9_c': 'बारह साल',
      'quiz_q9_d': 'पचास साल',
      'quiz_q10': 'आखिरकार दूध मूर्ति पर नीचे तक क्यों बहा?',
      'quiz_q10_a': 'पुजारी और दूध ले आए',
      'quiz_q10_b':
          'एक विनम्र बूढ़ी दादी ने सच्ची श्रद्धा से अपनी छोटी गिंडी चढ़ाई',
      'quiz_q10_c': 'कारीगरों ने एक गलती सुधार दी',
      'quiz_q10_d': 'ज़ोर की बारिश हुई',
      'cq_b5_q1': 'बाहुबली अपने पिता के आश्रम में क्यों नहीं गए?',
      'cq_b5_q1_a': 'उन्हें मुनि बने छोटे भाइयों के आगे झुकना पड़ता',
      'cq_b5_q1_b': 'उन्हें रास्ता नहीं मिला',
      'cq_b5_q1_c': 'आश्रम बहुत दूर था',
      'cq_b5_q1_d': 'वे महल लौटना चाहते थे',
      'cq_b5_q2': 'बाहुबली कितने समय तक खड़े होकर ध्यान करते रहे?',
      'cq_b5_q2_a': 'एक दिन',
      'cq_b5_q2_b': 'एक महीना',
      'cq_b5_q2_c': 'पूरा एक साल',
      'cq_b5_q2_d': 'बारह साल',
      'cq_s2c1_q1': 'चामुंडराय के सपने में कौन आया?',
      'cq_s2c1_q1_a': 'एक मुनि',
      'cq_s2c1_q1_b': 'चामुंडराय के पिता',
      'cq_s2c1_q1_c': 'भरत',
      'cq_s2c1_q1_d': 'जैन देवी पद्मावती',
      'cq_s2c1_q2': 'चामुंडराय का तीर किस पहाड़ी पर लगा?',
      'cq_s2c1_q2_a': 'अयोध्या पहाड़ी',
      'cq_s2c1_q2_b': 'विंध्यगिरि पहाड़ी',
      'cq_s2c1_q2_c': 'पोदनपुर पहाड़ी',
      'cq_s2c1_q2_d': 'जंगल की पहाड़ी',
      'cq_s2c2_q2': 'उस बड़े समारोह का नाम क्या था?',
      'cq_s2c2_q2_a': 'महामस्तकाभिषेक',
      'cq_s2c2_q2_b': 'जल युद्ध',
      'cq_s2c2_q2_c': 'रत्न चक्र',
      'cq_s2c2_q2_d': 'दृष्टि युद्ध',
      'cq_s2c2_q3': 'एक छोटी गिंडी में दूध लेकर कौन आगे आई?',
      'cq_s2c2_q3_a': 'गुल्लकायज्जी',
      'cq_s2c2_q3_b': 'ब्राह्मी',
      'cq_s2c2_q3_c': 'सुंदरी',
      'cq_s2c2_q3_d': 'पद्मावती',
      'final_s2_q7': 'पूरी हुई गोमटेश्वर प्रतिमा कितनी ऊँची थी?',
      'final_s2_q7_a': 'बारह फीट',
      'final_s2_q7_b': 'तीस फीट',
      'final_s2_q7_c': 'सत्तावन फीट',
      'final_s2_q7_d': 'अट्ठानवे फीट',
      'final_s2_q8': 'आज भी यह बड़ा समारोह कितने समय बाद होता है?',
      'final_s2_q8_a': 'हर साल',
      'final_s2_q8_b': 'हर बारह साल में एक बार',
      'final_s2_q8_c': 'हर पचास साल में एक बार',
      'final_s2_q8_d': 'अब कभी नहीं होता',
      'final_s2_q9': 'चामुंडराय को छिपी हुई प्रतिमा कहाँ मिली?',
      'final_s2_q9_a': 'अयोध्या में',
      'final_s2_q9_b': 'विंध्यगिरि पहाड़ी में',
      'final_s2_q9_c': 'पोदनपुर के महल में',
      'final_s2_q9_d': 'अपनी माँ के कमरे में',
      'final_s2_q10': 'कारीगरों का मार्गदर्शन करने वाले मुख्य शिल्पी कौन थे?',
      'final_s2_q10_a': 'चामुंडराय',
      'final_s2_q10_b': 'ऋषभदेव',
      'final_s2_q10_c': 'गुल्लकायज्जी',
      'final_s2_q10_d': 'अरिष्टनेमि',
    },
    'kn_IN': {
      ...parshvanathKannada,
      'app_title': 'Balnadu',
      'profile_switch_title': 'ಪ್ರೊಫೈಲ್ ಬದಲಿಸಿ',
      'profile_add_new': 'ಹೊಸ ಪ್ರೊಫೈಲ್ ಸೇರಿಸಿ',
      'profile_limit_reached': 'ಪ್ರೊಫೈಲ್ ಮಿತಿ ತಲುಪಿದೆ',
      'profile_active': 'ಸಕ್ರಿಯ ಪ್ರೊಫೈಲ್',
      'profile_create_title': 'ಹೊಸ ಪ್ರೊಫೈಲ್ ರಚಿಸಿ',
      'profile_create_name': 'ಮಗುವಿನ ಹೆಸರು',
      'profile_create_action': 'ಪ್ರೊಫೈಲ್ ರಚಿಸಿ',
      'profile_switch_hint':
          'ಪ್ರೊಫೈಲ್ ಬದಲಿಸಲು ಅವತಾರವನ್ನು ಎರಡು ಬಾರಿ ಟ್ಯಾಪ್ ಮಾಡಿ',
      'profile_switched_title': 'ಪ್ರೊಫೈಲ್ ಬದಲಾಗಿದೆ',
      'profile_quick_switch_single':
          'ತ್ವರಿತವಾಗಿ ಬದಲಿಸಲು ಮತ್ತೊಂದು ಪ್ರೊಫೈಲ್ ರಚಿಸಿ.',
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
      'bahubali_title': 'ಬಾಹುಬಲಿ — ಅಹಂಕಾರವನ್ನು ಗೆದ್ದ ರಾಜಕುಮಾರ',
      'bahubali_short_title': 'ಬಾಹುಬಲಿ',
      'bahubali_subtitle': 'ಅಹಂಕಾರವನ್ನು ಗೆದ್ದ ರಾಜಕುಮಾರ',
      'bahubali_desc':
          'ಇಬ್ಬರು ಸಹೋದರರು, ಮೂರು ಶಾಂತಿಯುತ ಸ್ಪರ್ಧೆಗಳು ಮತ್ತು ಶ್ರವಣಬೆಳಗೊಳದ ಬೃಹತ್ ಪ್ರತಿಮೆಯ ಕಥೆ.',
      'bahubali_story_desc':
          'ಋಷಭದೇವರು, ಇಬ್ಬರು ಸಹೋದರರು, ಮೂರು ಶಾಂತಿಯುತ ಸ್ಪರ್ಧೆಗಳು ಮತ್ತು ಅಹಂಕಾರದ ಮೇಲಿನ ಜಯದ ಕಥೆ.',
      'shravanabelagola_title': 'ಶ್ರವಣಬೆಳಗೊಳ',
      'shravanabelagola_subtitle': 'ಬೃಹತ್ ಪ್ರತಿಮೆಯ ಕಥೆ',
      'shravanabelagola_desc':
          'ತಾಯಿಯ ಆಸೆ, ದೈವಿಕ ಸೂಚನೆ ಮತ್ತು ಮಹಾ ಪ್ರತಿಮೆಯ ಅದ್ಭುತ.',
      // Chapters
      'chapter1_title': 'ಹಂಚಿಹೋದ ರಾಜ್ಯ',
      'chapter2_title': 'ಇಬ್ಬರು ಸಹೋದರರು, ಒಂದು ಆಯ್ಕೆ',
      'chapter3_title': 'ಮೂರು ಶಾಂತಿಯುತ ಸ್ಪರ್ಧೆಗಳು',
      'chapter4_title': 'ಮನಸ್ಸಿನ ಬದಲಾವಣೆ',
      'chapter5_title': 'ಶಾಂತಿಯ ಹಾದಿ',
      'chapter6_title': 'ಶ್ರವಣಬೆಳಗೊಳದ ಬೃಹತ್ ಮೂರ್ತಿ',
      'shravanabelagola_chapter1_title': 'ಕನಸು ಮತ್ತು ಬೆಟ್ಟ',
      'shravanabelagola_chapter2_title': 'ಹಾಲಿನ ಅದ್ಭುತ',
      // Scene titles
      'scene1_title': 'ನಿಂತು ಹೋದ ನೃತ್ಯ',
      'scene2_title': 'ತಂದೆಯ ವಿದಾಯ',
      'scene3_title': 'ನಿಂತು ಹೋದ ಚಕ್ರ',
      'scene4_title': 'ಸಹೋದರರಿಗೆ ಸಂದೇಶ',
      'scene5_title': 'ಬಾಹುಬಲಿಯ ಉತ್ತರ',
      'scene6_title': 'ಜಾಣ ದಾರಿ — ದೃಷ್ಟಿ ಯುದ್ಧ',
      'scene7_title': 'ಜಲ ಯುದ್ಧ',
      'scene8_title': 'ಮಲ್ಲ ಯುದ್ಧ',
      'scene9_title': '"ನಾನೇನು ಮಾಡುತ್ತಿದ್ದೇನೆ?"',
      'scene10_title': 'ಹೊಡೆಯದ ಚಕ್ರ',
      'scene11_title': 'ಒಂದು ವರ್ಷದ ನಿಶ್ಚಲತೆ',
      'scene12_title': 'ಆನೆಯಿಂದ ಕೆಳಗಿಳಿ',
      'scene13_title': 'ಭರತನ ಉಂಗುರ',
      'scene14_title': 'ಚಾವುಂಡರಾಯರ ಹುಡುಕಾಟ',
      'scene15_title': 'ಬಾಣ ಮತ್ತು ಬೆಟ್ಟ',
      'scene16_title': 'ಹನ್ನೆರಡು ವರ್ಷಗಳ ಕೆತ್ತನೆ',
      'scene17_title': 'ಅಜ್ಜಿಯ ಪುಟ್ಟ ಗಿಂಡಿ',
      // Scene text
      'bahubali_scene1':
          'ಬಹಳ ಹಿಂದೆ ಅಯೋಧ್ಯೆ ನಗರದಲ್ಲಿ ಋಷಭದೇವ ಎಂಬ ಮಹಾನ್ ರಾಜ ಇದ್ದರು. ಒಂದು ದಿನ ಅವರು ತಮ್ಮ ಆಸ್ಥಾನದಲ್ಲಿ ನೀಲಾಂಜನೆ ಎಂಬ ಸುಂದರ ನೃತ್ಯಗಾರ್ತಿಯನ್ನು ನೃತ್ಯಕ್ಕೆ ಕರೆದರು. ಅವಳು ಬಹಳ ಸುಂದರವಾಗಿ ನೃತ್ಯ ಮಾಡುತ್ತಿದ್ದಳು, ಆದರೆ ಇದ್ದಕ್ಕಿದ್ದಂತೆ ಕುಸಿದು ಬಿದ್ದು ಸಾವನ್ನಪ್ಪಿದಳು. ರಾಜರು ಮೌನವಾಗಿ ಕುಳಿತರು. "ಬದುಕು ಇಷ್ಟು ಬೇಗ ಮುಗಿದು ಹೋಗುವುದಾದರೆ, ನಾನು ಯಾವುದನ್ನು ಹಿಡಿದುಕೊಂಡಿದ್ದೇನೆ?" ಎಂದು ಯೋಚಿಸಿದರು.',
      'bahubali_scene2':
          'ರಾಜ ಋಷಭದೇವರು ತಮ್ಮ ಸಿಂಹಾಸನವನ್ನು ತ್ಯಜಿಸಿ ಮುನಿಯಾಗಲು ನಿರ್ಧರಿಸಿದರು. ಅವರೇ ಜೈನ ಧರ್ಮದ ಮೊದಲ ತೀರ್ಥಂಕರ ಋಷಭನಾಥರು. ಹೋಗುವ ಮೊದಲು ಅವರು ತಮ್ಮ ರಾಜ್ಯವನ್ನು ಮಕ್ಕಳಿಗೆ ಹಂಚಿದರು. ಹಿರಿಯ ಮಗ ಭರತನಿಗೆ ಉತ್ತರದ ಅಯೋಧ್ಯೆ ಸಿಕ್ಕಿತು. ಬಲಿಷ್ಠನಾದ ಬಾಹುಬಲಿಗೆ ದಕ್ಷಿಣದ ಪೌದನಪುರ ಸಿಕ್ಕಿತು. ಉಳಿದ ತೊಂಬತ್ತೆಂಟು ಮಕ್ಕಳಿಗೆ ಸಣ್ಣ ರಾಜ್ಯಗಳು ಸಿಕ್ಕವು. ಪುತ್ರಿಯರಾದ ಬ್ರಾಹ್ಮಿ ಮತ್ತು ಸುಂದರಿ ತಮ್ಮ ತಂದೆಯ ದಾರಿಯನ್ನೇ ಆರಿಸಿಕೊಂಡರು.',
      'bahubali_scene3':
          'ಭರತ ಶೂರ ಯೋಧನಾಗಿದ್ದರೂ ಅವನ ಆಸೆ ಬೆಳೆಯುತ್ತಲೇ ಇತ್ತು. ಒಂದು ದಿನ ಅವನ ಶಸ್ತ್ರಾಗಾರದಲ್ಲಿ ರತ್ನ ಚಕ್ರ ಎಂಬ ಮಾಂತ್ರಿಕ ಚಕ್ರ ಪ್ರತ್ಯಕ್ಷವಾಯಿತು. ಭರತ ಯಾವ ರಾಜನ ಕಡೆಗೆ ಅದನ್ನು ಕಳುಹಿಸಿದರೂ ಆ ರಾಜ ಸೋಲುತ್ತಿದ್ದ. ಭರತ ಒಂದಾದ ಮೇಲೊಂದು ರಾಜ್ಯವನ್ನು ಗೆದ್ದು ಮಹಾ ಚಕ್ರವರ್ತಿಯಾದ. ಆದರೆ ಗೆಲುವಿನೊಂದಿಗೆ ಮನೆಗೆ ಮರಳಿದಾಗ, ಚಕ್ರ ಇದ್ದಕ್ಕಿದ್ದಂತೆ ಅರಮನೆಯ ಬಾಗಿಲಲ್ಲಿ ನಿಂತು ಒಳಗೆ ಬರಲು ನಿರಾಕರಿಸಿತು.',
      'bahubali_scene4':
          'ಮಂತ್ರಿಗಳು ವಿವರಿಸಿದರು, "ಮಹಾರಾಜ, ನೀವು ಇನ್ನೂ ಸಂಪೂರ್ಣ ಚಕ್ರವರ್ತಿಯಾಗಿಲ್ಲ. ನಿಮ್ಮ ಸ್ವಂತ ಸಹೋದರರು ಇಂದಿಗೂ ತಮ್ಮ ರಾಜ್ಯಗಳನ್ನು ಆಳುತ್ತಿದ್ದಾರೆ." ಆಗ ಭರತ ತನ್ನ ಎಲ್ಲಾ ಸಹೋದರರಿಗೆ ಸಂದೇಶ ಕಳುಹಿಸಿದ: "ನನ್ನನ್ನು ರಾಜನೆಂದು ಒಪ್ಪಿ ತಲೆಬಾಗಿ — ಇಲ್ಲದಿದ್ದರೆ ಯುದ್ಧಕ್ಕೆ ಸಿದ್ಧರಾಗಿ." ತೊಂಬತ್ತೆಂಟು ಸಹೋದರರು ಈ ಸಂದೇಶವನ್ನು ಓದಿ ದುಃಖಿತರಾದರು. "ಶಾಶ್ವತವಲ್ಲದ ರಾಜ್ಯಕ್ಕಾಗಿ ನಮ್ಮ ಸ್ವಂತ ಅಣ್ಣನೊಂದಿಗೆ ಏಕೆ ಹೋರಾಡಬೇಕು?" ಎಂದು ಯೋಚಿಸಿ ತಮ್ಮ ರಾಜ್ಯಗಳನ್ನು ಬಿಟ್ಟು ತಂದೆಯ ಬಳಿ ಹೋಗಿ ಮುನಿಗಳಾದರು.',
      'bahubali_scene5':
          'ಅದೇ ಸಂದೇಶ ಪೌದನಪುರದಲ್ಲಿದ್ದ ಬಾಹುಬಲಿಗೂ ತಲುಪಿತು. ಅವನು ಅದನ್ನು ಓದಿ ನೆಟ್ಟಗೆ ನಿಂತ. "ನನ್ನ ಅಣ್ಣ ಪ್ರೀತಿಯಿಂದ ಕೇಳಿದ್ದರೆ ನನ್ನ ಇಡೀ ರಾಜ್ಯವನ್ನೇ ಸಂತೋಷದಿಂದ ಕೊಟ್ಟುಬಿಡುತ್ತಿದ್ದೆ," ಎಂದ. "ಆದರೆ ಅವನು ಪ್ರೀತಿಯಿಂದಲ್ಲ, ಅಹಂಕಾರದಿಂದ ಕೇಳುತ್ತಿದ್ದಾನೆ. ತಲೆಬಾಗು ಇಲ್ಲವೇ ಹೋರಾಡು ಎಂದು ಹೇಳಿದರೆ — ನಾನು ಹೋರಾಡಲು ಸಿದ್ಧ." ಶೀಘ್ರದಲ್ಲೇ ಎರಡು ಬೃಹತ್ ಸೈನ್ಯಗಳು ಯುದ್ಧಕ್ಕೆ ಮುಖಾಮುಖಿಯಾಗಿ ನಿಂತವು.',
      'bahubali_scene6':
          'ಎರಡೂ ರಾಜ್ಯಗಳ ಮಂತ್ರಿಗಳು ಸೇರಿ ಚಿಂತಿತರಾದರು. "ಈ ಇಬ್ಬರು ಬಲಿಷ್ಠ ಸಹೋದರರು ಹೋರಾಡಿದರೆ, ಸಾವಿರಾರು ನಿರಪರಾಧಿ ಸೈನಿಕರು ವ್ಯರ್ಥವಾಗಿ ಸಾಯುತ್ತಾರೆ." ಆದ್ದರಿಂದ ಅವರು ಒಂದು ಜಾಣ ಯೋಜನೆ ಮಾಡಿದರು: ಸಹೋದರರ ನಡುವೆ ಮಾತ್ರ ಮೂರು ಸ್ಪರ್ಧೆಗಳು, ಯಾವುದೇ ಆಯುಧವಿಲ್ಲದೆ. ಗೆದ್ದವನಿಗೇ ಎಲ್ಲವೂ. ಮೊದಲನೆಯದು ದೃಷ್ಟಿ ಯುದ್ಧ — ಕಣ್ಣು ಮಿಟುಕಿಸದೆ ನೋಡುವ ಸ್ಪರ್ಧೆ. ಇಬ್ಬರೂ ಒಬ್ಬರ ಕಣ್ಣಲ್ಲಿ ಒಬ್ಬರು ದೃಷ್ಟಿ ನೆಟ್ಟರು. ಬಾಹುಬಲಿಯ ದೃಷ್ಟಿ ಸ್ವಲ್ಪವೂ ಅಲುಗಾಡಲಿಲ್ಲ, ಭರತ ಮೊದಲು ಕಣ್ಣು ಮಿಟುಕಿಸಿದ.',
      'bahubali_scene7':
          'ನಂತರ ಬಂದದ್ದು ಜಲ ಯುದ್ಧ — ನೀರಿನ ಹೋರಾಟ. ಸರೋವರದಲ್ಲಿ ಆಳವಾಗಿ ನಿಂತು, ಇಬ್ಬರೂ ಸಹೋದರರು ಒಬ್ಬರ ಮುಖಕ್ಕೆ ಒಬ್ಬರು ನೀರು ಎರಚಿದರು. ಮೊದಲು ಸೋತು ಕೈಬಿಟ್ಟವನೇ ಸೋತವನು. ಭರತ ಎರಚಿದ ನೀರು ಬಾಹುಬಲಿಯ ಎದೆಯವರೆಗೆ ಮಾತ್ರ ತಲುಪುತ್ತಿತ್ತು, ಮುಖವನ್ನು ಮುಟ್ಟುತ್ತಲೇ ಇರಲಿಲ್ಲ. ಆದರೆ ಬಾಹುಬಲಿ ಎರಚಿದಾಗ, ನೀರು ಎಷ್ಟು ರಭಸದಿಂದ ಬಂತೆಂದರೆ ಭರತ ಸರೋವರದಲ್ಲೇ ಕುಸಿದು ಕುಳಿತ. ಬಾಹುಬಲಿ ಮತ್ತೆ ಗೆದ್ದ.',
      'bahubali_scene8':
          'ಕೊನೆಯ ಸ್ಪರ್ಧೆ ಮಲ್ಲ ಯುದ್ಧ — ಕುಸ್ತಿ. ಮೊದಲಿಗೆ ಇಬ್ಬರೂ ಸಹೋದರರು ಸಮಬಲರಾಗಿದ್ದರು. ಆದರೆ ಭರತನ ಅಹಂಕಾರದಿಂದಾಗಿ ತನ್ನ ತೊಂಬತ್ತೆಂಟು ಸಹೋದರರು ರಾಜ್ಯ ಕಳೆದುಕೊಂಡದ್ದು ಬಾಹುಬಲಿಗೆ ನೆನಪಾಯಿತು, ಅವನು ಪೂರ್ಣ ಶಕ್ತಿಯಿಂದ ಹೋರಾಡಿದ. ಭರತ ಸುಸ್ತಾದ. ಬಾಹುಬಲಿ ತನ್ನ ಅಣ್ಣನನ್ನು ಎರಡೂ ಕೈಗಳಿಂದ ತಲೆಯ ಮೇಲಕ್ಕೆ ಎತ್ತಿ ಹಿಡಿದ. ನೋಡುತ್ತಿದ್ದ ಜನರ ಉಸಿರು ನಿಂತಿತು — ಇನ್ನು ಭರತನ ಕಥೆ ಮುಗಿಯಿತು ಎಂದುಕೊಂಡರು.',
      'bahubali_scene9':
          'ಅಣ್ಣನನ್ನು ಗಾಳಿಯಲ್ಲಿ ಎತ್ತಿ ಹಿಡಿದಿದ್ದಾಗ, ಇದ್ದಕ್ಕಿದ್ದಂತೆ ಬಾಹುಬಲಿಗೆ ಒಂದು ಆಲೋಚನೆ ಬಂತು. ನಾನೇನು ಮಾಡುತ್ತಿದ್ದೇನೆ? ಅವನು ಯೋಚಿಸಿದ: "ನನ್ನ ತಂದೆ ಈ ರಾಜ್ಯವನ್ನು ಮನಃಪೂರ್ವಕವಾಗಿ ತ್ಯಜಿಸಿದರು. ನನ್ನ ಸಹೋದರರೂ ತ್ಯಜಿಸಿದರು. ಆದರೆ ನಾನು ನನ್ನ ಸ್ವಂತ ಅಣ್ಣನನ್ನೇ ಕೊಲ್ಲಲು ಹೊರಟಿದ್ದೇನೆ — ಯಾರಿಗೂ ಬೇಡವಾದ ಭೂಮಿಗಾಗಿ." ದುಃಖದಿಂದ ತುಂಬಿದ ಬಾಹುಬಲಿ ಭರತನನ್ನು ಮೆಲ್ಲನೆ ಸುರಕ್ಷಿತವಾಗಿ ಕೆಳಗಿಳಿಸಿದ. ನಂತರ ಸಂಪೂರ್ಣ ಮೌನವಾಗಿ, ಆಳವಾದ ಚಿಂತನೆಯಲ್ಲಿ ನಿಂತುಬಿಟ್ಟ.',
      'bahubali_scene10':
          'ಎಲ್ಲರ ಮುಂದೆ ಸೋತದ್ದಕ್ಕೆ ಭರತನಿಗೆ ನಾಚಿಕೆ ಮತ್ತು ಕೋಪ ಬಂತು. ಆಯುಧ ಬಳಸಬಾರದೆಂಬ ನಿಯಮವನ್ನು ಮುರಿದು, ಚಿಂತನೆಯಲ್ಲಿ ಮಗ್ನನಾಗಿದ್ದ ಬಾಹುಬಲಿಯ ಮೇಲೆ ತನ್ನ ಮಾಂತ್ರಿಕ ರತ್ನ ಚಕ್ರವನ್ನು ಪ್ರಯೋಗಿಸಿದ. ಆದರೆ ಆ ಚಕ್ರ ತನ್ನ ಒಡೆಯನ ಸ್ವಂತ ರಕ್ತಸಂಬಂಧಿಗೆ ಎಂದಿಗೂ ಹಾನಿ ಮಾಡುತ್ತಿರಲಿಲ್ಲ. ಅದು ಬಾಹುಬಲಿಗೆ ಮೂರು ಸುತ್ತು ಬಂದು ಅವನ ಪಕ್ಕದಲ್ಲಿ ಶಾಂತವಾಗಿ ನಿಂತಿತು. ಭರತನಿಗೆ ಕೊನೆಗೂ ತನ್ನ ತಪ್ಪಿನ ಅರಿವಾಗಿ ಕ್ಷಮೆ ಕೇಳಿದ. ಬಾಹುಬಲಿ ಹೇಳಿದ, "ಇನ್ನು ಮೇಲೆ ನನಗೆ ಈ ಲೌಕಿಕ ಜೀವನ ಬೇಡ." ತನ್ನ ರಾಜ್ಯವನ್ನು ಭರತನಿಗೆ ಕೊಟ್ಟು, ರಾಜವಸ್ತ್ರಗಳನ್ನು ತ್ಯಜಿಸಿ, ಕಾಡಿನ ಕಡೆಗೆ ನಡೆದ.',
      'bahubali_scene11':
          'ಬಾಹುಬಲಿ ನಿಜವಾದ ಜ್ಞಾನವನ್ನು ಪಡೆಯಲು ಬಯಸಿದ. ಆದರೆ ತಂದೆಯ ಆಶ್ರಮಕ್ಕೆ ಹೋಗಲಿಲ್ಲ, ಏಕೆಂದರೆ ಅಲ್ಲಿ ತನಗಿಂತ ಮೊದಲು ಮುನಿಗಳಾಗಿದ್ದ ತೊಂಬತ್ತೆಂಟು ತಮ್ಮಂದಿರ ಮುಂದೆ ತಲೆಬಾಗಬೇಕಾಗುತ್ತಿತ್ತು. ಆ ಆಲೋಚನೆ ಅವನೊಳಗೆ ಸದ್ದಿಲ್ಲದೆ ಕುಳಿತಿತ್ತು. ಆದ್ದರಿಂದ ಅವನು ಒಂದೇ ಸ್ಥಳದಲ್ಲಿ ಒಬ್ಬಂಟಿಯಾಗಿ ನಿಂತು ಧ್ಯಾನ ಮಾಡಿದ. ಪೂರ್ತಿ ಒಂದು ವರ್ಷ ಅಷ್ಟು ಸ್ಥಿರವಾಗಿ ನಿಂತನೆಂದರೆ ಅವನ ಕಾಲುಗಳ ಸುತ್ತ ಬಳ್ಳಿಗಳು ಬೆಳೆದವು, ಪಾದಗಳ ಬಳಿ ಹುತ್ತಗಳು ಎದ್ದವು. ಆದರೂ ನಿಜವಾದ ಜ್ಞಾನ ಬರಲಿಲ್ಲ.',
      'bahubali_scene12':
          'ಋಷಭನಾಥರು ಇದೆಲ್ಲವನ್ನೂ ದೂರದಿಂದ ನೋಡಿ ಬಾಹುಬಲಿಯ ಸಹೋದರಿಯರಾದ ಬ್ರಾಹ್ಮಿ ಮತ್ತು ಸುಂದರಿಯನ್ನು ಕಳುಹಿಸಿದರು. ಅವರು ಬಂದು ಪ್ರೀತಿಯಿಂದ ಹೇಳಿದರು, "ಅಣ್ಣಾ, ಆನೆಯಿಂದ ಕೆಳಗಿಳಿ, ನಿನಗೆ ಜ್ಞಾನ ಸಿಗುತ್ತದೆ." ಬಾಹುಬಲಿ ಕಣ್ಣು ತೆರೆದು ತಾನು ಯಾವ ಆನೆಯ ಮೇಲೆ ನಿಂತಿದ್ದೇನೆ ಎಂದು ಕೆಳಗೆ ನೋಡಿದ. ಆಗ ಅವನಿಗೆ ಅರ್ಥವಾಯಿತು. ಆ ಆನೆ ಅವನ ಸ್ವಂತ ಅಹಂಕಾರವಾಗಿತ್ತು — ತಮ್ಮಂದಿರ ಮುಂದೆ ತಲೆಬಾಗದ ಹಠ, ಮತ್ತು ತಾನು ಭರತನ ನೆಲದಲ್ಲಿ ನಿಂತಿದ್ದೇನೆ ಎಂಬ ಭಾವನೆ. ಆ ಅಹಂಕಾರವನ್ನು ಬಿಟ್ಟ ಕ್ಷಣವೇ, ಅವನಿಗೆ ಶುದ್ಧ ಜ್ಞಾನ ಪ್ರಾಪ್ತವಾಯಿತು.',
      'bahubali_scene13':
          'ಭರತ ಹಲವು ವರ್ಷಗಳ ಕಾಲ ಚಕ್ರವರ್ತಿಯಾಗಿ ಆಳಿದ. ಒಂದು ದಿನ ತನ್ನ ಕೋಣೆಯಲ್ಲಿ ಅಲಂಕಾರ ಮಾಡಿಕೊಳ್ಳುವಾಗ ಬೆರಳಿನಿಂದ ಒಂದು ಉಂಗುರ ಜಾರಿ ಬಿತ್ತು. ಆ ಬರಿಯ ಬೆರಳನ್ನು ನೋಡಿ ಅದು ಸಪ್ಪೆಯಾಗಿ ಕಾಣಿಸಿತು. ಆಗ ಅವನು ಒಂದೊಂದಾಗಿ ತನ್ನ ಆಭರಣಗಳನ್ನು ತೆಗೆದ — ಮತ್ತು ಕೆಳಗೆ ವಯಸ್ಸಾಗುತ್ತಿರುವ ತನ್ನ ದೇಹವನ್ನು ಕಂಡ. ತನ್ನನ್ನು ಸುಂದರವಾಗಿ ಕಾಣಿಸಿದ್ದು ಆಭರಣಗಳೇ, ತನ್ನ ದೇಹವೂ ಉಳಿದೆಲ್ಲದರಂತೆ ನಿಧಾನವಾಗಿ ಮಾಸುತ್ತಿದೆ ಎಂದು ಅರಿತ. ಭರತ ಕೂಡ ತನ್ನ ರಾಜ್ಯವನ್ನು ತ್ಯಜಿಸಿ, ಮುನಿಯಾಗಿ, ಶಾಂತಿಯನ್ನು ಕಂಡುಕೊಂಡ.',
      'bahubali_scene14':
          'ಸಾವಿರಾರು ವರ್ಷಗಳ ನಂತರ, ಕರ್ನಾಟಕದಲ್ಲಿ ಚಾವುಂಡರಾಯ ಎಂಬ ಮಂತ್ರಿ ಇದ್ದರು. ಒಂದು ದಿನ ಅವರ ತಾಯಿ ಕಲಾಲದೇವಿ ಒಬ್ಬ ಮುನಿಗಳಿಂದ ಬಾಹುಬಲಿಯ ಕಥೆಯನ್ನು ಕೇಳಿದರು, ಮತ್ತು ಒಮ್ಮೆ ಪೌದನಪುರದಲ್ಲಿ ಅವನ ಬೃಹತ್ ಚಿನ್ನದ ಪ್ರತಿಮೆ ನಿಂತಿತ್ತು ಎಂಬುದನ್ನೂ ಕೇಳಿದರು. ಅಂತಹ ಪ್ರತಿಮೆಯನ್ನು ತಮ್ಮ ಕಣ್ಣಿಂದ ನೋಡಬೇಕೆಂಬ ಆಸೆ ಅವರಿಗೆ ಹುಟ್ಟಿತು. ತಾಯಿಯ ಆಸೆಯನ್ನು ಪೂರೈಸಲು ಚಾವುಂಡರಾಯ ಅದನ್ನು ಹುಡುಕಿಕೊಂಡು ಹೊರಟರು, ಒಂದು ರಾತ್ರಿ ಶ್ರವಣಬೆಳಗೊಳ ಎಂಬ ಸ್ಥಳದಲ್ಲಿ ತಂಗಿದರು.',
      'bahubali_scene15':
          'ಆ ರಾತ್ರಿ ತಾಯಿ ಮತ್ತು ಮಗ ಇಬ್ಬರಿಗೂ ಒಂದೇ ಕನಸು ಬಿತ್ತು. ಜೈನ ದೇವಿ ಪದ್ಮಾವತಿ ಪ್ರತ್ಯಕ್ಷಳಾಗಿ ಚಾವುಂಡರಾಯರಿಗೆ ಹೇಳಿದಳು, "ನೀನು ನಿಂತ ಸ್ಥಳದಿಂದಲೇ ಒಂದು ಬಾಣ ಬಿಡು. ಅದು ಎಲ್ಲಿ ಬೀಳುತ್ತದೋ ಅಲ್ಲಿ ನಿನಗೆ ಬಾಹುಬಲಿ ಸಿಗುತ್ತಾನೆ." ಬೆಳಿಗ್ಗೆ ಅವರು ಬಾಣ ಬಿಟ್ಟರು. ಅದು ಕಣಿವೆಯನ್ನು ದಾಟಿ ವಿಂಧ್ಯಗಿರಿ ಎಂಬ ದೊಡ್ಡ ಬೆಟ್ಟಕ್ಕೆ ಬಡಿಯಿತು — ಆ ಕ್ಷಣದಲ್ಲೇ ಚಾವುಂಡರಾಯರಿಗೆ ಆ ಬಂಡೆಯಲ್ಲೇ ಎತ್ತರವಾಗಿ ನಿಂತ ಬಾಹುಬಲಿಯ ದರ್ಶನವಾಯಿತು.',
      'bahubali_scene16':
          'ಚಾವುಂಡರಾಯ ತಕ್ಷಣವೇ ಈ ಮಹಾ ಕಾರ್ಯವನ್ನು ಆರಂಭಿಸಿದರು. ಅರಿಷ್ಟನೇಮಿ ಎಂಬ ಶ್ರೇಷ್ಠ ಶಿಲ್ಪಿಯ ಮಾರ್ಗದರ್ಶನದಲ್ಲಿ, ಅನೇಕ ನುರಿತ ಶಿಲ್ಪಿಗಳು ಹನ್ನೆರಡು ವರ್ಷಗಳ ಕಾಲ ಆ ಬೆಟ್ಟವನ್ನು ಕೆತ್ತಿದರು. ಕ್ರಿ.ಶ. 981ರಲ್ಲಿ ಮೂರ್ತಿ ಪೂರ್ಣಗೊಂಡಿತು — ಐವತ್ತೇಳು ಅಡಿ ಎತ್ತರ, ಒಂದೇ ಶಿಲೆಯಿಂದ ಕೆತ್ತಿದ್ದು, ಕಾಲುಗಳ ಸುತ್ತ ಬಳ್ಳಿಗಳು ಸುತ್ತಿಕೊಂಡು ಶಾಂತವಾಗಿ ನಿಂತಿತ್ತು. ಆದರೆ ತಾನು ಕಟ್ಟಿಸಿದ ಈ ಸುಂದರ ಮೂರ್ತಿಯನ್ನು ನೋಡಿದ ಚಾವುಂಡರಾಯರ ಮನಸ್ಸು ಅಹಂಕಾರದಿಂದ ತುಂಬಿತು.',
      'bahubali_scene17':
          'ಮಹಾಮಸ್ತಕಾಭಿಷೇಕ ಎಂಬ ಭವ್ಯ ಸಮಾರಂಭ ಆರಂಭವಾಯಿತು. ಅರ್ಚಕರು ಮೂರ್ತಿಯ ಮೇಲೆ ಕೊಡ ಕೊಡ ಹಾಲನ್ನು ಸುರಿದರು — ಆದರೆ ಒಂದು ಹನಿಯೂ ಬಾಹುಬಲಿಯ ಸೊಂಟವನ್ನು ದಾಟಿ ಹರಿಯಲಿಲ್ಲ. ಆಗ ಗುಳ್ಳಕಾಯಜ್ಜಿ ಎಂಬ ಬಡ ಅಜ್ಜಿ ಒಂದು ಸಣ್ಣ ಗಿಂಡಿಯಲ್ಲಿ ಹಾಲು ಹಿಡಿದು ಮುಂದೆ ಬಂದರು. ಜನ ಅವರನ್ನು ನೋಡಿ ನಕ್ಕರು. ಆದರೆ ಅವರು ಹಾಲನ್ನು ಸುರಿದ ಕೂಡಲೇ, ಹಾಲು ಕೆಳಗಿನವರೆಗೂ ಹರಿದು ಬಾಹುಬಲಿಯ ಪಾದಗಳನ್ನು ತೊಳೆಯಿತು. ಚಾವುಂಡರಾಯರಿಗೆ ತಕ್ಷಣ ಅರ್ಥವಾಯಿತು: ಹಾಲನ್ನು ತಡೆದಿದ್ದು ಅವರ ಸ್ವಂತ ಅಹಂಕಾರವೇ. ಇಂದಿಗೂ ಈ ಭವ್ಯ ಸಮಾರಂಭ ಹನ್ನೆರಡು ವರ್ಷಗಳಿಗೊಮ್ಮೆ ನಡೆಯುತ್ತದೆ.',
      // Story Reader
      'page_label': 'ಪುಟ',
      'chapter_complete_title': 'ಅಧ್ಯಾಯ ಮುಗಿಯಿತು!',
      'quiz_time_title': 'ರಸಪ್ರಶ್ನೆ ಸಮಯ!',
      'quiz_time_subtitle': 'ನಿಮಗೆ ಎಷ್ಟು ನೆನಪಿದೆ ನೋಡೋಣ!',
      'tap_to_continue': 'ಮುಂದುವರಿಸಲು ಟ್ಯಾಪ್ ಮಾಡಿ',
      // Home
      'story_meta_scenes': '@count ದೃಶ್ಯಗಳು',
      'story_meta_time': '@minutes ನಿಮಿಷ',
      'story_meta_chapters': '@count ಅಧ್ಯಾಯಗಳು',
      'stories_section': 'ಕಥೆಗಳು',
      'streak_label': 'ಸ್ಟ್ರೀಕ್',
      'chapters': 'ಅಧ್ಯಾಯಗಳು',
      'scenes': 'ದೃಶ್ಯಗಳು',
      'min_read': 'ನಿಮಿಷ ಓದು',
      'comic_pages': 'ಚಿತ್ರಕಥೆ ಪುಟಗಳು',
      'story_detail_description':
          'ಇಬ್ಬರು ಸಹೋದರರು. ಮೂರು ಶಾಂತಿಯುತ ಸ್ಪರ್ಧೆಗಳು. ಒಂದು ಮಹಾನ್ ಅರಿವು. ಇಂದಿಗೂ ಲಕ್ಷಾಂತರ ಜನರಿಗೆ ಸ್ಫೂರ್ತಿ ನೀಡುವ ಒಂದು ಪ್ರತಿಮೆ.',
      'read_story': 'ಕಥೆ ಓದಿ',
      'read_story_description':
          'ಅಧ್ಯಾಯಗಳು ಮತ್ತು ಕಥನದೊಂದಿಗೆ ಕಥೆಯನ್ನು ಸಾಂಪ್ರದಾಯಿಕವಾಗಿ ಅನುಭವಿಸಿ.',
      'read_comic': 'ಚಿತ್ರಕಥೆ ಓದಿ',
      'read_comic_description':
          'ಜೀವಂತ ಚಿತ್ರಗಳೊಂದಿಗೆ ಚಿತ್ರಕಥೆಯ ಶೈಲಿಯಲ್ಲಿ ಕಥೆಯನ್ನು ಆನಂದಿಸಿ.',
      'continue_reading': 'ಓದುವುದನ್ನು ಮುಂದುವರಿಸಿ',
      'resume_at_scene': '@total ರಲ್ಲಿ ದೃಶ್ಯ @n',
      'start_over': 'ಮೊದಲಿನಿಂದ ಓದಿ',
      'comic_button': 'ಚಿತ್ರಕಥೆ',
      'continue_comic': 'ಮುಂದುವರಿಸಿ',
      'comic_page_progress': '@total ರಲ್ಲಿ ಪುಟ @n',
      'comic_zoom_open': 'ಚಿತ್ರಕಥೆ ವರ್ಧಕವನ್ನು ತೆರೆಯಿರಿ',
      'comic_zoom_close': 'ಚಿತ್ರಕಥೆ ವರ್ಧಕವನ್ನು ಮುಚ್ಚಿರಿ',
      'comic_zoom_in': 'ಹೆಚ್ಚಿಸಿ ನೋಡಿ',
      'comic_zoom_out': 'ಕಡಿಮೆ ಮಾಡಿ ನೋಡಿ',
      'story_progress_detail': 'ಅಧ್ಯಾಯ @n • @percent%',
      'comic_progress_detail': 'ಪುಟ @n • @percent%',
      'virtue_ahimsa': 'ಅಹಿಂಸೆ',
      'virtue_humility': 'ವಿನಮ್ರತೆ',
      'virtue_forgiveness': 'ಕ್ಷಮೆ',
      'virtue_peace': 'ಶಾಂತಿ',
      'virtue_truth': 'ಸತ್ಯ',
      'virtue_nonattachment': 'ಅಪರಿಗ್ರಹ',
      'virtue_egoconquest': 'ಅಹಂಕಾರ ಗೆಲುವು',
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
      'char_rishabhadeva': 'ಋಷಭದೇವ',
      'char_brahmi': 'ಬ್ರಾಹ್ಮಿ',
      'char_sundari': 'ಸುಂದರಿ',
      'char_chavundaraya': 'ಚಾವುಂಡರಾಯ',
      'char_gullakayajji': 'ಗುಳ್ಳಕಾಯಜ್ಜಿ',
      'char_neelanjana': 'ನೀಲಾಂಜನೆ',
      'char_kalaladevi': 'ಕಲಾಲದೇವಿ',
      'char_padmavati': 'ಪದ್ಮಾವತಿ',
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
      'badges_earned_count': 'ಗಳಿಸಿದ್ದು: @total ರಲ್ಲಿ @count',
      'badges_empty':
          'ಇನ್ನೂ ಯಾವ ಬ್ಯಾಡ್ಜ್ ಇಲ್ಲ — ಒಂದು ಕಥೆ ಓದಿ, ರಸಪ್ರಶ್ನೆ ಪೂರ್ಣಗೊಳಿಸಿ, ಅಥವಾ ಚಿತ್ರಕಥೆ ತೆರೆದು ನಿಮ್ಮ ಮೊದಲ ಬ್ಯಾಡ್ಜ್ ಗೆಲ್ಲಿ!',
      'view_all_badges': 'ಎಲ್ಲಾ ಬ್ಯಾಡ್ಜ್‌ಗಳನ್ನು ನೋಡಿ',
      'all_badges_title': 'ಎಲ್ಲಾ ಬ್ಯಾಡ್ಜ್‌ಗಳು',
      'history_title': 'ಕಥೆಯ ಇತಿಹಾಸ',
      // Profile — journey redesign
      'profile_journey_title': 'ನಿಮ್ಮ ಪಯಣ',
      'profile_journey_subtitle': 'ಪ್ರತಿ ಹೆಜ್ಜೆಯೂ ನಿಮ್ಮನ್ನು ಬೆಳೆಸುತ್ತದೆ!',
      'milestone_first_story': 'ಮೊದಲ ಕಥೆ',
      'milestone_first_quiz': 'ಮೊದಲ ರಸಪ್ರಶ್ನೆ',
      'milestone_streak_3': '3 ದಿನ ಸ್ಟ್ರೀಕ್',
      'milestone_first_badge': 'ಮೊದಲ ಬ್ಯಾಡ್ಜ್',
      'milestone_five_stories': '5 ಕಥೆಗಳು',
      'profile_week_title': 'ಈ ವಾರ',
      'profile_week_days': '@goal ರಲ್ಲಿ @count ಓದುವ ದಿನಗಳು',
      'profile_week_start': 'ಇಂದು ಓದಿ ವಾರವನ್ನು ಆರಂಭಿಸಿ!',
      'profile_week_keep_going': 'ಚೆನ್ನಾಗಿದೆ! ಹೀಗೇ ಮುಂದುವರಿಸಿ!',
      'profile_week_done': 'ವಾರದ ಗುರಿ ಪೂರ್ಣ — ಭಲೇ!',
      'profile_next_goal_title': 'ಮುಂದಿನ ಗುರಿ',
      'goal_first_story': 'ನಿಮ್ಮ ಮೊದಲ ಕಥೆ ಮುಗಿಸಿ',
      'goal_streak_3': '3 ದಿನಗಳ ಸ್ಟ್ರೀಕ್ ಬೆಳೆಸಿ',
      'goal_first_badge': 'ನಿಮ್ಮ ಮೊದಲ ಬ್ಯಾಡ್ಜ್ ಗೆಲ್ಲಿ',
      'goal_five_stories': 'ಐದು ಕಥೆಗಳನ್ನು ಓದಿ',
      'goal_all_badges': 'ಎಲ್ಲಾ ಬ್ಯಾಡ್ಜ್‌ಗಳನ್ನು ಸಂಗ್ರಹಿಸಿ',
      'goal_all_done': 'ಎಲ್ಲಾ ಗುರಿಗಳು ಪೂರ್ಣ — ಅದ್ಭುತ!',
      'profile_badge_shelf_title': 'ಬ್ಯಾಡ್ಜ್ ಶೆಲ್ಫ್',
      'profile_badge_shelf_subtitle':
          'ಬ್ಯಾಡ್ಜ್‌ಗಳನ್ನು ಸಂಗ್ರಹಿಸಿ ನಿಮ್ಮ ಸಾಧನೆ ತೋರಿಸಿ!',
      'profile_badges_more': '+@count ಇನ್ನಷ್ಟು',
      'view_all': 'ಎಲ್ಲಾ ನೋಡಿ',
      'profile_level': 'ಹಂತ @level',
      'profile_xp': '@total ರಲ್ಲಿ @current XP',
      'profile_words_subtitle': 'ನೀವು ಕಂಡುಕೊಂಡ ಜೈನ ಪದಗಳು.',
      'profile_words_count': '@count ಪದಗಳು',
      'profile_history_title': 'ಓದಿದ ಇತಿಹಾಸ',
      'profile_history_subtitle':
          'ನೀವು ಪೂರ್ಣಗೊಳಿಸಿದ ಮತ್ತು ಇತ್ತೀಚೆಗೆ ಓದಿದ ಕಥೆಗಳು.',
      'profile_history_empty': 'ಇನ್ನೂ ಯಾವ ಕಥೆ ಇಲ್ಲ',
      'profile_history_reading': 'ಈಗ ಓದುತ್ತಿದ್ದೀರಿ',
      'day_letter_1': 'ಸೋ',
      'day_letter_2': 'ಮಂ',
      'day_letter_3': 'ಬು',
      'day_letter_4': 'ಗು',
      'day_letter_5': 'ಶು',
      'day_letter_6': 'ಶ',
      'day_letter_7': 'ಭಾ',
      'choose_avatar': 'ಅವತಾರ ಆಯ್ಕೆಮಾಡಿ',
      'avatar_upload': 'ಗ್ಯಾಲರಿಯಿಂದ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ',
      'avatar_permission_title': 'ಗ್ಯಾಲರಿ ಅನುಮತಿ ಬೇಕು',
      'avatar_permission_message':
          'ನಿಮ್ಮ ಸ್ವಂತ ಚಿತ್ರ ಬಳಸಲು ಸಾಧನದ ಸೆಟ್ಟಿಂಗ್‌ಗಳಲ್ಲಿ ಫೋಟೊ ಅನುಮತಿ ನೀಡಿ.',
      'avatar_upload_failed_title': 'ಆ ಚಿತ್ರ ಬಳಸಲಾಗಲಿಲ್ಲ',
      'avatar_upload_failed_message': 'ದಯವಿಟ್ಟು ಬೇರೆ ಚಿತ್ರ ಆಯ್ಕೆಮಾಡಿ.',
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
      'badge_comic_explorer_title': 'ಚಿತ್ರಕಥಾ ಅನ್ವೇಷಕ',
      'badge_comic_explorer_desc':
          'ಒಂದು ಚಿತ್ರಕಥೆಯನ್ನು ಎಲ್ಲಾ 3 ಭಾಷೆಗಳಲ್ಲಿ ಪೂರ್ಣಗೊಳಿಸಿ.',
      'badge_first_comic_title': 'ಮೊದಲ ಚಿತ್ರಕಥೆ',
      'badge_first_comic_desc': 'ಒಂದು ಚಿತ್ರಕಥೆಯನ್ನು ಕೊನೆಯವರೆಗೂ ಓದಿ.',
      'badge_page_turner_title': 'ಪುಟ ತಿರುಗಿಸುವವ',
      'badge_page_turner_desc': 'ಚಿತ್ರಕಥೆಯ 25 ಪುಟಗಳನ್ನು ತಿರುಗಿಸಿ.',
      'badge_comic_fan_title': 'ಚಿತ್ರಕಥಾ ಅಭಿಮಾನಿ',
      'badge_comic_fan_desc': 'ಒಂದು ಚಿತ್ರಕಥೆಯನ್ನು 3 ಬಾರಿ ಪೂರ್ಣಗೊಳಿಸಿ.',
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
      'settings_appearance': 'ಗೋಚರತೆ',
      'theme_light': 'ತಿಳಿ',
      'theme_dark': 'ಗಾಢ',
      'theme_system': 'ಸಿಸ್ಟಂ',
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
      // Settings — notifications
      'settings_notifications': 'ಸೂಚನೆಗಳು',
      'settings_daily_reminder': 'ದೈನಂದಿನ ಓದುವ ಜ್ಞಾಪನೆ',
      'settings_streak_risk_warning': 'ಸ್ಟ್ರೀಕ್ ಮುರಿಯುವ ಎಚ್ಚರಿಕೆ',
      'settings_notifications_hint':
          'ಇನ್ನೂ ಆನ್ ಆಗಿಲ್ಲ — ಸೂಚನೆಗಳನ್ನು ಹೊಂದಿಸಿದ ನಂತರ ಇವು ಜ್ಞಾಪನೆಗಳನ್ನು ಕಳುಹಿಸುತ್ತವೆ. ನಿಮ್ಮ ಆಯ್ಕೆ ಆಗಲೇ ಉಳಿಸಲಾಗಿದೆ.',
      // Settings — reading preferences
      'settings_line_spacing': 'ಸಾಲಿನ ಅಂತರ',
      'line_spacing_compact': 'ಸಂಕುಚಿತ',
      'line_spacing_normal': 'ಸಾಮಾನ್ಯ',
      'line_spacing_relaxed': 'ವಿಶಾಲ',
      'settings_dyslexia_font': 'ಡಿಸ್ಲೆಕ್ಸಿಯಾ-ಸ್ನೇಹಿ ಫಾಂಟ್',
      'settings_dyslexia_font_hint':
          'ಅಗಲವಾದ, ಸ್ಪಷ್ಟವಾಗಿ ಗುರುತಿಸಬಹುದಾದ ಅಕ್ಷರಗಳ ಫಾಂಟ್ ಬಳಸುತ್ತದೆ.',
      'settings_reading_preview_label': 'ಮುನ್ನೋಟ',
      'settings_reading_preview_text':
          'ಕಮಲವು ದಳದಿಂದ ದಳಕ್ಕೆ, ತಾಳ್ಮೆಯಿಂದ ಮತ್ತು ನಿಧಾನವಾಗಿ ಅರಳುತ್ತದೆ.',
      // Settings — data management
      'settings_data_management': 'ದತ್ತಾಂಶ ನಿರ್ವಹಣೆ',
      'settings_clear_cache': 'ಕ್ಯಾಶ್ ಅಳಿಸಿ',
      'settings_clear_cache_hint':
          'ಹಂಚಿಕೆಗಾಗಿ ರಚಿಸಿದ ಚಿತ್ರಗಳಂತಹ ತಾತ್ಕಾಲಿಕ ಫೈಲ್‌ಗಳನ್ನು ತೆಗೆದುಹಾಕುತ್ತದೆ.',
      'settings_clear_cache_done':
          '@count ತಾತ್ಕಾಲಿಕ ಫೈಲ್‌ಗಳನ್ನು ತೆಗೆದುಹಾಕಲಾಗಿದೆ.',
      'settings_clear_cache_empty': 'ಕ್ಯಾಶ್ ಈಗಾಗಲೇ ಖಾಲಿಯಾಗಿತ್ತು.',
      'settings_export_data': 'ನನ್ನ ಡೇಟಾ ರಫ್ತು ಮಾಡಿ',
      'settings_export_data_hint':
          'ಈ ಮಗುವಿನ ಪ್ರಗತಿಯ ಪ್ರತಿಯನ್ನು JSON ಫೈಲ್ ಆಗಿ ಉಳಿಸುತ್ತದೆ.',
      'settings_export_data_failed': 'ನಿಮ್ಮ ಡೇಟಾ ರಫ್ತು ಆಗಲಿಲ್ಲ',
      // Settings — help
      'settings_help_title': 'ಸಹಾಯ ಮತ್ತು ಪ್ರಶ್ನೋತ್ತರ',
      'settings_faq_q1': 'ನಾನು ಭಾಷೆಯನ್ನು ಹೇಗೆ ಬದಲಾಯಿಸಲಿ?',
      'settings_faq_a1':
          'ಸೆಟ್ಟಿಂಗ್‌ಗಳನ್ನು ತೆರೆದು ಡೀಫಾಲ್ಟ್ ಭಾಷೆಯಡಿ ಒಂದು ಭಾಷೆಯನ್ನು ಟ್ಯಾಪ್ ಮಾಡಿ, ಅಥವಾ ಕಥೆಯೊಳಗಿನ ಭಾಷಾ ಬದಲಾವಣೆ ಬಟನ್ ಬಳಸಿ.',
      'settings_faq_q2': 'ಓದುವ ಸ್ಟ್ರೀಕ್ ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ?',
      'settings_faq_a2':
          'ಸತತ ದಿನಗಳಂದು ಆ್ಯಪ್ ತೆರೆಯುವುದರಿಂದ ಸ್ಟ್ರೀಕ್ ಹೆಚ್ಚಾಗುತ್ತದೆ. ಒಂದು ದಿನ ತಪ್ಪಿದರೆ ಅದು ಮತ್ತೆ 1 ಕ್ಕೆ ಮರಳುತ್ತದೆ.',
      'settings_faq_q3': 'ದೈನಂದಿನ ಓದುವ ಮಿತಿಯನ್ನು ಹೇಗೆ ಹೊಂದಿಸಲಿ?',
      'settings_faq_a3':
          'ಪ್ರೊಫೈಲ್ ಟ್ಯಾಬ್‌ನಿಂದ ಪೋಷಕರ ವಲಯ ತೆರೆಯಿರಿ, ನಿಮ್ಮ ಪಿನ್ ನಮೂದಿಸಿ, ನಂತರ ಕುಟುಂಬ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ನಲ್ಲಿ ದೈನಂದಿನ ಓದಿನ ಗುರಿಯನ್ನು ಆಯ್ಕೆಮಾಡಿ.',
      'settings_faq_q4': 'ನಾನು ನನ್ನ ಪೋಷಕರ ಪಿನ್ ಮರೆತಿದ್ದೇನೆ — ಏನು ಮಾಡಲಿ?',
      'settings_faq_a4':
          'ಪೋಷಕರ ವಲಯ ಪರದೆಯಲ್ಲಿ "ಪಿನ್ ಮರೆತಿರಾ?" ಟ್ಯಾಪ್ ಮಾಡಿ. ಇದು ಪಿನ್ ಅನ್ನು ಮರುಹೊಂದಿಸುತ್ತದೆ, ಆದರೆ ಮಗುವಿನ ಪ್ರಗತಿಯನ್ನೂ ಅಳಿಸುತ್ತದೆ, ಹಾಗಾಗಿ ಇದನ್ನು ಬೀಗ ತೆರೆಯುವ ದಾರಿಯಾಗಿ ಬಳಸಲಾಗದು.',
      'settings_feedback': 'ಪ್ರತಿಕ್ರಿಯೆ ಕಳುಹಿಸಿ',
      'settings_feedback_hint':
          'ನಿಮ್ಮ ಆಲೋಚನೆಗಳನ್ನು ಇಮೇಲ್ ಮಾಡಿ ಅಥವಾ ಸಮಸ್ಯೆಯನ್ನು ವರದಿ ಮಾಡಿ.',
      'settings_feedback_subject': 'Balnadu ಪ್ರತಿಕ್ರಿಯೆ',
      'settings_feedback_failed': 'ನಿಮ್ಮ ಇಮೇಲ್ ಆ್ಯಪ್ ತೆರೆಯಲಾಗಲಿಲ್ಲ',
      'settings_action_failed_message':
          'ಏನೋ ತೊಂದರೆಯಾಯಿತು. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      // Glossary
      'words_learned_title': 'ನಾನು ಕಲಿತ ಪದಗಳು',
      'words_learned_empty':
          'ಓದುವಾಗ ಯಾವುದೇ ಅಡಿಗೆರೆ ಇರುವ ಪದವನ್ನು ಟ್ಯಾಪ್ ಮಾಡಿ ಅದರ ಅರ್ಥ ತಿಳಿಯಿರಿ!',
      'words_learned_count': 'ನೀವು @total ರಲ್ಲಿ @count ಪದಗಳನ್ನು ಕಲಿತಿದ್ದೀರಿ',
      // Narration
      'narration_start': 'ಈ ಪುಟವನ್ನು ಜೋರಾಗಿ ಓದಿ',
      'narration_stop': 'ಓದುವುದನ್ನು ನಿಲ್ಲಿಸಿ',
      'narration_unavailable_title': 'ನಿರೂಪಣೆ ಲಭ್ಯವಿಲ್ಲ',
      'narration_unavailable_message':
          'ನಿಮ್ಮ ಸಾಧನದಲ್ಲಿ ಈ ಭಾಷೆಯ ನಿರೂಪಣೆಯ ಧ್ವನಿ ಲಭ್ಯವಿಲ್ಲ.',
      // Share
      'share_button': 'ನನ್ನ ಫಲಿತಾಂಶ ಹಂಚಿಕೊಳ್ಳಿ',
      'share_card_heading': 'ಕಥೆ ಪೂರ್ಣಗೊಂಡಿದೆ',
      'share_card_message':
          '@name ಅವರು Balnadu ನಲ್ಲಿ @total ರಲ್ಲಿ @score ಅಂಕ ಗಳಿಸಿದ್ದಾರೆ!',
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
      'dash_lock_language_hint': 'ಮಗು ಓದುವ ಭಾಷೆಯನ್ನು ಬದಲಾಯಿಸದಂತೆ ತಡೆಯುತ್ತದೆ.',
      // Family dashboard — per-story breakdown
      'dash_by_story': 'ಕಥೆಯ ಪ್ರಕಾರ',
      'dash_reading_time': 'ಓದುವ ಸಮಯ',
      'dash_status_label': 'ಸ್ಥಿತಿ',
      'dash_status_completed': 'ಪೂರ್ಣಗೊಂಡಿದೆ',
      'dash_status_in_progress': 'ಪ್ರಗತಿಯಲ್ಲಿದೆ',
      'dash_status_not_started': 'ಇನ್ನೂ ಪ್ರಾರಂಭಿಸಿಲ್ಲ',
      'dash_final_quiz_label': 'ಅಂತಿಮ ರಸಪ್ರಶ್ನೆ',
      'dash_final_quiz_not_taken': 'ಇನ್ನೂ ಕೊಟ್ಟಿಲ್ಲ',
      // Family dashboard — weekly activity
      'dash_weekly_activity_title': 'ಈ ವಾರ',
      'dash_weekly_activity_hint': 'ಆ್ಯಪ್ ತೆರೆದ ದಿನಗಳು, ಇತ್ತೀಚಿನದು ಬಲಭಾಗದಲ್ಲಿ.',
      'day_short_1': 'ಸೋಮ',
      'day_short_2': 'ಮಂಗಳ',
      'day_short_3': 'ಬುಧ',
      'day_short_4': 'ಗುರು',
      'day_short_5': 'ಶುಕ್ರ',
      'day_short_6': 'ಶನಿ',
      'day_short_7': 'ಭಾನು',
      // Family dashboard — chapter quiz performance
      // Family dashboard — badges
      'dash_badges_title': 'ಗಳಿಸಿದ ಬ್ಯಾಡ್ಜ್‌ಗಳು',
      'dash_badges_none': 'ಇನ್ನೂ ಯಾವುದೇ ಬ್ಯಾಡ್ಜ್ ಗಳಿಸಿಲ್ಲ.',
      'dash_badge_earned_unknown': 'ಗಳಿಸಲಾಗಿದೆ',
      'dash_badge_earned_on': '@date ರಂದು ಗಳಿಸಲಾಗಿದೆ',
      // Family dashboard — share report
      'dash_share_report_button': 'ಪ್ರಗತಿ ವರದಿ ಹಂಚಿಕೊಳ್ಳಿ',
      'dash_share_report_subject': 'Balnadu ಪ್ರಗತಿ ವರದಿ',
      'dash_share_report_failed_title': 'ವರದಿ ರಚಿಸಲಾಗಲಿಲ್ಲ',
      'dash_share_report_footer': 'Balnadu ನಿಂದ ಹಂಚಿಕೊಳ್ಳಲಾಗಿದೆ',
      'dash_report_for': '@name ಅವರ ಪ್ರಗತಿ ವರದಿ',
      'dash_report_generated_on': '@date ರಂದು ರಚಿಸಲಾಗಿದೆ',
      // Quiz
      'quiz_title': 'ಕಥೆಯ ರಸಪ್ರಶ್ನೆ',
      'quiz_question_label': 'ಪ್ರಶ್ನೆ',
      'quiz_correct': 'ಸರಿ ಉತ್ತರ!',
      'quiz_wrong': 'ಅಯ್ಯೋ, ಸರಿಯಲ್ಲ!',
      'quiz_your_score': 'ನಿಮ್ಮ ಅಂಕ',
      'quiz_great_job': 'ಭೇಷ್, ಪುಟ್ಟ ಸಾಧಕ!',
      'quiz_play_again': 'ಮತ್ತೆ ಆಡಿ',
      'quiz_q1': 'ರಾಜ ಋಷಭದೇವರು ತಮ್ಮ ರಾಜ್ಯವನ್ನು ಏಕೆ ತ್ಯಜಿಸಲು ನಿರ್ಧರಿಸಿದರು?',
      'quiz_q1_a': 'ಅವರು ಯುದ್ಧದಲ್ಲಿ ಸೋತರು',
      'quiz_q1_b':
          'ನೃತ್ಯಗಾರ್ತಿ ಇದ್ದಕ್ಕಿದ್ದಂತೆ ಸಾವನ್ನಪ್ಪಿದ್ದನ್ನು ನೋಡಿ ಬದುಕು ಚಿಕ್ಕದು ಎಂದು ಅರಿತರು',
      'quiz_q1_c': 'ಅವರು ಬಹಳ ವಯಸ್ಸಾಗಿ ದಣಿದಿದ್ದರು',
      'quiz_q1_d': 'ಅವರ ಮಕ್ಕಳು ಹಾಗೆ ಕೇಳಿಕೊಂಡರು',
      'quiz_q2': 'ಭರತನ ಮಾಂತ್ರಿಕ ತಿರುಗುವ ಆಯುಧದ ಹೆಸರೇನು?',
      'quiz_q2_a': 'ರತ್ನ ಚಕ್ರ',
      'quiz_q2_b': 'ಸುದರ್ಶನ',
      'quiz_q2_c': 'ವಜ್ರ',
      'quiz_q2_d': 'ತ್ರಿಶೂಲ',
      'quiz_q3': 'ಬಾಹುಬಲಿಯ ತೊಂಬತ್ತೆಂಟು ಸಹೋದರರು ಏನು ಮಾಡಲು ನಿರ್ಧರಿಸಿದರು?',
      'quiz_q3_a': 'ಅವರು ಒಟ್ಟಾಗಿ ಭರತನೊಂದಿಗೆ ಹೋರಾಡಿದರು',
      'quiz_q3_b': 'ಅವರು ಓಡಿಹೋಗಿ ಅಡಗಿಕೊಂಡರು',
      'quiz_q3_c': 'ಅವರು ತಮ್ಮ ರಾಜ್ಯಗಳನ್ನು ಬಿಟ್ಟು ಮುನಿಗಳಾದರು',
      'quiz_q3_d': 'ಅವರು ಬಾಹುಬಲಿಯ ಸಹಾಯ ಕೇಳಿದರು',
      'quiz_q4': 'ಯುದ್ಧದ ಬದಲು ಸಹೋದರರು ತಮ್ಮ ಜಗಳವನ್ನು ಹೇಗೆ ಬಗೆಹರಿಸಿಕೊಂಡರು?',
      'quiz_q4_a': 'ಆಯುಧವಿಲ್ಲದ ಮೂರು ಶಾಂತಿಯುತ ಸ್ಪರ್ಧೆಗಳಿಂದ',
      'quiz_q4_b': 'ನಾಣ್ಯ ಹಾಕಿ',
      'quiz_q4_c': 'ತಂದೆಯನ್ನು ನಿರ್ಧರಿಸಲು ಕೇಳಿ',
      'quiz_q4_d': 'ಭೂಮಿಯನ್ನು ಮತ್ತೆ ಹಂಚಿ',
      'quiz_q5': 'ಜಲ ಯುದ್ಧದಲ್ಲಿ ಏನಾಯಿತು?',
      'quiz_q5_a': 'ಇಬ್ಬರೂ ಸಹೋದರರು ಕೈಬಿಟ್ಟರು',
      'quiz_q5_b': 'ಭರತ ನೀರಿನಲ್ಲಿ ಕುಸಿದು ಸೋತ',
      'quiz_q5_c': 'ಬಾಹುಬಲಿ ಮೊದಲು ಬಿದ್ದ',
      'quiz_q5_d': 'ಸ್ಪರ್ಧೆ ಸಮಬಲದಲ್ಲಿ ಮುಗಿಯಿತು',
      'quiz_q6': 'ಭರತನನ್ನು ಎತ್ತರಕ್ಕೆ ಎತ್ತಿದಾಗ ಬಾಹುಬಲಿ ಏನು ಮಾಡಿದನು?',
      'quiz_q6_a': 'ಅವನನ್ನು ಕೆಳಗೆ ಎಸೆದನು',
      'quiz_q6_b': 'ತಾನು ಗೆದ್ದೆ ಎಂದು ಕೂಗಿದನು',
      'quiz_q6_c': 'ಅವನನ್ನು ಮೆಲ್ಲನೆ ಸುರಕ್ಷಿತವಾಗಿ ಕೆಳಗಿಳಿಸಿದನು',
      'quiz_q6_d': 'ಅವನನ್ನು ಹೊತ್ತುಕೊಂಡು ಹೋದನು',
      'quiz_q7': 'ಭರತ ಬಾಹುಬಲಿಯ ಮೇಲೆ ರತ್ನ ಚಕ್ರ ಪ್ರಯೋಗಿಸಿದಾಗ ಏನಾಯಿತು?',
      'quiz_q7_a': 'ಅದು ಅವನಿಗೆ ಮೂರು ಸುತ್ತು ಬಂದು ಶಾಂತವಾಗಿ ನಿಂತಿತು',
      'quiz_q7_b': 'ಅದು ಬಾಹುಬಲಿಯನ್ನು ಗಾಯಗೊಳಿಸಿತು',
      'quiz_q7_c': 'ಅದು ಆಕಾಶಕ್ಕೆ ಹಾರಿಹೋಯಿತು',
      'quiz_q7_d': 'ಅದು ತುಂಡುತುಂಡಾಯಿತು',
      'quiz_q8': 'ಬಾಹುಬಲಿಯ ಸಹೋದರಿಯರು "ಆನೆಯಿಂದ ಕೆಳಗಿಳಿ" ಎಂದು ಹೇಳಿದ್ದರ ಅರ್ಥವೇನು?',
      'quiz_q8_a': 'ಅವನು ನಿಜವಾದ ಆನೆಯಿಂದ ಇಳಿಯಬೇಕು',
      'quiz_q8_b': 'ಅವನು ಧ್ಯಾನ ನಿಲ್ಲಿಸಬೇಕು',
      'quiz_q8_c': 'ಅವನು ತನ್ನ ಅಹಂಕಾರವನ್ನು ಬಿಡಬೇಕು',
      'quiz_q8_d': 'ಅವನು ತನ್ನ ರಾಜ್ಯಕ್ಕೆ ಮರಳಬೇಕು',
      'quiz_q9': 'ಗೊಮ್ಮಟೇಶ್ವರ ಮೂರ್ತಿಯನ್ನು ಕೆತ್ತಲು ಎಷ್ಟು ಕಾಲ ಬೇಕಾಯಿತು?',
      'quiz_q9_a': 'ಒಂದು ವರ್ಷ',
      'quiz_q9_b': 'ಐದು ವರ್ಷ',
      'quiz_q9_c': 'ಹನ್ನೆರಡು ವರ್ಷ',
      'quiz_q9_d': 'ಐವತ್ತು ವರ್ಷ',
      'quiz_q10': 'ಕೊನೆಗೂ ಹಾಲು ಮೂರ್ತಿಯ ಮೇಲೆ ಕೆಳಗಿನವರೆಗೂ ಏಕೆ ಹರಿಯಿತು?',
      'quiz_q10_a': 'ಅರ್ಚಕರು ಇನ್ನಷ್ಟು ಹಾಲು ತಂದರು',
      'quiz_q10_b':
          'ವಿನಮ್ರ ಅಜ್ಜಿಯೊಬ್ಬರು ಶುದ್ಧ ಭಕ್ತಿಯಿಂದ ತಮ್ಮ ಪುಟ್ಟ ಗಿಂಡಿಯನ್ನು ಸುರಿದರು',
      'quiz_q10_c': 'ಶಿಲ್ಪಿಗಳು ಒಂದು ತಪ್ಪನ್ನು ಸರಿಪಡಿಸಿದರು',
      'quiz_q10_d': 'ಜೋರಾಗಿ ಮಳೆ ಸುರಿಯಿತು',
      'cq_b5_q1': 'ಬಾಹುಬಲಿ ತನ್ನ ತಂದೆಯ ಆಶ್ರಮಕ್ಕೆ ಏಕೆ ಹೋಗಲಿಲ್ಲ?',
      'cq_b5_q1_a': 'ಮುನಿಗಳಾದ ತಮ್ಮಂದಿರ ಮುಂದೆ ತಲೆಬಾಗಬೇಕಾಗುತ್ತಿತ್ತು',
      'cq_b5_q1_b': 'ಅವನಿಗೆ ದಾರಿ ಸಿಗಲಿಲ್ಲ',
      'cq_b5_q1_c': 'ಆಶ್ರಮ ತುಂಬಾ ದೂರದಲ್ಲಿತ್ತು',
      'cq_b5_q1_d': 'ಅವನು ಅರಮನೆಗೆ ಮರಳಲು ಬಯಸಿದನು',
      'cq_b5_q2': 'ಬಾಹುಬಲಿ ಎಷ್ಟು ಕಾಲ ನಿಂತು ಧ್ಯಾನ ಮಾಡಿದನು?',
      'cq_b5_q2_a': 'ಒಂದು ದಿನ',
      'cq_b5_q2_b': 'ಒಂದು ತಿಂಗಳು',
      'cq_b5_q2_c': 'ಪೂರ್ತಿ ಒಂದು ವರ್ಷ',
      'cq_b5_q2_d': 'ಹನ್ನೆರಡು ವರ್ಷ',
      'cq_s2c1_q1': 'ಚಾವುಂಡರಾಯರ ಕನಸಿನಲ್ಲಿ ಯಾರು ಕಾಣಿಸಿಕೊಂಡರು?',
      'cq_s2c1_q1_a': 'ಒಬ್ಬ ಮುನಿ',
      'cq_s2c1_q1_b': 'ಚಾವುಂಡರಾಯರ ತಂದೆ',
      'cq_s2c1_q1_c': 'ಭರತ',
      'cq_s2c1_q1_d': 'ಜೈನ ದೇವಿ ಪದ್ಮಾವತಿ',
      'cq_s2c1_q2': 'ಚಾವುಂಡರಾಯರ ಬಾಣ ಯಾವ ಬೆಟ್ಟಕ್ಕೆ ಬಡಿಯಿತು?',
      'cq_s2c1_q2_a': 'ಅಯೋಧ್ಯ ಬೆಟ್ಟ',
      'cq_s2c1_q2_b': 'ವಿಂಧ್ಯಗಿರಿ ಬೆಟ್ಟ',
      'cq_s2c1_q2_c': 'ಪೌದನಪುರ ಬೆಟ್ಟ',
      'cq_s2c1_q2_d': 'ಕಾಡಿನ ಬೆಟ್ಟ',
      'cq_s2c2_q2': 'ಆ ಮಹಾ ಸಮಾರಂಭದ ಹೆಸರೇನು?',
      'cq_s2c2_q2_a': 'ಮಹಾಮಸ್ತಕಾಭಿಷೇಕ',
      'cq_s2c2_q2_b': 'ಜಲ ಯುದ್ಧ',
      'cq_s2c2_q2_c': 'ರತ್ನ ಚಕ್ರ',
      'cq_s2c2_q2_d': 'ದೃಷ್ಟಿ ಯುದ್ಧ',
      'cq_s2c2_q3': 'ಒಂದು ಸಣ್ಣ ಪಾತ್ರೆಯಲ್ಲಿ ಹಾಲು ಹಿಡಿದು ಮುಂದೆ ಬಂದವರು ಯಾರು?',
      'cq_s2c2_q3_a': 'ಗುಳ್ಳಕಾಯಜ್ಜಿ',
      'cq_s2c2_q3_b': 'ಬ್ರಾಹ್ಮಿ',
      'cq_s2c2_q3_c': 'ಸುಂದರಿ',
      'cq_s2c2_q3_d': 'ಪದ್ಮಾವತಿ',
      'final_s2_q7': 'ಪೂರ್ಣಗೊಂಡ ಗೊಮ್ಮಟೇಶ್ವರ ಮೂರ್ತಿ ಎಷ್ಟು ಎತ್ತರವಾಗಿತ್ತು?',
      'final_s2_q7_a': 'ಹನ್ನೆರಡು ಅಡಿ',
      'final_s2_q7_b': 'ಮೂವತ್ತು ಅಡಿ',
      'final_s2_q7_c': 'ಐವತ್ತೇಳು ಅಡಿ',
      'final_s2_q7_d': 'ತೊಂಬತ್ತೆಂಟು ಅಡಿ',
      'final_s2_q8': 'ಇಂದಿಗೂ ಈ ಮಹಾ ಸಮಾರಂಭ ಎಷ್ಟು ವರ್ಷಕ್ಕೊಮ್ಮೆ ನಡೆಯುತ್ತದೆ?',
      'final_s2_q8_a': 'ಪ್ರತಿ ವರ್ಷ',
      'final_s2_q8_b': 'ಪ್ರತಿ ಹನ್ನೆರಡು ವರ್ಷಕ್ಕೊಮ್ಮೆ',
      'final_s2_q8_c': 'ಪ್ರತಿ ಐವತ್ತು ವರ್ಷಕ್ಕೊಮ್ಮೆ',
      'final_s2_q8_d': 'ಮತ್ತೆಂದೂ ನಡೆಯುವುದಿಲ್ಲ',
      'final_s2_q9': 'ಚಾವುಂಡರಾಯರಿಗೆ ಮರೆಮಾಚಿದ್ದ ಮೂರ್ತಿ ಎಲ್ಲಿ ಸಿಕ್ಕಿತು?',
      'final_s2_q9_a': 'ಅಯೋಧ್ಯದಲ್ಲಿ',
      'final_s2_q9_b': 'ವಿಂಧ್ಯಗಿರಿ ಬೆಟ್ಟದಲ್ಲಿ',
      'final_s2_q9_c': 'ಪೌದನಪುರದ ಅರಮನೆಯಲ್ಲಿ',
      'final_s2_q9_d': 'ತಾಯಿಯ ಕೋಣೆಯಲ್ಲಿ',
      'final_s2_q10': 'ಶಿಲ್ಪಿಗಳಿಗೆ ಮಾರ್ಗದರ್ಶನ ನೀಡಿದ ಗುರು ಶಿಲ್ಪಿ ಯಾರು?',
      'final_s2_q10_a': 'ಚಾವುಂಡರಾಯ',
      'final_s2_q10_b': 'ಋಷಭದೇವ',
      'final_s2_q10_c': 'ಗುಳ್ಳಕಾಯಜ್ಜಿ',
      'final_s2_q10_d': 'ಅರಿಷ್ಟನೇಮಿ',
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
  late ProfileService _profiles;
  Worker? _profileWorker;
  final Rx<Locale> currentLocale = english.obs;

  Future<LanguageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    _profiles = Get.find<ProfileService>();
    _loadActiveProfile();
    _profileWorker = ever<String>(
      _profiles.activeProfileId,
      (_) => _loadActiveProfile(),
    );
    return this;
  }

  String _key(String key) => _profiles.scopedKey(key);

  void _loadActiveProfile() {
    final storedCode = _prefs.getString(_key(_keyLocaleCode));
    if (storedCode != null) {
      currentLocale.value = supported.firstWhere(
        (l) => l.languageCode == storedCode,
        orElse: () => english,
      );
    } else {
      currentLocale.value = english;
    }
    Get.updateLocale(currentLocale.value);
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
    _prefs.setString(_key(_keyLocaleCode), locale.languageCode);
  }

  @override
  void onClose() {
    _profileWorker?.dispose();
    super.onClose();
  }
}
