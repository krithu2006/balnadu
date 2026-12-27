import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/avatar_family.dart';
import '../services/avatar_photo_service.dart';
import '../services/profile_service.dart';
import '../services/progress_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import '../widgets/achievement_reveal.dart';
import '../widgets/glass.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_glass_dialog.dart';
import '../widgets/spring_press_feedback.dart';
import '../widgets/heritage_surface.dart';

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
    if (!mounted) return;
    final progress = Get.find<ProgressService>();
    final profiles = Get.find<ProfileService>();
    final owner = profiles.activeProfileId.value;
    final previous = await progress.consumeAvatarEvolution();
    if (!mounted ||
        profiles.activeProfileId.value != owner ||
        previous == null ||
        progress.avatarMode == AvatarMode.custom) {
      return;
    }
    final avatar = progress.avatarId.value;
    final stage = progress.avatarStage;
    ModalRoute<void>? route;
    final worker = ever(profiles.activeProfileId, (_) {
      final dialog = route;
      if (dialog != null && dialog.isActive) {
        dialog.navigator?.removeRoute(dialog);
      }
    });
    try {
      await showProfileGlassDialog<void>(
        context: context,
        maxWidth: 430,
        builder: (context) {
          route = ModalRoute.of<void>(context);
          if (profiles.activeProfileId.value != owner) {
            return const SizedBox.shrink();
          }
          return Padding(
            key: const ValueKey('avatar_evolution_glass'),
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
                      avatarId: avatar,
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
                    AchievementReveal(
                      duration: const Duration(milliseconds: 760),
                      child: ProfileAvatar(
                        avatarId: avatar,
                        photoPath: '',
                        radius: 42,
                        stage: stage,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  stage.labelKey.tr,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text('avatar_evolved_body'.tr, textAlign: TextAlign.center),
              ],
            ),
          );
        },
      );
    } finally {
      worker.dispose();
    }
  }

  Future<void> _uploadPhoto(ProgressService progress) async {
    final profiles = Get.find<ProfileService>();
    final owner = profiles.activeProfileId.value;
    final result = await AvatarPhotoService().pickFromGallery();
    if (!mounted || profiles.activeProfileId.value != owner) return;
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
    showProfileGlassDialog<void>(
      context: context,
      maxWidth: 440,
      builder: (context) => Padding(
        key: const ValueKey('avatar_locked_glass'),
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: AppColors.goldText),
            ),
            const SizedBox(height: 18),
            GlassSurface(
              lens: Lens.card,
              fill: Color.alphaBlend(
                AppColors.saffron.withValues(alpha: .07),
                ProfileGlassTones.cardFill(context, prominent: true),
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
    final scaledLabel = MediaQuery.textScalerOf(context).scale(14);
    final cardHeight = (154 + (scaledLabel - 14).clamp(0, 26) * 2.5).clamp(
      154.0,
      219.0,
    );

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: GlassPageAtmosphere(
          ornament: const HeritageSurface(strength: .74),
          child: Obx(() {
            final profileId = Get.find<ProfileService>().activeProfileId.value;
            // Read every progress signal used in cards inside this reactive scope.
            final stage = progress.avatarStage;
            final selected = progress.avatarFamily;
            final photo = progress.avatarPhotoPath.value;
            final snapshot = progress.avatarProgress;
            final next = AvatarResolver.nextThreshold(snapshot.points);
            final floor = stage == AvatarStage.curious
                ? 0
                : AvatarResolver.growingPoints;
            final fill = next == null
                ? 1.0
                : ((snapshot.points - floor) / (next - floor)).clamp(0.0, 1.0);
            final reduced =
                MediaQuery.disableAnimationsOf(context) ||
                MediaQuery.accessibleNavigationOf(context);
            return FloatingPageOverlay(
              header: FloatingPageHeader(title: 'avatar_my_avatar'.tr),
              protectScrollUnder: false,
              // The scroll viewport begins below the fixed title and back
              // control. Its own clip prevents cards from painting through the
              // header at any offset, including during a fast fling.
              child: Padding(
                padding: EdgeInsets.only(
                  top: FloatingPageOverlay.contentInset(context) - 16,
                ),
                child: ClipRect(
                  key: const ValueKey('avatar_collection_viewport'),
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(16, 16, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 16),
                                  GlassSurface(
                                    lens: Lens.card,
                                    key: const ValueKey('avatar_growth_glass'),
                                    blurSigma: 0,
                                    borderRadius: BorderRadius.circular(24),
                                    padding: const EdgeInsets.all(16),
                                    fill: ProfileGlassTones.cardFill(
                                      context,
                                      prominent: true,
                                    ),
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
                                                        ? 'avatar_wise_complete'
                                                              .tr
                                                        : 'avatar_points_next'
                                                              .trParams({
                                                                'points':
                                                                    '${snapshot.points}',
                                                                'target':
                                                                    '$next',
                                                              }),
                                                    style: text.bodySmall,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        TweenAnimationBuilder<double>(
                                          key: ValueKey((profileId, stage)),
                                          tween: Tween(end: fill),
                                          duration: reduced
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 420,
                                                ),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, value, _) =>
                                              LinearProgressIndicator(
                                                value: value,
                                                semanticsValue:
                                                    '${(fill * 100).round()}%',
                                                minHeight: 5,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                color: AppColors.saffronDeep,
                                                backgroundColor: AppColors
                                                    .saffron
                                                    .withValues(alpha: .14),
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
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 3,
                                                  ),
                                              child: GlassSurface(
                                                lens: Lens.card,
                                                key: ValueKey(
                                                  'avatar_stage_${form.name}',
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                fill: stage == form
                                                    ? Color.alphaBlend(
                                                        AppColors.saffron
                                                            .withValues(
                                                              alpha:
                                                                  AppColors
                                                                      .isDark
                                                                  ? .23
                                                                  : .14,
                                                            ),
                                                        AppColors
                                                            .glassFillStrong,
                                                      )
                                                    : AppColors.glassFill,
                                                border: Border.all(
                                                  color: stage == form
                                                      ? AppColors.saffronDeep
                                                      : AppColors.glassBorder,
                                                  width: stage == form
                                                      ? 1.5
                                                      : 1,
                                                ),
                                                boxShadow: stage == form
                                                    ? AppColors.glassShadow
                                                    : const [],
                                                padding:
                                                    const EdgeInsets.symmetric(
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
                                                          style:
                                                              text.labelSmall,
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
                                        lens: Lens.button,
                                        key: const ValueKey(
                                          'avatar_upload_glass',
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        boxShadow: const [],
                                        child: OutlinedButton.icon(
                                          statesController: states,
                                          onPressed: () =>
                                              _uploadPhoto(progress),
                                          icon: const Icon(
                                            Icons.add_photo_alternate_rounded,
                                          ),
                                          label: Text(
                                            'avatar_upload'.tr,
                                            textAlign: TextAlign.center,
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            foregroundColor:
                                                AppColors.saffronText,
                                            side: BorderSide.none,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 15,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  Text(
                                    'avatar_collection'.tr,
                                    style: text.titleMedium,
                                  ),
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
                                          AppColors.saffron.withValues(
                                            alpha: .16,
                                          ),
                                          AppColors.glassFillStrong,
                                        ),
                                        side: BorderSide(
                                          color: _category == null
                                              ? AppColors.saffronDeep
                                              : AppColors.glassBorder,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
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
                                            AppColors.saffron.withValues(
                                              alpha: .16,
                                            ),
                                            AppColors.glassFillStrong,
                                          ),
                                          side: BorderSide(
                                            color: _category == category
                                                ? AppColors.saffronDeep
                                                : AppColors.glassBorder,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                          ),
                                          labelStyle: text.labelMedium
                                              ?.copyWith(
                                                color: AppColors.ink,
                                                fontWeight:
                                                    _category == category
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                              ),
                                          onSelected: (_) => setState(
                                            () => _category = category,
                                          ),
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
                                          onTap: () =>
                                              progress.setAvatar('cat'),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final available = constraints.maxWidth;
                                  final columns = available >= 720
                                      ? 4
                                      : available >= 520
                                      ? 3
                                      : 2;
                                  const gap = 12.0;
                                  final cardWidth =
                                      (available - gap * (columns - 1)) /
                                      columns;
                                  return Wrap(
                                    key: const ValueKey(
                                      'avatar_collection_grid',
                                    ),
                                    spacing: gap,
                                    runSpacing: gap,
                                    children: [
                                      for (final family in families)
                                        SizedBox(
                                          width: cardWidth,
                                          height: cardHeight,
                                          child: _avatarFamilyCard(
                                            context,
                                            family: family,
                                            profileId: profileId,
                                            snapshot: snapshot,
                                            selected: selected,
                                            photo: photo,
                                            stage: stage,
                                            progress: progress,
                                            text: text,
                                          ),
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _avatarFamilyCard(
    BuildContext context, {
    required AvatarFamily family,
    required String profileId,
    required AvatarProgressSnapshot snapshot,
    required AvatarFamily selected,
    required String photo,
    required AvatarStage stage,
    required ProgressService progress,
    required TextTheme text,
  }) {
    final unlocked = snapshot.unlocks(family);
    final active = selected == family && photo.isEmpty;
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final restingFill = ProfileGlassTones.cardFill(context);
    final selectedFill = Color.alphaBlend(
      AppColors.saffron.withValues(alpha: AppColors.isDark ? .19 : .12),
      ProfileGlassTones.cardFill(context, prominent: true),
    );
    final restingRim = AppColors.isDark
        ? AppColors.glassSpecular.withValues(alpha: .22)
        : AppColors.glassFloatingRim.withValues(alpha: .72);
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
        builder: (context, states) => TweenAnimationBuilder<double>(
          key: ValueKey(profileId),
          tween: Tween(end: active ? 1 : 0),
          duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (context, selection, child) => GlassSurface(
            lens: Lens.button,
            borderRadius: BorderRadius.circular(18),
            fill: Color.lerp(restingFill, selectedFill, selection),
            border: Border.all(
              color: Color.lerp(
                restingRim,
                AppColors.saffronDeep.withValues(alpha: .86),
                selection,
              )!,
              width: 1 + .5 * selection,
            ),
            // Paint-only depth avoids a backdrop filter on every scrolling
            // tile; only the old and new selection repaint during a change.
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: AppColors.isDark
                      ? .13 + .08 * selection
                      : .08 + .055 * selection,
                ),
                blurRadius: 16 + 8 * selection,
                offset: Offset(0, 4 + 3 * selection),
              ),
            ],
            child: child!,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: ValueKey('collection-${family.name}'),
              statesController: states,
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                if (Get.find<ProfileService>().activeProfileId.value !=
                    profileId) {
                  return;
                }
                if (!unlocked) return _showLocked(family);
                if (progress.avatarFamily == family &&
                    progress.avatarPhotoPath.value.isEmpty) {
                  return;
                }
                if (progress.setAvatar(family.name)) {
                  requestAcceptedSelectionHaptic();
                }
              },
              child: ExcludeSemantics(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (active)
                      PositionedDirectional(
                        end: 8,
                        top: 8,
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: AppColors.saffronText,
                        ),
                      ),
                    Column(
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
                            maxLines: 2,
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
