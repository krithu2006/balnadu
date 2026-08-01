import 'package:flutter/material.dart';

import '../models/avatar_option.dart';
import '../theme/app_theme.dart';

/// The 6 preset avatars a child can pick for their profile.
const List<AvatarOption> avatarOptions = [
  AvatarOption(id: 'lion', icon: Icons.pets_rounded, color: AppColors.saffronDeep),
  AvatarOption(id: 'lotus', icon: Icons.local_florist_rounded, color: AppColors.softGreenDeep),
  AvatarOption(id: 'sun', icon: Icons.wb_sunny_rounded, color: AppColors.gold),
  AvatarOption(id: 'moon', icon: Icons.nightlight_round, color: AppColors.maroon),
  AvatarOption(id: 'star', icon: Icons.auto_awesome_rounded, color: AppColors.brightOrange),
  AvatarOption(id: 'butterfly', icon: Icons.emoji_nature_rounded, color: AppColors.softGreen),
];

AvatarOption avatarById(String id) =>
    avatarOptions.firstWhere((a) => a.id == id, orElse: () => avatarOptions.first);
