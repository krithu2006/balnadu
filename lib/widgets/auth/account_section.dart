import '../../services/auth_copy.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/auth_service.dart';
import '../../screens/auth/auth_screen.dart';
import '../../theme/app_theme.dart';
import '../glass.dart';
import 'change_password_dialog.dart';
import 'auth_components.dart';
import 'auth_gateway.dart';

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
          lens: Lens.card,
          borderRadius: BorderRadius.circular(20),
          padding: const EdgeInsets.all(14),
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
                  AuthGatewayScope(
                    child: AuthPrimaryButton(
                      label: authText('auth_google_signin'),
                      google: true,
                      filled: false,
                      loading: auth.busy.value,
                      onPressed: auth.busy.value ? null : auth.signInWithGoogle,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 52),
                        foregroundColor: AppColors.ink,
                        side: BorderSide(color: AppColors.glassBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: auth.busy.value
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AuthScreen(
                                  auth: auth,
                                  returnToPrevious: true,
                                ),
                              ),
                            ),
                      icon: const Icon(Icons.mail_outline_rounded, size: 20),
                      label: Text(
                        authText('auth_more_options'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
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
        width: 36,
        height: 36,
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

class _AccountActions extends StatelessWidget {
  const _AccountActions({required this.auth});
  final AuthService auth;
  @override
  Widget build(BuildContext context) => Obx(() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 12,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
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
