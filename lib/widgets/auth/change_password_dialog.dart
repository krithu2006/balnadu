import '../../services/auth_copy.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/auth_service.dart';
import '../../services/auth_validation.dart';
import 'auth_components.dart';
import 'password_dialog_components.dart';

Future<void> showChangePasswordDialog(
  BuildContext context,
  AuthService auth,
) async {
  final uid = auth.account.value?.uid;
  if (auth.account.value?.canChangePassword != true || auth.busy.value) return;
  auth.error.value = null;
  final changed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ChangePasswordDialog(auth: auth),
  );
  auth.error.value = null;
  if (changed == true && context.mounted && auth.account.value?.uid == uid) {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => PasswordSuccessDialog(
        title: authText('auth_change_success_title'),
        message: authText('auth_change_success_message'),
        onDone: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }
}

class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key, required this.auth});
  final AuthService auth;
  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final form = GlobalKey<FormState>();
  final current = TextEditingController();
  final next = TextEditingController();
  final confirmation = TextEditingController();
  late final uid = widget.auth.account.value?.uid;
  @override
  void dispose() {
    current.dispose();
    next.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (widget.auth.busy.value || !form.currentState!.validate()) return;
    if (widget.auth.account.value?.uid != uid) {
      widget.auth.error.value = authText('auth_error_session');
      return;
    }
    FocusScope.of(context).unfocus();
    final success = await widget.auth.changePassword(
      currentPassword: current.text,
      newPassword: next.text,
      confirmation: confirmation.text,
    );
    if (success && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final busy = widget.auth.busy.value;
    return PopScope(
      canPop: !busy,
      child: PasswordDialogFrame(
        title: authText('auth_change_title'),
        description: authText('auth_change_description'),
        icon: Icons.lock_reset_rounded,
        child: AutofillGroup(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTextField(
                  key: const ValueKey('change_current'),
                  label: authText('auth_current_password'),
                  hint: authText('auth_current_hint'),
                  icon: Icons.lock_outline,
                  controller: current,
                  validator: AuthValidation.currentPassword,
                  password: true,
                  enabled: !busy,
                  autofocus: true,
                  autofillHints: const [AutofillHints.password],
                ),
                const SizedBox(height: 18),
                AuthTextField(
                  key: const ValueKey('change_new'),
                  label: authText('auth_new_password'),
                  hint: authText('auth_password_min_hint'),
                  icon: Icons.lock_outline,
                  controller: next,
                  validator: AuthValidation.password,
                  password: true,
                  enabled: !busy,
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: 18),
                AuthTextField(
                  key: const ValueKey('change_confirm'),
                  label: authText('auth_confirm_new'),
                  hint: authText('auth_confirm_new_hint'),
                  icon: Icons.lock_outline,
                  controller: confirmation,
                  validator: (value) =>
                      AuthValidation.confirmation(value, next.text),
                  password: true,
                  enabled: !busy,
                  textInputAction: TextInputAction.done,
                  onSubmitted: save,
                ),
                const SizedBox(height: 20),
                PasswordErrorBanner(
                  widget.auth.error.value,
                  title: authText('auth_change_error_title'),
                  onRetry: busy
                      ? null
                      : () {
                          widget.auth.error.value = null;
                        },
                ),
                AuthPrimaryButton(
                  label: authText('auth_change_save'),
                  loading: busy,
                  onPressed: busy ? null : save,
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
                      : () => Navigator.of(context).pop(false),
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
