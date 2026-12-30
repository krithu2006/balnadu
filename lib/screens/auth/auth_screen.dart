import '../../services/auth_copy.dart';
import '../../widgets/balnadu_motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/account_deletion_client.dart';
import '../../services/account_deletion_journal.dart';
import '../../services/auth_service.dart';
import '../../services/auth_validation.dart';
import '../../services/theme_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth/auth_gateway.dart';
import '../../widgets/auth/auth_components.dart';
import '../../widgets/auth/password_reset_dialog.dart';
import '../../widgets/auth/password_dialog_components.dart';
import '../../widgets/glass.dart';
import '../../widgets/spring_press_feedback.dart';

class BalnaduAuthLogo extends StatelessWidget {
  const BalnaduAuthLogo({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/logo/app_logo_adaptive.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    semanticLabel: authText('auth_logo'),
  );
}

enum _EntryPage { welcome, create, login }

/// Three entry pages and the sign-in recovery prompt share the existing route.
/// Firebase controls the gate and UID ownership; no progress state lives here.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.auth,
    this.returnToPrevious = false,
  });
  final bool returnToPrevious;
  final AuthService auth;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  bool entranceStarted = false;
  Worker? entryWorker;
  bool returning = false;
  @override
  void initState() {
    super.initState();
    entryWorker = everAll([widget.auth.account, widget.auth.busy], (_) {
      if (!widget.returnToPrevious ||
          widget.auth.busy.value ||
          widget.auth.account.value == null ||
          returning) {
        return;
      }
      returning = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final route = ModalRoute.of(context);
          if (route != null) Navigator.of(context).removeRoute(route);
        }
      });
    });
  }

  Future<void> continueGuest() async {
    await widget.auth.continueAsGuest();
    if (mounted &&
        widget.returnToPrevious &&
        widget.auth.guest.value &&
        widget.auth.error.value == null &&
        !returning) {
      returning = true;
      Navigator.of(context).pop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      entrance.value = 1;
      entranceStarted = true;
    } else if (!entranceStarted) {
      entranceStarted = true;
      entrance.forward();
    }
  }

  @override
  void dispose() {
    entryWorker?.dispose();
    entrance.dispose();
    super.dispose();
  }

  _EntryPage page = _EntryPage.welcome;
  bool goingBack = false;
  bool acknowledgedSignIn = false;
  void show(_EntryPage next) {
    if (widget.auth.busy.value || next == page) return;
    FocusManager.instance.primaryFocus?.unfocus();
    widget.auth.error.value = null;
    setState(() {
      goingBack = next == _EntryPage.welcome;
      page = next;
    });
  }

  AppPalette palette(BuildContext context) {
    if (Get.isRegistered<AppThemeService>()) {
      return Get.find<AppThemeService>().activePalette;
    }
    // Before services are registered, use the inherited application appearance.
    // No child profile or separate login preference is needed for this fallback.
    final brightness = Theme.of(context).brightness;
    return AppColors.palette.brightness == brightness
        ? AppColors.palette
        : AppColorTheme.signature.palette(brightness == Brightness.dark);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return Obx(() {
      final colors = palette(context);
      return AuthGatewayScope(
        child: Theme(
          data: AppTheme.forLocale(Get.locale, colors),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                (colors.brightness == Brightness.dark
                        ? SystemUiOverlayStyle.light
                        : SystemUiOverlayStyle.dark)
                    .copyWith(
                      statusBarColor: Colors.transparent,
                      systemNavigationBarColor:
                          !kIsWeb &&
                              defaultTargetPlatform == TargetPlatform.android
                          ? Colors.transparent
                          : colors.background,
                      systemNavigationBarDividerColor: Colors.transparent,
                      systemNavigationBarIconBrightness:
                          colors.brightness == Brightness.dark
                          ? Brightness.light
                          : Brightness.dark,
                    ),
            child: PopScope(
              canPop: page == _EntryPage.welcome && !widget.auth.busy.value,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) show(_EntryPage.welcome);
              },
              child: Scaffold(
                backgroundColor: colors.background,
                body: AuthGatewayBackground(
                  palette: colors,
                  child: SafeArea(
                    child: Column(
                      children: [
                        AuthTopBar(
                          onBack: widget.auth.busy.value
                              ? null
                              : page != _EntryPage.welcome
                              ? () => show(_EntryPage.welcome)
                              : widget.returnToPrevious
                              ? () => Navigator.of(context).pop()
                              : null,
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 240),
                            reverseDuration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 240),
                            layoutBuilder: (current, previous) => Stack(
                              fit: StackFit.expand,
                              children: [
                                for (final child in previous)
                                  ExcludeSemantics(
                                    child: IgnorePointer(child: child),
                                  ),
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
                                        (incoming ? direction : -direction) *
                                            .07,
                                        0,
                                      ),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: authGatewayCurve,
                                      ),
                                    ),
                                child: fade,
                              );
                            },
                            child:
                                widget.auth.signInAgainRequired.value &&
                                    !acknowledgedSignIn
                                ? Center(
                                    child: SingleChildScrollView(
                                      child: Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 440,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              const BalnaduAuthLogo(size: 72),
                                              const SizedBox(height: 24),
                                              AuthHeading(
                                                authText(
                                                  'auth_signin_again_title',
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                authText(
                                                  'auth_signin_again_message',
                                                ),
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  height: 1.5,
                                                ),
                                              ),
                                              const SizedBox(height: 24),
                                              AuthPrimaryButton(
                                                label: authText('auth_signin'),
                                                onPressed:
                                                    widget.auth.busy.value
                                                    ? null
                                                    : () {
                                                        setState(() {
                                                          acknowledgedSignIn =
                                                              true;
                                                          page =
                                                              _EntryPage.login;
                                                        });
                                                      },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : page == _EntryPage.welcome
                                ? _WelcomePage(
                                    key: ValueKey(page),
                                    auth: widget.auth,
                                    entrance: entrance,
                                    guest: continueGuest,
                                    create: () => show(_EntryPage.create),
                                    login: () => show(_EntryPage.login),
                                  )
                                : _AccountPage(
                                    key: ValueKey(page),
                                    auth: widget.auth,
                                    create: page == _EntryPage.create,
                                    guest: continueGuest,
                                    back: () => show(_EntryPage.welcome),
                                    switchPage: () => show(
                                      page == _EntryPage.create
                                          ? _EntryPage.login
                                          : _EntryPage.create,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({
    super.key,
    required this.auth,
    required this.entrance,
    required this.guest,
    required this.create,
    required this.login,
  });
  final AuthService auth;
  final Animation<double> entrance;
  final VoidCallback create, login, guest;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 700;
      final colors = Theme.of(context).colorScheme;
      final story = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            authText('auth_story_label'),
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          AuthEntrance(animation: entrance, child: const AuthStoryWindow()),
        ],
      );
      final actions = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthEntrance(
            animation: entrance,
            start: .14,
            child: Column(
              children: [
                AuthHeading(authText('auth_welcome_title'), centered: true),
                const SizedBox(height: 14),
                Text(
                  authText('auth_welcome_description'),
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontSize: 16, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          AuthEntrance(
            animation: entrance,
            start: .28,
            child: Obx(
              () => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthError(auth.error.value),
                  AuthPrimaryButton(
                    label: authText('auth_begin'),
                    onPressed: auth.busy.value ? null : create,
                  ),
                  const SizedBox(height: 10),
                  AuthPrimaryButton(
                    label: authText('auth_have_account'),
                    filled: false,
                    onPressed: auth.busy.value ? null : login,
                  ),
                  const SizedBox(height: 2),
                  _GuestAction(auth: auth, onPressed: guest),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            authText('auth_parent_helper'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            authText('auth_guest_helper'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (AccountDeletionClient.configuredEndpoint case final Uri endpoint)
            FutureBuilder<SharedPreferences>(
              future: SharedPreferences.getInstance(),
              builder: (context, snapshot) {
                final prefs = snapshot.data;
                if (prefs == null) return const SizedBox.shrink();
                final journal = AccountDeletionJournal(prefs);
                final uid = journal.accounts.lastOrNull;
                if (uid == null) return const SizedBox.shrink();
                return TextButton(
                  key: const ValueKey('signed_out_deletion_receipt'),
                  onPressed: () => showMotionDialog<void>(
                    context: context,
                    builder: (context) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: GlassSurface.chrome(
                        lens: Lens.menu,
                        padding: const EdgeInsets.all(20),
                        child: FutureBuilder<DeletionRequestState>(
                          future: journal.check(
                            uid,
                            AccountDeletionClient(endpoint),
                          ),
                          builder: (context, receipt) {
                            final server = switch (receipt.data) {
                              DeletionRequestState.completed =>
                                'delete_account_completed'.tr,
                              DeletionRequestState.pending =>
                                'delete_account_pending'.tr,
                              DeletionRequestState.unconfirmed ||
                              DeletionRequestState.noRequest =>
                                'delete_account_unconfirmed'.tr,
                              null when receipt.hasError =>
                                'delete_account_unconfirmed'.tr,
                              null => 'deletion_receipt_check'.tr,
                            };
                            final known =
                                receipt.hasData &&
                                receipt.data !=
                                    DeletionRequestState.unconfirmed;
                            final local = journal.localCleanupPending(uid)
                                ? 'deletion_local_pending'.tr
                                : 'deletion_local_complete'.tr;
                            return Text(known ? '$server\n\n$local' : server);
                          },
                        ),
                      ),
                    ),
                  ),
                  child: Text('deletion_receipt_check'.tr),
                );
              },
            ),
        ],
      );
      return SingleChildScrollView(
        primary: false,
        key: const ValueKey('auth_scroll_welcome'),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1024),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                wide ? 36 : 22,
                8,
                wide ? 36 : 22,
                40,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (bounds.maxHeight - 48).clamp(0, double.infinity),
                ),
                child: wide
                    ? Row(
                        children: [
                          Expanded(child: story),
                          const SizedBox(width: 42),
                          Expanded(child: actions),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [story, const SizedBox(height: 28), actions],
                      ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _AccountPage extends StatefulWidget {
  const _AccountPage({
    super.key,
    required this.auth,
    required this.create,
    required this.back,
    required this.switchPage,
    required this.guest,
  });
  final AuthService auth;
  final bool create;
  final VoidCallback back, switchPage, guest;
  @override
  State<_AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<_AccountPage> {
  Worker? errorWorker;
  bool showingError = false;
  @override
  void initState() {
    super.initState();
    errorWorker = ever(widget.auth.error, (message) {
      if (message != null) presentError(message);
    });
  }

  Future<void> presentError(String message) async {
    if (showingError || !mounted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    showingError = true;
    FocusScope.of(context).unfocus();
    final reduce =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: authText('auth_try_again'),
      barrierColor: Colors.black.withValues(alpha: .24),
      transitionDuration: reduce
          ? Duration.zero
          : const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, _, _) => InheritedTheme.captureAll(
        context,
        AuthGatewayScope(
          child: PasswordDialogFrame(
            key: const ValueKey('auth_error_dialog'),
            title: authText('auth_signin_error_title'),
            description: authMessage(message),
            icon: Icons.info_outline_rounded,
            child: AuthPrimaryButton(
              label: authText('auth_try_again'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        ),
      ),
      transitionBuilder: (_, animation, _, child) {
        final progress = animation.drive(CurveTween(curve: authGatewayCurve));
        return FadeTransition(
          opacity: progress,
          child: reduce
              ? child
              : ScaleTransition(
                  scale: Tween<double>(begin: .96, end: 1).animate(progress),
                  child: child,
                ),
        );
      },
    );
    showingError = false;
    if (widget.auth.error.value == message) widget.auth.error.value = null;
  }

  final scroll = ScrollController(keepScrollOffset: false);
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController();
  final password = TextEditingController(),
      confirmation = TextEditingController();
  final nameFocus = FocusNode(), emailFocus = FocusNode();
  final passwordFocus = FocusNode(), confirmationFocus = FocusNode();
  @override
  void dispose() {
    errorWorker?.dispose();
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
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Obx(() {
              final busy = widget.auth.busy.value;
              return AutofillGroup(
                child: Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthHeading(
                        widget.create
                            ? authText('auth_create_title')
                            : authText('auth_welcome_back'),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.create
                            ? authText('auth_create_description')
                            : authText('auth_login_description'),
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      AuthGlassPane(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AuthPrimaryButton(
                              label: authText('auth_google_continue'),
                              filled: false,
                              google: true,
                              loading:
                                  busy &&
                                  widget.auth.emailOperation.value == null,
                              onPressed: busy
                                  ? null
                                  : widget.auth.signInWithGoogle,
                            ),
                            const AuthDivider(),
                            if (widget.create) ...[
                              AuthTextField(
                                key: const ValueKey('auth_name'),
                                label: authText('auth_name'),
                                hint: authText('auth_name_hint'),
                                icon: Icons.person_outline,
                                controller: name,
                                focusNode: nameFocus,
                                validator: AuthValidation.name,
                                enabled: !busy,
                                autofillHints: const [AutofillHints.name],
                                onSubmitted: emailFocus.requestFocus,
                              ),
                              const SizedBox(height: 12),
                            ],
                            AuthTextField(
                              key: const ValueKey('auth_email'),
                              label: authText('auth_email'),
                              hint: authText('auth_email_hint'),
                              icon: Icons.email_outlined,
                              controller: email,
                              focusNode: emailFocus,
                              validator: AuthValidation.email,
                              enabled: !busy,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              onSubmitted: passwordFocus.requestFocus,
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const ValueKey('auth_password'),
                              label: authText('auth_password'),
                              hint: widget.create
                                  ? authText('auth_password_min_hint')
                                  : authText('auth_password_hint'),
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
                              const SizedBox(height: 12),
                              AuthTextField(
                                key: const ValueKey('auth_confirmation'),
                                label: authText('auth_confirm_password'),
                                hint: authText('auth_confirm_hint'),
                                icon: Icons.lock_outline,
                                controller: confirmation,
                                focusNode: confirmationFocus,
                                validator: (value) =>
                                    AuthValidation.confirmation(
                                      value,
                                      password.text,
                                    ),
                                password: true,
                                enabled: !busy,
                                autofillHints: const [
                                  AutofillHints.newPassword,
                                ],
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
                                  child: Text(authText('auth_forgot')),
                                ),
                              ),
                            SizedBox(height: widget.create ? 12 : 2),
                            AuthPrimaryButton(
                              label: widget.create
                                  ? authText('auth_create')
                                  : authText('auth_login'),
                              loading:
                                  busy &&
                                  widget.auth.emailOperation.value != null,
                              onPressed: busy ? null : submit,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          Text(
                            widget.create
                                ? authText('auth_already_account')
                                : authText('auth_new_here'),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              textStyle: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            onPressed: busy ? null : widget.switchPage,
                            child: Text(
                              widget.create
                                  ? authText('auth_login')
                                  : authText('auth_create'),
                            ),
                          ),
                        ],
                      ),
                      _GuestAction(auth: widget.auth, onPressed: widget.guest),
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
  const _GuestAction({required this.auth, required this.onPressed});
  final VoidCallback onPressed;
  final AuthService auth;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: auth.busy.value ? null : onPressed,
    icon: const Icon(Icons.auto_stories_outlined, size: 18),
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    label: Text(authText('auth_guest_continue')),
  );
}

/// Independent of the scroll viewport: branding stays centered even with Back.
class AuthTopBar extends StatelessWidget {
  const AuthTopBar({super.key, required this.onBack});
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('auth_fixed_header'),
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    child: Row(
      children: [
        SpringPressFeedback.builder(
          enabled: onBack != null,
          compressionScale: .96,
          builder: (context, states) => LiquidNavigationGlass(
            borderRadius: BorderRadius.circular(24),
            child: IconButton(
              key: const ValueKey('auth_back'),
              tooltip: authText('auth_back'),
              statesController: states,
              onPressed: onBack,
              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: Icon(
                Icons.chevron_left_rounded,
                size: 26,
                shadows: LiquidNavigationGlass.foregroundShadows(context),
              ),
            ),
          ),
        ),
        Expanded(
          child: Text(
            'Balnadu',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 48, height: 48, child: BalnaduAuthLogo(size: 42)),
      ],
    ),
  );
}
