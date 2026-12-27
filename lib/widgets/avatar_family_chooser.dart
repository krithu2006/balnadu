import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/avatar_family.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'profile_avatar.dart';
import 'spring_press_feedback.dart';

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
                child: SpringPressFeedback.builder(
                  builder: (context, states) => GlassSurface(
                    lens: Lens.button,
                    borderRadius: BorderRadius.circular(18),
                    fill: selected == family
                        ? Color.alphaBlend(
                            AppColors.saffron.withValues(
                              alpha: AppColors.isDark ? .22 : .14,
                            ),
                            AppColors.creamCard.withValues(
                              alpha: AppColors.isDark ? .42 : .28,
                            ),
                          )
                        : AppColors.creamCard.withValues(
                            alpha: AppColors.isDark ? .36 : .22,
                          ),
                    border: Border.all(
                      color: selected == family
                          ? AppColors.saffronDeep
                          : AppColors.glassBorder,
                      width: selected == family ? 1.6 : 1,
                    ),
                    boxShadow: selected == family
                        ? AppColors.glassShadow
                        : const [],
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: ValueKey('avatar-family-${family.name}'),
                        statesController: states,
                        borderRadius: BorderRadius.circular(18),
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
              ),
            ),
        ],
      );
    },
  );
}
