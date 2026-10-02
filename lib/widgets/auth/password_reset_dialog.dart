import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/auth_service.dart';
import '../../services/auth_validation.dart';
import 'auth_components.dart';

Future<void> showPasswordResetDialog(
  BuildContext context,
  AuthService auth,
  String email,
) async {
  auth.error.value = null;
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => PasswordResetDialog(auth: auth, initialEmail: email),
  );
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Password reset email sent')));
  }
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
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (widget.auth.busy.value || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final success = await widget.auth.sendPasswordResetEmail(email.text);
    if (success && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final colors = Theme.of(context).colorScheme;
    final busy = widget.auth.busy.value;
    return PopScope(
      canPop: !busy,
      child: Dialog(
        backgroundColor: colors.surface.withValues(alpha: .96),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: colors.onSurface.withValues(alpha: .12)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: AutofillGroup(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Reset password',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  const Text('Enter the email linked to your Balnadu account.'),
                  const SizedBox(height: 24),
                  AuthTextField(
                    key: const ValueKey('reset_email'),
                    label: 'Email',
                    hint: 'you@example.com',
                    icon: Icons.email_outlined,
                    controller: email,
                    validator: AuthValidation.email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    enabled: !busy,
                    textInputAction: TextInputAction.done,
                    onSubmitted: send,
                  ),
                  const SizedBox(height: 20),
                  AuthError(widget.auth.error.value),
                  AuthPrimaryButton(
                    label: 'Send reset link',
                    loading: busy,
                    onPressed: busy ? null : send,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: busy
                        ? null
                        : () {
                            widget.auth.error.value = null;
                            Navigator.of(context).pop(false);
                          },
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  });
}
