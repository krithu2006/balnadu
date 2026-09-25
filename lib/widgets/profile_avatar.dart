import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/avatar_family.dart';
import '../theme/app_theme.dart';

/// Shared artwork, with a separate gallery-photo mode that never evolves.
class ProfileAvatar extends StatelessWidget {
  final String avatarId;
  final String photoPath;
  final double radius;
  final AvatarStage stage;

  const ProfileAvatar({
    super.key,
    required this.avatarId,
    required this.photoPath,
    required this.radius,
    this.stage = AvatarStage.curious,
  });

  @override
  Widget build(BuildContext context) {
    final family = AvatarFamily.fromId(avatarId);
    Widget builtIn() => Padding(
      padding: EdgeInsets.all(radius * .10),
      child: Image.asset(
        AvatarResolver.asset(family, stage),
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.contain,
        cacheWidth: (radius * 2 * MediaQuery.devicePixelRatioOf(context))
            .ceil()
            .clamp(96, 512),
        semanticLabel: '${family.labelKey.tr}, ${stage.labelKey.tr}',
      ),
    );
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.saffron.withValues(alpha: 0.12),
      child: ClipOval(
        child: photoPath.isEmpty
            ? builtIn()
            : Image.file(
                key: ValueKey(photoPath),
                File(photoPath),
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                semanticLabel: 'avatar_custom'.tr,
                errorBuilder: (_, _, _) => builtIn(),
              ),
      ),
    );
  }
}
