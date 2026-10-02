import '../../services/auth_copy.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/auth_service.dart';
import '../../services/cloud_sync_service.dart';
import '../../screens/auth/auth_screen.dart';
import '../../theme/app_theme.dart';
import '../glass.dart';
import 'change_password_dialog.dart';

class GoogleAuthButton extends StatelessWidget {
  const GoogleAuthButton({
    super.key,
    required this.auth,
    this.label,
    this.compact = false,
  });
  final AuthService auth;
  final String? label;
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
                    semanticsLabel: authText('auth_signing_in'),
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
              label ?? authText('auth_google_continue'),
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
          authText('auth_account'),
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
          padding: const EdgeInsets.all(18),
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
                                ? authText('auth_guest')
                                : (account.name?.trim().isNotEmpty == true
                                      ? account.name!
                                      : authText('auth_parent')),
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.ink,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (account == null || account.email != null)
                            Text(
                              account == null
                                  ? authText('auth_guest_account')
                                  : account.email!,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.inkSoft,
                                height: 1.3,
                              ),
                            ),
                          if (account != null &&
                              account.providerIds.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              account.canChangePassword
                                  ? account.providerIds.contains('google.com')
                                        ? authText('auth_email_google')
                                        : authText('auth_email_password')
                                  : account.providerIds.contains('google.com')
                                  ? authText('auth_google_account')
                                  : authText('auth_parent_account'),
                              style: text.labelSmall?.copyWith(
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (account == null) ...[
                  const SizedBox(height: 8),
                  Text(
                    authText('auth_local_progress'),
                    style: text.bodySmall?.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 12),
                  GoogleAuthButton(
                    auth: auth,
                    label: authText('auth_google_signin'),
                    compact: true,
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: AppColors.inkSoft,
                    ),
                    onPressed: auth.busy.value
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => AuthScreen(auth: auth),
                            ),
                          ),
                    child: Text(authText('auth_more_options')),
                  ),
                ],
                if (account != null && Get.isRegistered<CloudSyncService>())
                  _SyncStatus(sync: Get.find<CloudSyncService>()),
                if (account != null) _AccountActions(auth: auth),
                if (auth.error.value != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      authMessage(auth.error.value!),
                      style: text.bodySmall,
                    ),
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
        width: 48,
        height: 48,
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
    final busy = sync.status.value == CloudSyncStatus.syncing;
    final failed = sync.status.value == CloudSyncStatus.offline;
    final icon = switch (sync.status.value) {
      CloudSyncStatus.synced => Icons.cloud_done_outlined,
      CloudSyncStatus.syncing => Icons.sync_rounded,
      CloudSyncStatus.pending => Icons.cloud_upload_outlined,
      CloudSyncStatus.offline => Icons.cloud_off_outlined,
      CloudSyncStatus.needsAttention => Icons.help_outline_rounded,
      CloudSyncStatus.localOnly => Icons.phone_android_outlined,
    };
    final color = failed
        ? Theme.of(context).colorScheme.error
        : attention || sync.status.value == CloudSyncStatus.pending
        ? AppColors.saffronText
        : sync.status.value == CloudSyncStatus.synced
        ? Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFFBDD4B4)
              : const Color(0xFF385934)
        : AppColors.ink;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Row(
            children: [
              if (busy)
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              else
                Icon(icon, size: 22, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    authMessage(sync.statusLabel),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (sync.message.value != null) ...[
          const SizedBox(height: 8),
          Text(
            authMessage(sync.message.value!),
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
          ),
        ],
      ],
    );
  });
}

class _AccountActions extends StatelessWidget {
  const _AccountActions({required this.auth});
  final AuthService auth;
  @override
  Widget build(BuildContext context) => Obx(() {
    final sync = Get.isRegistered<CloudSyncService>()
        ? Get.find<CloudSyncService>()
        : null;
    final busy =
        auth.busy.value || sync?.status.value == CloudSyncStatus.syncing;
    final attention = sync?.status.value == CloudSyncStatus.needsAttention;
    final failed = sync?.status.value == CloudSyncStatus.offline;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (sync != null)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: AppColors.saffron,
                foregroundColor: const Color(0xFF281B12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: busy
                  ? null
                  : attention
                  ? sync.reviewConflict
                  : sync.syncNow,
              icon: Icon(
                attention ? Icons.tune_rounded : Icons.sync_rounded,
                size: 18,
              ),
              label: Text(
                attention
                    ? authText('auth_sync_review')
                    : failed
                    ? authText('auth_sync_retry')
                    : authText('auth_sync_now'),
              ),
            ),
          if (auth.account.value?.canChangePassword == true)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.ink,
                side: BorderSide(color: AppColors.glassBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: auth.busy.value
                  ? null
                  : () => showChangePasswordDialog(context, auth),
              icon: const Icon(Icons.lock_reset_rounded, size: 18),
              label: Text(authText('auth_change_title')),
            ),
          TextButton.icon(
            onPressed: auth.busy.value ? null : auth.signOut,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.inkSoft,
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(
              auth.busy.value
                  ? authText('auth_wait')
                  : authText('auth_signout'),
            ),
          ),
        ],
      ),
    );
  });
}
