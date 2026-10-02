import '../../services/auth_copy.dart';
import 'package:flutter/material.dart';
import 'auth_components.dart';
import 'auth_feedback_banner.dart';

/// Respects the caller's theme, including the auth page's scoped dark palette.
class PasswordDialogFrame extends StatelessWidget {
  const PasswordDialogFrame({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.child,
  });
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
      backgroundColor: colors.surface.withValues(alpha: .98),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: colors.onSurface.withValues(alpha: .14)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.secondary.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 26, color: colors.onSurface),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                namesRoute: true,
                header: true,
                child: Text(
                  title,
                  style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                description,
                style: text.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
  }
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
