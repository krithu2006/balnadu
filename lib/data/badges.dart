import 'package:flutter/material.dart';

import '../models/badge_def.dart';

/// Every badge in the game, in display order. [ProgressService] decides
/// which ids are earned; this list is just the catalog.
const List<BadgeDef> allBadges = [
  BadgeDef(
    id: 'first_story',
    icon: Icons.auto_stories_rounded,
    titleKey: 'badge_first_story_title',
    descriptionKey: 'badge_first_story_desc',
  ),
  BadgeDef(
    id: 'perfect_score',
    icon: Icons.emoji_events_rounded,
    titleKey: 'badge_perfect_score_title',
    descriptionKey: 'badge_perfect_score_desc',
  ),
  BadgeDef(
    id: 'streak_3',
    icon: Icons.local_fire_department_rounded,
    titleKey: 'badge_streak_3_title',
    descriptionKey: 'badge_streak_3_desc',
  ),
  BadgeDef(
    id: 'streak_7',
    icon: Icons.whatshot_rounded,
    titleKey: 'badge_streak_7_title',
    descriptionKey: 'badge_streak_7_desc',
  ),
  BadgeDef(
    id: 'quiz_master',
    icon: Icons.military_tech_rounded,
    titleKey: 'badge_quiz_master_title',
    descriptionKey: 'badge_quiz_master_desc',
  ),
  BadgeDef(
    id: 'chapter_champion',
    icon: Icons.grade_rounded,
    titleKey: 'badge_chapter_champion_title',
    descriptionKey: 'badge_chapter_champion_desc',
  ),
  BadgeDef(
    id: 'polyglot',
    icon: Icons.translate_rounded,
    titleKey: 'badge_polyglot_title',
    descriptionKey: 'badge_polyglot_desc',
  ),
  BadgeDef(
    id: 'first_comic',
    icon: Icons.photo_album_rounded,
    titleKey: 'badge_first_comic_title',
    descriptionKey: 'badge_first_comic_desc',
  ),
  BadgeDef(
    id: 'page_turner',
    icon: Icons.swipe_rounded,
    titleKey: 'badge_page_turner_title',
    descriptionKey: 'badge_page_turner_desc',
  ),
  BadgeDef(
    id: 'comic_fan',
    icon: Icons.favorite_rounded,
    titleKey: 'badge_comic_fan_title',
    descriptionKey: 'badge_comic_fan_desc',
  ),
  BadgeDef(
    id: 'comic_explorer',
    icon: Icons.menu_book_rounded,
    titleKey: 'badge_comic_explorer_title',
    descriptionKey: 'badge_comic_explorer_desc',
  ),
  BadgeDef(
    id: 'early_bird',
    icon: Icons.wb_twilight_rounded,
    titleKey: 'badge_early_bird_title',
    descriptionKey: 'badge_early_bird_desc',
  ),
  BadgeDef(
    id: 'night_owl',
    icon: Icons.nightlight_round,
    titleKey: 'badge_night_owl_title',
    descriptionKey: 'badge_night_owl_desc',
  ),
];
