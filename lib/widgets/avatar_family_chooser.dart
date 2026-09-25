import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/avatar_family.dart';
import '../theme/app_theme.dart';
import 'profile_avatar.dart';

/// Intrinsic-height cards allow translated labels and large text to wrap.
class AvatarFamilyChooser extends StatelessWidget {
  final AvatarFamily? selected;
  final List<AvatarFamily> families;
  final AvatarStage stage;
  final ValueChanged<AvatarFamily> onSelected;

  const AvatarFamilyChooser({
    super.key,
    required this.selected,
    this.families = AvatarFamily.values,
    required this.stage,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 22;
      final columns = largeText || constraints.maxWidth < 260 ? 1 : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final family in families)
            SizedBox(
              width: width,
              child: Semantics(
                button: true,
                selected: selected == family,
                label: '${family.labelKey.tr}, ${family.personalityKey.tr}',
                child: Material(
                  color: selected == family
                      ? AppColors.saffron.withValues(alpha: .14)
                      : AppColors.cream,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: selected == family
                          ? AppColors.saffronDeep
                          : AppColors.goldDeep.withValues(alpha: .20),
                      width: selected == family ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('avatar-family-${family.name}'),
                    onTap: () => onSelected(family),
                    child: ExcludeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ProfileAvatar(
                              avatarId: family.name,
                              photoPath: '',
                              radius: 32,
                              stage: stage,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              family.labelKey.tr,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              family.personalityKey.tr,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
