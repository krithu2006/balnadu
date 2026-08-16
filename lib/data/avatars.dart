import 'package:flutter/material.dart';

import '../models/avatar_option.dart';
import '../theme/app_theme.dart';

/// The 14 preset avatars a child can pick for their profile.
///
/// A getter rather than a `const` list because the tints come from
/// [AppColors], which resolves per theme — a preset that reads well on cream
/// needs a lighter tone on charcoal.
List<AvatarOption> get avatarOptions => [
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
    id: 'butterfly',
    icon: Icons.emoji_nature_rounded,
    color: AppColors.softGreen,
  ),
  AvatarOption(
    id: 'bird',
    icon: Icons.flutter_dash_rounded,
    color: AppColors.saffron,
  ),
  AvatarOption(
    id: 'rabbit',
    icon: Icons.cruelty_free_rounded,
    color: AppColors.clay,
  ),
  AvatarOption(
    id: 'tree',
    icon: Icons.park_rounded,
    color: AppColors.softGreenDeep,
  ),
  AvatarOption(
    id: 'mountain',
    icon: Icons.landscape_rounded,
    color: AppColors.maroonDeep,
  ),
  AvatarOption(
    id: 'lamp',
    icon: Icons.emoji_objects_rounded,
    color: AppColors.goldDeep,
  ),
  AvatarOption(
    id: 'book',
    icon: Icons.auto_stories_rounded,
    color: AppColors.saffronDeep,
  ),
  AvatarOption(
    id: 'droplet',
    icon: Icons.water_drop_rounded,
    color: AppColors.softGreen,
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
