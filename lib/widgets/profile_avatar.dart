import 'dart:io';

import 'package:flutter/material.dart';

import '../data/avatars.dart';
import '../models/avatar_option.dart';
import '../theme/app_theme.dart';

/// Shared rendering for the avatar shown in the profile header and switcher.
class ProfileAvatar extends StatelessWidget {
  final String avatarId;
  final String photoPath;
  final double radius;

  const ProfileAvatar({
    super.key,
    required this.avatarId,
    required this.photoPath,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    if (photoPath.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.saffron.withValues(alpha: 0.18),
        child: ClipOval(
          child: Image.file(
            // The path is the cache key. Giving the image an explicit key
            // guarantees a fresh ImageStream when a new gallery photo is
            // selected while this widget remains mounted.
            key: ValueKey(photoPath),
            File(photoPath),
            width: radius * 2,
            height: radius * 2,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                _PresetAvatar(option: avatarById(avatarId), radius: radius),
          ),
        ),
      );
    }
    return _PresetAvatar(option: avatarById(avatarId), radius: radius);
  }
}

class _PresetAvatar extends StatelessWidget {
  final AvatarOption option;
  final double radius;

  const _PresetAvatar({required this.option, required this.radius});

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: option.color.withValues(alpha: 0.18),
    child: Icon(option.icon, size: radius, color: option.color),
  );
}
