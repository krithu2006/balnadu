import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/auth_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../theme/app_theme.dart';
import '../glass.dart';

class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({
    super.key,
    required this.auth,
    this.label = 'Continue with Google',
    this.compact = false,
  });
  final AuthService auth;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) => Obx(() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = compact
        ? AppColors.ink
        : (dark ? const Color(0xFFE3E3E3) : const Color(0xFF1F1F1F));
    return OutlinedButton(
      onPressed: auth.busy.value ? null : auth.signInWithGoogle,
      style: OutlinedButton.styleFrom(
        backgroundColor: compact
            ? Colors.transparent
            : (dark ? const Color(0xFF131314) : Colors.white),
        foregroundColor: foreground,
        disabledForegroundColor: foreground.withValues(alpha: .65),
        minimumSize: Size(compact ? 0 : double.infinity, compact ? 48 : 54),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: BorderSide(
          color: compact
              ? AppColors.glassBorder
              : (dark ? const Color(0xFF8E918F) : const Color(0xFF747775)),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 16 : 20),
        ),
      ),
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: auth.busy.value
                ? CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                    semanticsLabel: 'Signing in',
                  )
                : Image.asset(
                    'assets/logo/google_g.png',
                    excludeFromSemantics: true,
                  ),
          ),
          const SizedBox(width: 12),
          Flexible(
            fit: compact ? FlexFit.loose : FlexFit.tight,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: foreground,
                fontSize: 14,
                height: 1.25,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (!compact) const SizedBox(width: 32),
        ],
      ),
    );
  });
}

class AccountSection extends StatelessWidget {
  const AccountSection({super.key, required this.auth});
  final AuthService auth;

  @override
  Widget build(BuildContext context) => Obx(() {
    final account = auth.account.value;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Account',
          style: AppFonts.display(
            Get.locale,
            base: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
              color: AppColors.saffronText,
            ),
          ),
        ),
        const SizedBox(height: 10),
        GlassSurface(
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _AccountAvatar(url: account?.photoUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            account == null
                                ? 'Guest mode'
                                : (account.name?.trim().isNotEmpty == true
                                      ? account.name!
                                      : 'Parent / Guardian'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (account == null || account.email != null)
                            Text(
                              account == null
                                  ? 'Using Balnadu without an online account'
                                  : account.email!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.inkSoft,
                                height: 1.3,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (account != null) ...[
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 84,
                        child: TextButton(
                          onPressed: auth.busy.value ? null : auth.signOut,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(80, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            foregroundColor: AppColors.saffronText,
                          ),
                          child: Text(
                            auth.busy.value ? 'Please wait…' : 'Sign out',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (account == null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Progress is stored on this device.',
                    style: text.bodySmall,
                  ),
                  GoogleAuthButton(
                    auth: auth,
                    label: 'Sign in with Google',
                    compact: true,
                  ),
                ],
                if (account != null && Get.isRegistered<CloudSyncService>())
                  _SyncStatus(sync: Get.find<CloudSyncService>()),
                if (auth.error.value != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(auth.error.value!, style: text.bodySmall),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  });
}

class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar({this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: AppColors.glassFill,
      child: Icon(
        Icons.account_circle_outlined,
        size: 28,
        color: AppColors.inkSoft,
      ),
    );
    return ClipOval(
      child: SizedBox(
        width: 40,
        height: 40,
        child: url == null || url!.isEmpty
            ? fallback
            : Image.network(
                url!,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : fallback,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class _SyncStatus extends StatelessWidget {
  const _SyncStatus({required this.sync});
  final CloudSyncService sync;

  @override
  Widget build(BuildContext context) => Obx(() {
    final attention = sync.status.value == CloudSyncStatus.needsAttention;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            sync.statusLabel,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        if (sync.message.value != null)
          Text(
            sync.message.value!,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        TextButton(
          onPressed: sync.status.value == CloudSyncStatus.syncing
              ? null
              : attention
              ? sync.reviewConflict
              : sync.syncNow,
          child: Text(attention ? 'Review sync' : 'Sync now'),
        ),
      ],
    );
  });
}
