import '../widgets/heritage_surface.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/avatar_family.dart';
import 'avatar_family_chooser.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'profile_avatar.dart';
import '../utils/request_accepted_haptic.dart';
import 'profile_glass_dialog.dart';
import 'home_utility_menu_route.dart';
import 'spring_press_feedback.dart';

NavigatorState? _profileSwitcherNavigator;

Future<void> showProfileSwitcherSheet(
  BuildContext context, {
  bool anchored = false,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  if (identical(_profileSwitcherNavigator, navigator)) return;
  _profileSwitcherNavigator = navigator;
  try {
    if (anchored) {
      await showAnchoredPanel<void>(
        origin: context,
        placement: PanelPlacement.profile,
        barrierColor: ProfileGlassTones.barrier(context),
        builder: (context) => AnchoredPanel(
          surface: (radius) => GlassSurface(
            lens: Lens.menu,
            key: const ValueKey('profile-glass-dialog'),
            blurSigma: 14,
            fill: ProfileGlassTones.dialogFill(context),
            borderRadius: radius,
            boxShadow: AppColors.glassShadowLifted,
            child: const SizedBox.expand(),
          ),
          child: const Material(
            type: MaterialType.transparency,
            child: SingleChildScrollView(
              key: ValueKey('profile-glass-dialog-scroll'),
              primary: false,
              physics: ClampingScrollPhysics(),
              child: _ProfileSwitcherSheet(),
            ),
          ),
        ),
      );
      return;
    }
    await showProfileGlassDialog<void>(
      context: context,
      maxWidth: 520,
      builder: (_) => const _ProfileSwitcherSheet(),
    );
  } finally {
    if (identical(_profileSwitcherNavigator, navigator)) {
      _profileSwitcherNavigator = null;
    }
  }
}

Future<void> quickSwitchProfile() async {
  final profiles = Get.find<ProfileService>();
  final current = profiles.captureWorkspace();
  final switchedTo = await profiles.quickSwitchProfile();
  if (!current()) return;
  if (switchedTo == null) {
    Get.snackbar(
      'profile_switch_title'.tr,
      'profile_quick_switch_single'.tr,
      snackPosition: SnackPosition.TOP,
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.all(14),
      borderRadius: 16,
      backgroundColor: AppColors.maroonSurface,
      colorText: Colors.white,
    );
    return;
  }

  requestAcceptedSelectionHaptic();
  Get.snackbar(
    'profile_switched_title'.tr,
    switchedTo.name.trim().isEmpty ? 'default_child_name'.tr : switchedTo.name,
    snackPosition: SnackPosition.TOP,
    duration: const Duration(milliseconds: 1400),
    margin: const EdgeInsets.all(14),
    borderRadius: 18,
    backgroundColor: AppColors.creamCard,
    colorText: AppColors.ink,
    icon: ProfileAvatar(
      stage: profiles.avatarStageFor(switchedTo.id),
      avatarId: switchedTo.avatarId,
      photoPath: switchedTo.avatarPhotoPath,
      radius: 17,
    ),
  );
}

class _ProfileSwitcherSheet extends StatefulWidget {
  const _ProfileSwitcherSheet();

  @override
  State<_ProfileSwitcherSheet> createState() => _ProfileSwitcherSheetState();
}

class _ProfileSwitcherSheetState extends State<_ProfileSwitcherSheet> {
  bool _switching = false;
  bool _creatingDialog = false;

  Future<void> _openCreateProfileDialog() async {
    if (_switching || _creatingDialog) return;
    _creatingDialog = true;
    try {
      await _showCreateProfileDialog(context);
    } finally {
      _creatingDialog = false;
    }
  }

  Future<void> _switchProfile(String id) async {
    if (_switching || _creatingDialog) return;
    final profiles = Get.find<ProfileService>();
    final current = profiles.captureWorkspace();
    final changed = profiles.activeProfileId.value != id;
    setState(() => _switching = true);
    try {
      await profiles.switchProfile(id);
      if (current() &&
          mounted &&
          profiles.activeProfileId.value == id &&
          ModalRoute.isCurrentOf(context) == true) {
        if (changed) requestAcceptedSelectionHaptic();
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profiles = Get.find<ProfileService>();
    return Stack(
      children: [
        const Positioned.fill(child: HeritageSurface(strength: .55)),
        Padding(
          key: const ValueKey('profile_switcher_glass'),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Obx(() {
            final list = profiles.profiles.toList();
            final wide = MediaQuery.sizeOf(context).width >= 600;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.switch_account_rounded, color: AppColors.maroon),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'profile_switch_title'.tr,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                    Text(
                      '${list.length}/${ProfileService.maxProfiles}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.inkSoft,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .42,
                  ),
                  child: SingleChildScrollView(
                    child: wide
                        ? Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final profile in list)
                                SizedBox(
                                  width: 250,
                                  child: _ProfileChoice(
                                    profileId: profile.id,
                                    onSwitch: _switchProfile,
                                  ),
                                ),
                            ],
                          )
                        : Column(
                            children: [
                              for (final profile in list) ...[
                                _ProfileChoice(
                                  profileId: profile.id,
                                  onSwitch: _switchProfile,
                                ),
                                if (profile != list.last)
                                  const SizedBox(height: 10),
                              ],
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SpringPressFeedback.builder(
                    enabled: profiles.canAddProfile,
                    builder: (context, states) => GlassSurface(
                      lens: Lens.button,
                      borderRadius: BorderRadius.circular(18),
                      fill: Color.alphaBlend(
                        AppColors.saffron.withValues(alpha: .08),
                        AppColors.glassFillStrong,
                      ),
                      border: Border.all(
                        color: AppColors.saffronDeep.withValues(alpha: .58),
                      ),
                      boxShadow: const [],
                      child: OutlinedButton.icon(
                        statesController: states,
                        onPressed: profiles.canAddProfile && !_switching
                            ? _openCreateProfileDialog
                            : null,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: Text(
                          profiles.canAddProfile
                              ? 'profile_add_new'.tr
                              : 'profile_limit_reached'.tr,
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: AppColors.saffronText,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          side: BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SpringPressFeedback.builder(
                    builder: (context, states) => TextButton(
                      statesController: states,
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: Text('cancel'.tr),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
        if (_switching)
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.creamCard,
              child: Center(
                child: Semantics(
                  label: 'auth_opening'.tr,
                  child: const CircularProgressIndicator(),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ProfileChoice extends StatelessWidget {
  final String profileId;
  final Future<void> Function(String) onSwitch;

  const _ProfileChoice({required this.profileId, required this.onSwitch});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<ProfileService>();
    final profile = service.profiles.firstWhere((item) => item.id == profileId);
    final active = profile.id == service.activeProfileId.value;
    return Semantics(
      selected: active,
      child: SpringPressFeedback.builder(
        builder: (context, states) => GlassSurface(
          lens: Lens.button,
          key: ValueKey('profile_choice_glass_${profile.id}'),
          borderRadius: BorderRadius.circular(20),
          fill: active
              ? Color.alphaBlend(
                  AppColors.saffron.withValues(
                    alpha: AppColors.isDark ? .20 : .13,
                  ),
                  AppColors.creamCard.withValues(
                    alpha: AppColors.isDark ? .42 : .28,
                  ),
                )
              : AppColors.creamCard.withValues(
                  alpha: AppColors.isDark ? .36 : .22,
                ),
          border: Border.all(
            color: active ? AppColors.saffronDeep : AppColors.glassBorder,
            width: active ? 1.6 : 1,
          ),
          boxShadow: active ? AppColors.glassShadow : const [],
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              statesController: states,
              borderRadius: BorderRadius.circular(20),
              onTap: () => onSwitch(profile.id),
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    ProfileAvatar(
                      stage: service.avatarStageFor(profile.id),
                      avatarId: profile.avatarId,
                      photoPath: profile.avatarPhotoPath,
                      radius: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name.trim().isEmpty
                                ? 'default_child_name'.tr
                                : profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${service.storiesReadCountFor(profile.id)} ${'profile_stories_read'.tr}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.inkSoft),
                          ),
                        ],
                      ),
                    ),
                    if (active)
                      Tooltip(
                        message: 'profile_active'.tr,
                        child: Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.saffronDeep,
                        ),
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

Future<void> _showCreateProfileDialog(BuildContext context) async {
  final profiles = Get.find<ProfileService>();
  final controller = TextEditingController();
  final selectedAvatar = AvatarFamily.cat.obs;
  var creating = false;
  var createdProfile = false;
  await showProfileGlassDialog<void>(
    context: context,
    maxWidth: 480,
    builder: (dialogContext) => Padding(
      key: const ValueKey('profile_create_glass'),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'profile_create_title'.tr,
              style: Theme.of(dialogContext).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'profile_create_name'.tr,
              hintText: 'profile_name_hint'.tr,
              filled: true,
              fillColor: AppColors.glassFill,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.glassBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.saffronDeep, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'choose_avatar'.tr,
            style: Theme.of(dialogContext).textTheme.labelLarge,
          ),
          const SizedBox(height: 10),
          Obx(
            () => AvatarFamilyChooser(
              selected: selectedAvatar.value,
              stage: AvatarStage.curious,
              families: AvatarFamily.values
                  .where((family) => family.unlock == AvatarUnlock.starter)
                  .toList(),
              onSelected: (family) => selectedAvatar.value = family,
            ),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                SpringPressFeedback.builder(
                  builder: (context, states) => TextButton(
                    statesController: states,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                    child: Text('cancel'.tr),
                  ),
                ),
                SpringPressFeedback.builder(
                  builder: (context, states) => GlassSurface(
                    lens: Lens.button,
                    borderRadius: BorderRadius.circular(16),
                    fill: Color.alphaBlend(
                      AppColors.saffron.withValues(alpha: .14),
                      AppColors.glassFillStrong,
                    ),
                    border: Border.all(color: AppColors.saffronDeep),
                    boxShadow: const [],
                    child: TextButton(
                      statesController: states,
                      onPressed: () async {
                        if (creating) return;
                        creating = true;
                        try {
                          final created = await profiles.createProfile(
                            name: controller.text,
                            avatarId: selectedAvatar.value.name,
                          );
                          if (created == null) {
                            creating = false;
                            return;
                          }
                          createdProfile = true;
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                        } catch (_) {
                          creating = false;
                          rethrow;
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.saffronText,
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      child: Text('profile_create_action'.tr),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  if (createdProfile && context.mounted) Navigator.of(context).pop();
  controller.dispose();
}
