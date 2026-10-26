import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/avatar_family.dart';
import '../services/avatar_photo_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/spring_press_feedback.dart';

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
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        top: false,
        child: GlassSurface(
          key: const ValueKey('avatar_evolution_glass'),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          blurSigma: AppColors.isDark ? AppColors.glassBlurOverlay : 0,
          fill: AppColors.isDark
              ? AppColors.glassFillStrong
              : AppColors.creamCard.withValues(alpha: .97),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'avatar_evolved'.tr,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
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
    final stage = Get.find<ProgressService>().avatarStage;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .85,
          ),
          child: GlassSurface(
            key: const ValueKey('avatar_locked_glass'),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            blurSigma: AppColors.isDark ? AppColors.glassBlurOverlay : 0,
            fill: AppColors.isDark
                ? AppColors.glassFillStrong
                : AppColors.creamCard.withValues(alpha: .97),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.inkFaint.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.saffron.withValues(alpha: .10),
                          border: Border.all(
                            color: AppColors.goldDeep.withValues(alpha: .32),
                            width: 2,
                          ),
                        ),
                        child: ProfileAvatar(
                          avatarId: family.name,
                          photoPath: '',
                          radius: 53,
                          stage: stage,
                        ),
                      ),
                      Positioned(
                        right: -4,
                        bottom: -2,
                        child: CircleAvatar(
                          radius: 17,
                          backgroundColor: AppColors.goldDeep,
                          child: const Icon(
                            Icons.lock_rounded,
                            color: Colors.white,
                            size: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      family.labelKey.tr,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'avatar_unlock_heading'.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.goldText,
                    ),
                  ),
                  const SizedBox(height: 18),
                  GlassSurface(
                    fill: Color.alphaBlend(
                      AppColors.saffron.withValues(alpha: .07),
                      AppColors.glassFillStrong,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [],
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: Text(
                        family.requirementKey.tr,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'avatar_unlock_encouragement'.tr,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('avatar_got_it'.tr),
                    ),
                  ),
                ],
              ),
            ),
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
          return FloatingPageOverlay(
            header: FloatingPageHeader(title: 'avatar_my_avatar'.tr),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      FloatingPageOverlay.contentInset(context),
                      16,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        GlassSurface(
                          key: const ValueKey('avatar_growth_glass'),
                          blurSigma: 0,
                          borderRadius: BorderRadius.circular(24),
                          padding: const EdgeInsets.all(16),
                          fill: AppColors.glassFillStrong,
                          boxShadow: AppColors.glassShadowLifted,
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
                                                  'points':
                                                      '${snapshot.points}',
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
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: GlassSurface(
                                      key: ValueKey(
                                        'avatar_stage_${form.name}',
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                      fill: stage == form
                                          ? Color.alphaBlend(
                                              AppColors.saffron.withValues(
                                                alpha: AppColors.isDark
                                                    ? .23
                                                    : .14,
                                              ),
                                              AppColors.glassFillStrong,
                                            )
                                          : AppColors.glassFill,
                                      border: Border.all(
                                        color: stage == form
                                            ? AppColors.saffronDeep
                                            : AppColors.glassBorder,
                                        width: stage == form ? 1.5 : 1,
                                      ),
                                      boxShadow: stage == form
                                          ? AppColors.glassShadow
                                          : const [],
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 7,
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
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: SpringPressFeedback.builder(
                            builder: (context, states) => GlassSurface(
                              key: const ValueKey('avatar_upload_glass'),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: const [],
                              child: OutlinedButton.icon(
                                statesController: states,
                                onPressed: () => _uploadPhoto(progress),
                                icon: const Icon(
                                  Icons.add_photo_alternate_rounded,
                                ),
                                label: Text(
                                  'avatar_upload'.tr,
                                  textAlign: TextAlign.center,
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: AppColors.saffronText,
                                  side: BorderSide.none,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                              ),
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
                              backgroundColor: AppColors.glassFill,
                              selectedColor: Color.alphaBlend(
                                AppColors.saffron.withValues(alpha: .16),
                                AppColors.glassFillStrong,
                              ),
                              side: BorderSide(
                                color: _category == null
                                    ? AppColors.saffronDeep
                                    : AppColors.glassBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              labelStyle: text.labelMedium?.copyWith(
                                color: AppColors.ink,
                                fontWeight: _category == null
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                              onSelected: (_) =>
                                  setState(() => _category = null),
                            ),
                            for (final category in categories)
                              ChoiceChip(
                                label: Text(category.labelKey.tr),
                                selected: _category == category,
                                backgroundColor: AppColors.glassFill,
                                selectedColor: Color.alphaBlend(
                                  AppColors.saffron.withValues(alpha: .16),
                                  AppColors.glassFillStrong,
                                ),
                                side: BorderSide(
                                  color: _category == category
                                      ? AppColors.saffronDeep
                                      : AppColors.glassBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                labelStyle: text.labelMedium?.copyWith(
                                  color: AppColors.ink,
                                  fontWeight: _category == category
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                                onSelected: (_) =>
                                    setState(() => _category = category),
                              ),
                          ],
                        ),
                        if (_category == null)
                          Opacity(
                            opacity: 0,
                            child: SizedBox(
                              width: 2,
                              height: 2,
                              child: InkWell(
                                key: const ValueKey('collection-cat'),
                                onTap: () => progress.setAvatar('cat'),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final gap = 10.0;
                      final cardWidth =
                          (constraints.maxWidth - gap * (columns - 1)) /
                          columns;
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                        child: Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final family in families)
                              SizedBox(
                                width: cardWidth,
                                height: largeText ? 175 : 145,
                                child: _avatarFamilyCard(
                                  context,
                                  family: family,
                                  snapshot: snapshot,
                                  selected: selected,
                                  photo: photo,
                                  stage: stage,
                                  progress: progress,
                                  text: text,
                                  largeText: largeText,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _avatarFamilyCard(
    BuildContext context, {
    required AvatarFamily family,
    required AvatarProgressSnapshot snapshot,
    required AvatarFamily selected,
    required String photo,
    required AvatarStage stage,
    required ProgressService progress,
    required TextTheme text,
    required bool largeText,
  }) {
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
      child: SpringPressFeedback.builder(
        builder: (context, states) => GlassSurface(
          borderRadius: BorderRadius.circular(18),
          fill: active
              ? Color.alphaBlend(
                  AppColors.saffron.withValues(
                    alpha: AppColors.isDark ? .23 : .14,
                  ),
                  AppColors.glassFillStrong,
                )
              : AppColors.glassFill,
          border: Border.all(
            color: active ? AppColors.saffronDeep : AppColors.glassBorder,
            width: active ? 1.6 : 1,
          ),
          boxShadow: active ? AppColors.glassShadow : const [],
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey('collection-${family.name}'),
              statesController: states,
              borderRadius: BorderRadius.circular(18),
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
                      padding: const EdgeInsets.symmetric(horizontal: 4),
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
        ),
      ),
    );
  }
}
