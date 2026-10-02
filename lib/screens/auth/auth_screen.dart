import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../services/auth_service.dart';
import '../../services/auth_validation.dart';
import '../../services/theme_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth/auth_components.dart';
import '../../widgets/auth/password_reset_dialog.dart';

class BalnaduAuthLogo extends StatelessWidget {
  const BalnaduAuthLogo({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/logo/app_logo_adaptive.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    semanticLabel: 'Balnadu logo',
  );
}

enum _EntryPage { welcome, create, login }

/// Exactly three presentation states. Firebase's existing auth stream still
/// controls the gate and UID ownership; no child or cloud state lives here.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.auth});
  final AuthService auth;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _EntryPage page = _EntryPage.welcome;
  bool goingBack = false;
  void show(_EntryPage next) {
    if (widget.auth.busy.value || next == page) return;
    FocusManager.instance.primaryFocus?.unfocus();
    widget.auth.error.value = null;
    setState(() {
      goingBack = next == _EntryPage.welcome;
      page = next;
    });
  }

  AppPalette get palette {
    if (Get.isRegistered<AppThemeService>()) {
      return Get.find<AppThemeService>().colorTheme.value.palette(true);
    }
    final current = AppColors.palette;
    return AppColorTheme.values
        .firstWhere(
          (theme) =>
              theme.palette(AppColors.isDark).background ==
                  current.background &&
              theme.palette(AppColors.isDark).primaryAccent ==
                  current.primaryAccent,
          orElse: () => AppColorTheme.signature,
        )
        .palette(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Theme(
      data: AppTheme.forLocale(Get.locale, colors),
      child: Obx(
        () => PopScope(
          canPop: page == _EntryPage.welcome && !widget.auth.busy.value,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) show(_EntryPage.welcome);
          },
          child: Scaffold(
            backgroundColor: colors.background,
            body: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-.6, -.8),
                  radius: 1.4,
                  colors: [
                    Color.lerp(colors.background, colors.surfaceVariant, .45)!,
                    colors.background,
                  ],
                ),
              ),
              child: SafeArea(
                child: AnimatedSwitcher(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  reverseDuration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [
                      for (final child in previous)
                        ExcludeSemantics(child: IgnorePointer(child: child)),
                      ?current,
                    ],
                  ),
                  transitionBuilder: (child, animation) {
                    final fade = FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                    if (reduceMotion) return fade;
                    final incoming = child.key == ValueKey(page);
                    final direction = goingBack ? -1.0 : 1.0;
                    return SlideTransition(
                      position:
                          Tween<Offset>(
                            begin: Offset(
                              (incoming ? direction : -direction) * .07,
                              0,
                            ),
                            end: Offset.zero,
                          ).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                      child: fade,
                    );
                  },
                  child: page == _EntryPage.welcome
                      ? _WelcomePage(
                          key: ValueKey(page),
                          auth: widget.auth,
                          create: () => show(_EntryPage.create),
                          login: () => show(_EntryPage.login),
                        )
                      : _AccountPage(
                          key: ValueKey(page),
                          auth: widget.auth,
                          create: page == _EntryPage.create,
                          back: () => show(_EntryPage.welcome),
                          switchPage: () => show(
                            page == _EntryPage.create
                                ? _EntryPage.login
                                : _EntryPage.create,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({
    super.key,
    required this.auth,
    required this.create,
    required this.login,
  });
  final AuthService auth;
  final VoidCallback create, login;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => SingleChildScrollView(
      primary: false,
      key: const ValueKey('auth_scroll_welcome'),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (bounds.maxHeight - 44).clamp(0, double.infinity),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BalnaduAuthLogo()),
                  const SizedBox(height: 12),
                  Text(
                    'Balnadu',
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(letterSpacing: 1.6),
                  ),
                  const SizedBox(height: 28),
                  const AuthHeading(
                    'Stories that grow with them',
                    centered: true,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Discover timeless Jain stories, build good habits, and keep every child's journey safe.",
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.6),
                  ),
                  const SizedBox(height: 36),
                  Obx(
                    () => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AuthError(auth.error.value),
                        AuthPrimaryButton(
                          label: 'Begin the journey',
                          onPressed: auth.busy.value ? null : create,
                        ),
                        const SizedBox(height: 12),
                        AuthPrimaryButton(
                          label: 'I already have an account',
                          filled: false,
                          onPressed: auth.busy.value ? null : login,
                        ),
                        const SizedBox(height: 8),
                        _GuestAction(auth: auth),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Parent or guardian account',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Guest progress stays on this device.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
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

class _AccountPage extends StatefulWidget {
  const _AccountPage({
    super.key,
    required this.auth,
    required this.create,
    required this.back,
    required this.switchPage,
  });
  final AuthService auth;
  final bool create;
  final VoidCallback back, switchPage;
  @override
  State<_AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<_AccountPage> {
  final scroll = ScrollController(keepScrollOffset: false);
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController();
  final password = TextEditingController(),
      confirmation = TextEditingController();
  final nameFocus = FocusNode(), emailFocus = FocusNode();
  final passwordFocus = FocusNode(), confirmationFocus = FocusNode();
  @override
  void dispose() {
    scroll.dispose();
    for (final controller in [name, email, password, confirmation]) {
      controller.dispose();
    }
    for (final focus in [
      nameFocus,
      emailFocus,
      passwordFocus,
      confirmationFocus,
    ]) {
      focus.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (widget.auth.busy.value || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final success = widget.create
        ? await widget.auth.createAccountWithEmailPassword(
            name: name.text,
            email: email.text,
            password: password.text,
          )
        : await widget.auth.signInWithEmailPassword(
            email: email.text,
            password: password.text,
          );
    if (success) TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => SingleChildScrollView(
      primary: false,
      controller: scroll,
      key: ValueKey('auth_scroll_${widget.create ? 'create' : 'login'}'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Obx(() {
              final busy = widget.auth.busy.value;
              return AutofillGroup(
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            style: IconButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            key: const ValueKey('auth_back'),
                            tooltip: 'Back',
                            onPressed: busy ? null : widget.back,
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                          const Spacer(),
                          const BalnaduAuthLogo(size: 40),
                        ],
                      ),
                      const SizedBox(height: 22),
                      AuthHeading(
                        widget.create ? 'Create your account' : 'Welcome back',
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.create
                            ? "Save each child's reading journey and continue on any device."
                            : "Continue your family's Balnadu journey.",
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (widget.create) ...[
                        AuthTextField(
                          key: const ValueKey('auth_name'),
                          label: 'Full name',
                          hint: 'Your name',
                          icon: Icons.person_outline,
                          controller: name,
                          focusNode: nameFocus,
                          validator: AuthValidation.name,
                          enabled: !busy,
                          autofillHints: const [AutofillHints.name],
                          onSubmitted: emailFocus.requestFocus,
                        ),
                        const SizedBox(height: 18),
                      ],
                      AuthTextField(
                        key: const ValueKey('auth_email'),
                        label: 'Email',
                        hint: 'you@example.com',
                        icon: Icons.email_outlined,
                        controller: email,
                        focusNode: emailFocus,
                        validator: AuthValidation.email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        onSubmitted: passwordFocus.requestFocus,
                      ),
                      const SizedBox(height: 18),
                      AuthTextField(
                        key: const ValueKey('auth_password'),
                        label: 'Password',
                        hint: widget.create
                            ? 'At least 8 characters'
                            : 'Your password',
                        icon: Icons.lock_outline,
                        controller: password,
                        focusNode: passwordFocus,
                        validator: AuthValidation.password,
                        password: true,
                        enabled: !busy,
                        autofillHints: [
                          widget.create
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        textInputAction: widget.create
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onSubmitted: widget.create
                            ? confirmationFocus.requestFocus
                            : submit,
                      ),
                      if (widget.create) ...[
                        const SizedBox(height: 18),
                        AuthTextField(
                          key: const ValueKey('auth_confirmation'),
                          label: 'Confirm password',
                          hint: 'Re-enter your password',
                          icon: Icons.lock_outline,
                          controller: confirmation,
                          focusNode: confirmationFocus,
                          validator: (value) =>
                              AuthValidation.confirmation(value, password.text),
                          password: true,
                          enabled: !busy,
                          autofillHints: const [AutofillHints.newPassword],
                          textInputAction: TextInputAction.done,
                          onSubmitted: submit,
                        ),
                      ] else
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: busy
                                ? null
                                : () => showPasswordResetDialog(
                                    context,
                                    widget.auth,
                                    email.text,
                                  ),
                            child: const Text('Forgot password?'),
                          ),
                        ),
                      const SizedBox(height: 24),
                      AuthError(widget.auth.error.value),
                      AuthPrimaryButton(
                        label: widget.create ? 'Create account' : 'Log in',
                        loading:
                            busy && widget.auth.emailOperation.value != null,
                        onPressed: busy ? null : submit,
                      ),
                      const AuthDivider(),
                      AuthPrimaryButton(
                        label: 'Continue with Google',
                        filled: false,
                        google: true,
                        loading:
                            busy && widget.auth.emailOperation.value == null,
                        onPressed: busy ? null : widget.auth.signInWithGoogle,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            widget.create
                                ? 'Already have an account?'
                                : 'New here?',
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: busy ? null : widget.switchPage,
                            child: Text(
                              widget.create ? 'Log in' : 'Create account',
                            ),
                          ),
                        ],
                      ),
                      _GuestAction(auth: widget.auth),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    ),
  );
}

class _GuestAction extends StatelessWidget {
  const _GuestAction({required this.auth});
  final AuthService auth;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: auth.busy.value ? null : auth.continueAsGuest,
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    child: const Text('Continue as guest'),
  );
}
