import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/avatar_family.dart';
import '../services/avatar_photo_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/profile_avatar.dart';

/// The child's collection. Only previews visible in the grid are built;
/// each image is decoded near its display size by ProfileAvatar.
class MyAvatarScreen extends StatefulWidget {
  const MyAvatarScreen({super.key});

  @override
  State<MyAvatarScreen> createState() => _MyAvatarScreenState();
}

class _MyAvatarScreenState extends State<MyAvatarScreen> {
  AvatarCategory? _category;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _showPendingEvolution(),
    );
  }

  Future<void> _showPendingEvolution() async {
    final progress = Get.find<ProgressService>();
    final previous = await progress.consumeAvatarEvolution();
    if (!mounted ||
        previous == null ||
        progress.avatarMode == AvatarMode.custom) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'avatar_evolved'.tr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ProfileAvatar(
                    avatarId: progress.avatarId.value,
                    photoPath: '',
                    radius: 42,
                    stage: previous,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.saffronDeep,
                    ),
                  ),
                  ProfileAvatar(
                    avatarId: progress.avatarId.value,
                    photoPath: '',
                    radius: 42,
                    stage: progress.avatarStage,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                progress.avatarStage.labelKey.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text('avatar_evolved_body'.tr, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadPhoto(ProgressService progress) async {
    final result = await AvatarPhotoService().pickFromGallery();
    if (result.path == null) {
      if (result.failure != null) {
        Get.snackbar(
          'avatar_upload_failed_title'.tr,
          result.failure == AvatarPickFailure.permissionDenied
              ? 'avatar_permission_message'.tr
              : 'avatar_upload_failed_message'.tr,
        );
      }
      return;
    }
    try {
      await progress.setAvatarPhoto(result.path!);
    } catch (_) {
      Get.snackbar(
        'avatar_upload_failed_title'.tr,
        'avatar_upload_failed_message'.tr,
      );
    }
  }

  void _showLocked(AvatarFamily family) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.creamCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                family.labelKey.tr,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(family.requirementKey.tr, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = Get.find<ProgressService>();
    final text = Theme.of(context).textTheme;
    final categories = AvatarCategory.values.where(
      (category) =>
          AvatarFamily.values.any((family) => family.category == category),
    );
    final families = AvatarFamily.values
        .where((family) => _category == null || family.category == _category)
        .toList();
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 22;
    final width = MediaQuery.sizeOf(context).width;
    final columns = largeText || width < 360
        ? 2
        : width >= 700
        ? 4
        : 3;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Obx(() {
          // Read every progress signal used in cards inside this reactive scope.
          final stage = progress.avatarStage;
          final selected = progress.avatarFamily;
          final photo = progress.avatarPhotoPath.value;
          final snapshot = progress.avatarProgress;
          final next = AvatarResolver.nextThreshold(snapshot.points);
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GlassSurface(
                            blurSigma: 14,
                            borderRadius: BorderRadius.circular(50),
                            padding: EdgeInsets.zero,
                            child: IconButton(
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).backButtonTooltip,
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'avatar_my_avatar'.tr,
                              style: text.titleLarge,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      GlassSurface(
                        blurSigma: 14,
                        borderRadius: BorderRadius.circular(24),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                ProfileAvatar(
                                  avatarId: selected.name,
                                  photoPath: photo,
                                  radius: 47,
                                  stage: stage,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stage.labelKey.tr,
                                        style: text.titleMedium,
                                        softWrap: true,
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        photo.isEmpty
                                            ? selected.labelKey.tr
                                            : 'avatar_custom'.tr,
                                        style: text.bodyMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        next == null
                                            ? 'avatar_wise_complete'.tr
                                            : 'avatar_points_next'.trParams({
                                                'points': '${snapshot.points}',
                                                'target': '$next',
                                              }),
                                        style: text.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            LinearProgressIndicator(
                              value: next == null
                                  ? 1
                                  : (snapshot.points -
                                            (stage == AvatarStage.curious
                                                ? 0
                                                : AvatarResolver
                                                      .growingPoints)) /
                                        (next -
                                            (stage == AvatarStage.curious
                                                ? 0
                                                : AvatarResolver
                                                      .growingPoints)),
                              minHeight: 5,
                              borderRadius: BorderRadius.circular(6),
                              color: AppColors.saffronDeep,
                              backgroundColor: AppColors.saffron.withValues(
                                alpha: .14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'avatar_evolution_preview'.tr,
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final form in AvatarStage.values)
                            Expanded(
                              child: Semantics(
                                label:
                                    '${selected.labelKey.tr}, ${form.labelKey.tr}',
                                selected: stage == form,
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: stage == form
                                        ? AppColors.saffron.withValues(
                                            alpha: .14,
                                          )
                                        : AppColors.creamCard,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: stage == form
                                          ? AppColors.saffronDeep
                                          : AppColors.goldDeep.withValues(
                                              alpha: .18,
                                            ),
                                    ),
                                  ),
                                  child: ExcludeSemantics(
                                    child: Column(
                                      children: [
                                        ProfileAvatar(
                                          avatarId: selected.name,
                                          photoPath: '',
                                          radius: 30,
                                          stage: form,
                                        ),
                                        const SizedBox(height: 4),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            form.formLabelKey.tr,
                                            maxLines: 1,
                                            style: text.labelSmall,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _uploadPhoto(progress),
                          icon: const Icon(Icons.add_photo_alternate_rounded),
                          label: Text(
                            'avatar_upload'.tr,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text('avatar_collection'.tr, style: text.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          ChoiceChip(
                            label: Text('avatar_category_all'.tr),
                            selected: _category == null,
                            onSelected: (_) => setState(() => _category = null),
                          ),
                          for (final category in categories)
                            ChoiceChip(
                              label: Text(category.labelKey.tr),
                              selected: _category == category,
                              onSelected: (_) =>
                                  setState(() => _category = category),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverGrid.builder(
                  itemCount: families.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: largeText ? 175 : 145,
                  ),
                  itemBuilder: (context, index) {
                    final family = families[index];
                    final unlocked = snapshot.unlocks(family);
                    final active = selected == family && photo.isEmpty;
                    return Semantics(
                      button: true,
                      selected: active,
                      label:
                          '${family.labelKey.tr}, ${active
                              ? 'avatar_selected'.tr
                              : unlocked
                              ? 'avatar_unlocked'.tr
                              : 'avatar_locked'.tr}${unlocked ? '' : '. ${family.requirementKey.tr}'}',
                      child: Material(
                        color: active
                            ? AppColors.saffron.withValues(alpha: .14)
                            : AppColors.creamCard,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                            color: active
                                ? AppColors.saffronDeep
                                : AppColors.goldDeep.withValues(alpha: .2),
                            width: active ? 2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: ValueKey('collection-${family.name}'),
                          onTap: () {
                            if (!unlocked) return _showLocked(family);
                            progress.setAvatar(family.name);
                          },
                          child: ExcludeSemantics(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Opacity(
                                  opacity: unlocked ? 1 : .47,
                                  child: ProfileAvatar(
                                    avatarId: family.name,
                                    photoPath: '',
                                    radius: 33,
                                    stage: stage,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Text(
                                    family.labelKey.tr,
                                    maxLines: largeText ? 2 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: text.labelMedium,
                                  ),
                                ),
                                if (!unlocked)
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 15,
                                    color: AppColors.inkSoft,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
