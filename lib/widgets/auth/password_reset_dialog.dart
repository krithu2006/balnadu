import '../../services/auth_copy.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/auth_service.dart';
import '../../services/auth_validation.dart';
import 'auth_components.dart';
import 'password_dialog_components.dart';
import 'auth_gateway.dart';

Future<void> showPasswordResetDialog(
  BuildContext context,
  AuthService auth,
  String email,
) async {
  auth.error.value = null;
  final reduceMotion =
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: authText('auth_cancel'),
    barrierColor: Colors.black.withValues(alpha: .32),
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 240),
    pageBuilder: (_, _, _) => InheritedTheme.captureAll(
      context,
      AuthGatewayScope(
        child: PasswordResetDialog(auth: auth, initialEmail: email),
      ),
    ),
    transitionBuilder: (_, animation, _, child) {
      final progress = animation.drive(CurveTween(curve: authGatewayCurve));
      return FadeTransition(
        opacity: progress,
        child: reduceMotion
            ? child
            : ScaleTransition(
                scale: Tween<double>(begin: .96, end: 1).animate(progress),
                child: child,
              ),
      );
    },
  );
  auth.error.value = null;
}

class PasswordResetDialog extends StatefulWidget {
  const PasswordResetDialog({
    super.key,
    required this.auth,
    this.initialEmail = '',
  });
  final AuthService auth;
  final String initialEmail;
  @override
  State<PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<PasswordResetDialog> {
  final form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.initialEmail);
  bool sent = false;
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (widget.auth.busy.value || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final success = await widget.auth.sendPasswordResetEmail(email.text);
    if (success && mounted) setState(() => sent = true);
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final busy = widget.auth.busy.value;
    return PopScope(
      canPop: !busy,
      child: sent
          ? PasswordSuccessDialog(
              title: authText('auth_reset_success_title'),
              actionLabel: authText('auth_ok'),
              message: authText('auth_reset_success_message'),
              onDone: () => Navigator.of(context).pop(),
            )
          : PasswordDialogFrame(
              title: authText('auth_reset_title'),
              icon: Icons.mark_email_read_outlined,
              description: authText('auth_reset_description'),
              child: AutofillGroup(
                child: Form(
                  key: form,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthTextField(
                        key: const ValueKey('reset_email'),
                        label: authText('auth_email'),
                        hint: authText('auth_email_hint'),
                        icon: Icons.email_outlined,
                        controller: email,
                        validator: AuthValidation.resetEmail,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        enabled: !busy,
                        autofocus: widget.initialEmail.trim().isEmpty,
                        textInputAction: TextInputAction.done,
                        onSubmitted: send,
                      ),
                      const SizedBox(height: 20),
                      PasswordErrorBanner(
                        widget.auth.error.value,
                        title: authText('auth_reset_error_title'),
                        onRetry: busy
                            ? null
                            : () {
                                widget.auth.error.value = null;
                              },
                      ),
                      AuthPrimaryButton(
                        label: authText('auth_reset_send'),
                        loading: busy,
                        onPressed: busy ? null : send,
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSurfaceVariant,
                        ),
                        onPressed: busy
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Text(authText('auth_cancel')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  });
}
