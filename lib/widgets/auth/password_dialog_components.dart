import '../../services/auth_copy.dart';
import 'package:flutter/material.dart';
import 'auth_components.dart';
import 'auth_feedback_banner.dart';
import '../glass.dart';
import 'auth_gateway.dart';
import '../../theme/app_theme.dart';

/// Uses the same frosted overlay in account settings and all auth appearances.
class PasswordDialogFrame extends StatelessWidget {
  const PasswordDialogFrame({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.child,
    this.compact = false,
  });
  final bool compact;
  final String title, description;
  final IconData icon;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      insetAnimationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: colors.onSurface.withValues(alpha: .14)),
      ),
      child: _surface(
        context,
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!compact)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.secondary.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(icon, size: 26, color: colors.secondary),
                    ),
                  ),
                if (!compact) const SizedBox(height: 16),
                Semantics(
                  namesRoute: true,
                  header: true,
                  child: Text(
                    title,
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  style: text.bodyMedium?.copyWith(
                    color: AuthGatewayScope.of(context)
                        ? colors.onSurface
                        : colors.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: compact ? 18 : 24),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _surface(BuildContext context, Widget child) =>
      AuthGatewayScope.of(context)
      ? AuthModalSurface(child: child)
      : GlassSurface(
          lens: Lens.menu,
          blurSigma: AppColors.glassBlurOverlay,
          fill: Theme.of(context).colorScheme.surface.withValues(alpha: .96),
          borderRadius: BorderRadius.circular(28),
          child: child,
        );
}

class PasswordSuccessDialog extends StatelessWidget {
  const PasswordSuccessDialog({
    super.key,
    required this.title,
    required this.message,
    required this.onDone,
    this.actionLabel,
  });
  final String title, message;
  final VoidCallback onDone;
  final String? actionLabel;
  @override
  Widget build(BuildContext context) => PasswordDialogFrame(
    title: title,
    description: message,
    icon: Icons.check_circle_outline_rounded,
    child: AuthPrimaryButton(
      label: actionLabel ?? authText('auth_done'),
      onPressed: onDone,
    ),
  );
}

class PasswordErrorBanner extends StatelessWidget {
  const PasswordErrorBanner(
    this.message, {
    super.key,
    required this.title,
    this.onRetry,
  });
  final String? message;
  final String title;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) =>
      AuthFeedbackBanner(message: message, title: title, onRetry: onRetry);
}
