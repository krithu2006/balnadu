import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/avatars.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'profile_avatar.dart';

Future<void> showProfileSwitcherSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ProfileSwitcherSheet(),
    );

Future<void> quickSwitchProfile() async {
  final profiles = Get.find<ProfileService>();
  final switchedTo = await profiles.quickSwitchProfile();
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
      avatarId: switchedTo.avatarId,
      photoPath: switchedTo.avatarPhotoPath,
      radius: 17,
    ),
  );
}

class _ProfileSwitcherSheet extends StatelessWidget {
  const _ProfileSwitcherSheet();

  @override
  Widget build(BuildContext context) {
    final profiles = Get.find<ProfileService>();
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: GlassSurface.overlay(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          fill: AppColors.glassFillStrong,
          boxShadow: AppColors.glassShadowLifted,
          border: Border.all(color: AppColors.glassBorder, width: 1),
          child: Obx(() {
            final list = profiles.profiles.toList();
            final wide = MediaQuery.sizeOf(context).width >= 600;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.inkFaint.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Icon(Icons.switch_account_rounded, color: AppColors.maroon),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'profile_switch_title'.tr,
                        style: Theme.of(context).textTheme.titleLarge,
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
                Flexible(
                  child: SingleChildScrollView(
                    child: wide
                        ? Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final profile in list)
                                SizedBox(
                                  width: 250,
                                  child: _ProfileChoice(profileId: profile.id),
                                ),
                            ],
                          )
                        : Column(
                            children: [
                              for (final profile in list) ...[
                                _ProfileChoice(profileId: profile.id),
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
                  child: OutlinedButton.icon(
                    onPressed: profiles.canAddProfile
                        ? () => _showCreateProfileDialog(context)
                        : null,
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text(
                      profiles.canAddProfile
                          ? 'profile_add_new'.tr
                          : 'profile_limit_reached'.tr,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.maroon,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      side: BorderSide(
                        color: AppColors.saffron.withValues(alpha: 0.55),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('cancel'.tr),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _ProfileChoice extends StatelessWidget {
  final String profileId;

  const _ProfileChoice({required this.profileId});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<ProfileService>();
    final profile = service.profiles.firstWhere((item) => item.id == profileId);
    final active = profile.id == service.activeProfileId.value;
    return Material(
      color: active
          ? AppColors.saffron.withValues(alpha: AppColors.isDark ? 0.18 : 0.13)
          : AppColors.cream,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          await service.switchProfile(profile.id);
          if (context.mounted) Navigator.of(context).pop();
        },
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? AppColors.saffronDeep
                  : AppColors.goldDeep.withValues(alpha: 0.22),
              width: active ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              ProfileAvatar(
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
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${service.storiesReadCountFor(profile.id)} ${'profile_stories_read'.tr}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              if (active)
                Icon(Icons.check_circle_rounded, color: AppColors.saffronDeep),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showCreateProfileDialog(BuildContext context) async {
  final profiles = Get.find<ProfileService>();
  final controller = TextEditingController();
  final selectedAvatar = 'lion'.obs;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.creamCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text('profile_create_title'.tr),
      content: SizedBox(
        width: 430,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'profile_create_name'.tr,
                  hintText: 'profile_name_hint'.tr,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'choose_avatar'.tr,
                style: Theme.of(dialogContext).textTheme.labelLarge,
              ),
              const SizedBox(height: 10),
              Obx(
                () => Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final avatar in avatarOptions)
                      InkWell(
                        onTap: () => selectedAvatar.value = avatar.id,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedAvatar.value == avatar.id
                                  ? AppColors.saffronDeep
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: ProfileAvatar(
                            avatarId: avatar.id,
                            photoPath: '',
                            radius: 20,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text('cancel'.tr),
        ),
        ElevatedButton(
          onPressed: () async {
            final created = await profiles.createProfile(
              name: controller.text,
              avatarId: selectedAvatar.value,
            );
            if (created == null) return;
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            if (context.mounted) Navigator.of(context).pop();
          },
          child: Text('profile_create_action'.tr),
        ),
      ],
    ),
  );
  // The route's Future resolves before its reverse animation finishes. Give
  // the TextField a moment to detach before releasing its controller.
  await Future<void>.delayed(const Duration(milliseconds: 250));
  controller.dispose();
}
