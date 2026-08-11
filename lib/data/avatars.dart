import 'package:flutter/material.dart';

import '../models/avatar_option.dart';
import '../theme/app_theme.dart';

/// The preset avatars a child can pick for their profile.
///
/// Icon-based rather than illustrated art, and deliberately drawn from the
/// app's own palette so the picker reads as one set rather than a grab bag.
/// Roughly grouped: animals and nature first, then sky and light, then a few
/// storybook objects — variety a six-year-old can tell apart at a glance.
const List<AvatarOption> avatarOptions = [
  // Animals & nature
  AvatarOption(
    id: 'lion',
    icon: Icons.pets_rounded,
    color: AppColors.saffronDeep,
  ),
  AvatarOption(
    id: 'lotus',
    icon: Icons.local_florist_rounded,
    color: AppColors.softGreenDeep,
  ),
  AvatarOption(
    id: 'butterfly',
    icon: Icons.emoji_nature_rounded,
    color: AppColors.softGreen,
  ),
  AvatarOption(
    id: 'peacock',
    icon: Icons.flutter_dash_rounded,
    color: AppColors.softGreenDeep,
  ),
  AvatarOption(
    id: 'elephant',
    icon: Icons.cruelty_free_rounded,
    color: AppColors.clay,
  ),
  AvatarOption(
    id: 'tree',
    icon: Icons.park_rounded,
    color: AppColors.softGreenDeep,
  ),
  // Sky & light
  AvatarOption(id: 'sun', icon: Icons.wb_sunny_rounded, color: AppColors.gold),
  AvatarOption(
    id: 'moon',
    icon: Icons.nightlight_round,
    color: AppColors.maroon,
  ),
  AvatarOption(
    id: 'star',
    icon: Icons.auto_awesome_rounded,
    color: AppColors.brightOrange,
  ),
  AvatarOption(
    id: 'lamp',
    icon: Icons.light_mode_rounded,
    color: AppColors.goldDeep,
  ),
  // Storybook objects
  AvatarOption(
    id: 'book',
    icon: Icons.menu_book_rounded,
    color: AppColors.maroonDeep,
  ),
  AvatarOption(
    id: 'crown',
    icon: Icons.workspace_premium_rounded,
    color: AppColors.goldDeep,
  ),
  AvatarOption(
    id: 'bell',
    icon: Icons.notifications_active_rounded,
    color: AppColors.saffronDeep,
  ),
  AvatarOption(
    id: 'heart',
    icon: Icons.favorite_rounded,
    color: AppColors.clay,
  ),
];

AvatarOption avatarById(String id) => avatarOptions.firstWhere(
  (a) => a.id == id,
  orElse: () => avatarOptions.first,
);
