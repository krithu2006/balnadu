import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/decorations.dart';

class BalnaduAuthLogo extends StatelessWidget {
  const BalnaduAuthLogo({super.key});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/logo/app_logo_adaptive.png',
    width: 96,
    height: 96,
    fit: BoxFit.contain,
    semanticLabel: 'Balnadu logo',
  );
}

enum _EntryPage { welcome, returningParent, firstTimeParent }

/// Three presentation states inside the existing authentication gate.
/// Account state, Google sign-in and guest persistence remain in AuthService.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.auth});
  final AuthService auth;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _EntryPage _page = _EntryPage.welcome;
  bool _goingBack = false;

  void _show(_EntryPage page) {
    if (widget.auth.busy.value || page == _page) return;
    setState(() {
      _goingBack = page == _EntryPage.welcome;
      _page = page;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: _page == _EntryPage.welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _show(_EntryPage.welcome);
      },
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.creamWarm, AppColors.cream, AppColors.cream],
              stops: const [0, .55, 1],
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: LotusWatermarkPainter()),
                ),
              ),
              SafeArea(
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
                    final incoming = child.key == ValueKey(_page);
                    final direction = _goingBack ? -1.0 : 1.0;
                    final offset =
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
                        );
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(position: offset, child: child),
                    );
                  },
                  child: _pageContent(context, key: ValueKey(_page)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pageContent(BuildContext context, {required Key key}) {
    final welcome = _page == _EntryPage.welcome;
    final firstTime = _page == _EntryPage.firstTimeParent;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(
      color: AppColors.inkSoft,
      height: 1.5,
    );
    return LayoutBuilder(
      key: key,
      builder: (context, viewport) {
        final width = viewport.maxWidth.clamp(0.0, 460.0);
        final headingSize = width < 350 ? 42.0 : (width < 410 ? 48.0 : 54.0);
        final title = GoogleFonts.lora(
          fontSize: welcome ? (headingSize - 6).clamp(42.0, 54.0) : headingSize,
          height: 1.12,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
        );
        return SingleChildScrollView(
          key: ValueKey('auth_scroll_${_page.name}'),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (viewport.maxHeight - 40).clamp(
                      0.0,
                      double.infinity,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (welcome)
                        Padding(
                          padding: EdgeInsets.only(
                            top: (viewport.maxHeight * .09).clamp(20.0, 76.0),
                          ),
                          child: Column(
                            children: [
                              const BalnaduAuthLogo(),
                              const SizedBox(height: 16),
                              Text(
                                'Balnadu',
                                style: AppFonts.display(
                                  Get.locale,
                                  base: TextStyle(
                                    fontSize: 24,
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Semantics(
                                header: true,
                                child: Text(
                                  'Jain Stories\nfor Young Minds',
                                  textAlign: TextAlign.center,
                                  style: title,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'Stories, comics and learning journeys\ninspired by Jain values.',
                                textAlign: TextAlign.center,
                                style: muted,
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Obx(
                              () => IconButton(
                                key: const ValueKey('auth_back'),
                                tooltip: 'Back to welcome',
                                onPressed: widget.auth.busy.value
                                    ? null
                                    : () => _show(_EntryPage.welcome),
                                style: IconButton.styleFrom(
                                  foregroundColor: AppColors.inkSoft,
                                  padding: EdgeInsets.zero,
                                ),
                                icon: const Icon(Icons.arrow_back_rounded),
                              ),
                            ),
                            SizedBox(
                              height: (viewport.maxHeight * .045).clamp(
                                20.0,
                                40.0,
                              ),
                            ),
                            Semantics(
                              header: true,
                              child: Text(
                                firstTime ? 'Join\nBalnadu' : 'Welcome\nBack',
                                style: title,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              firstTime
                                  ? 'A parent or guardian account keeps access simple while your child continues using their local profile.'
                                  : "Continue your family's Balnadu journey.",
                              style: muted,
                            ),
                          ],
                        ),
                      if (firstTime)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Column(
                            children: [
                              _Benefit(
                                icon: Icons.verified_user_outlined,
                                title: 'Parent access',
                                description:
                                    'Sign in securely with your Google account.',
                              ),
                              SizedBox(height: 20),
                              _Benefit(
                                icon: Icons.face_rounded,
                                title: 'Child-friendly',
                                description:
                                    'Children continue using their Balnadu profiles.',
                              ),
                              SizedBox(height: 20),
                              _Benefit(
                                icon: Icons.menu_book_outlined,
                                title: 'Offline friendly',
                                description:
                                    'Local reading progress remains on this device.',
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          height: (viewport.maxHeight * .055).clamp(24.0, 50.0),
                        ),
                      Obx(
                        () => Column(
                          children: [
                            if (welcome) ...[
                              _EntryButton(
                                label: 'Begin the journey',
                                filled: true,
                                onPressed: widget.auth.busy.value
                                    ? null
                                    : () => _show(_EntryPage.firstTimeParent),
                              ),
                              const SizedBox(height: 14),
                              _EntryButton(
                                label: 'I already have an account',
                                onPressed: widget.auth.busy.value
                                    ? null
                                    : () => _show(_EntryPage.returningParent),
                              ),
                              const SizedBox(height: 10),
                              TextButton(
                                onPressed: widget.auth.busy.value
                                    ? null
                                    : widget.auth.continueAsGuest,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 48),
                                  foregroundColor: AppColors.inkSoft,
                                ),
                                child: const Text(
                                  'Continue without an account',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ] else ...[
                              if (!firstTime) ...[
                                Text(
                                  'Sign in as a parent or guardian',
                                  style: muted,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 14),
                              ],
                              _EntryButton(
                                label: 'Continue with Google',
                                google: true,
                                loading: widget.auth.busy.value,
                                onPressed: widget.auth.busy.value
                                    ? null
                                    : widget.auth.signInWithGoogle,
                              ),
                              if (firstTime) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'For parents and guardians',
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.inkSoft,
                                  ),
                                ),
                              ],
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: AppColors.glassBorder,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Text('or', style: muted),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: AppColors.glassBorder,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _EntryButton(
                                label: 'Continue without an account',
                                onPressed: widget.auth.busy.value
                                    ? null
                                    : widget.auth.continueAsGuest,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                firstTime
                                    ? 'You can sign in later from Settings.'
                                    : 'Use Balnadu offline and sign in later.',
                                textAlign: TextAlign.center,
                                style: text.bodySmall?.copyWith(
                                  color: AppColors.inkSoft,
                                  height: 1.4,
                                ),
                              ),
                            ],
                            if (widget.auth.error.value != null) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  widget.auth.error.value!,
                                  textAlign: TextAlign.center,
                                  style: text.bodySmall?.copyWith(
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24),
                            Text(
                              'Progress stays on this device.',
                              textAlign: TextAlign.center,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.inkSoft,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Icon(icon, size: 23, color: AppColors.saffronText),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.inkSoft,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _EntryButton extends StatelessWidget {
  const _EntryButton({
    required this.label,
    this.onPressed,
    this.filled = false,
    this.google = false,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  final bool google;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final textColor = filled ? AppColors.palette.onButton : AppColors.ink;
    final style = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: textColor,
    );
    final child = Stack(
      alignment: Alignment.center,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: google ? 30 : 0),
          child: Text(label, style: style, textAlign: TextAlign.center),
        ),
        if (google)
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 20,
              height: 20,
              child: loading
                  ? CircularProgressIndicator(
                      strokeWidth: 2,
                      color: textColor,
                      semanticsLabel: 'Signing in',
                    )
                  : Image.asset(
                      'assets/logo/google_g.png',
                      excludeFromSemantics: true,
                    ),
            ),
          ),
      ],
    );
    final buttonStyle = OutlinedButton.styleFrom(
      backgroundColor: filled
          ? AppColors.palette.buttonFill
          : AppColors.glassFill.withValues(alpha: .12),
      foregroundColor: textColor,
      disabledForegroundColor: textColor.withValues(alpha: .65),
      minimumSize: const Size(double.infinity, 58),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      side: BorderSide(
        color: filled
            ? Colors.transparent
            : AppColors.inkSoft.withValues(alpha: .35),
      ),
    );
    return OutlinedButton(
      onPressed: onPressed,
      style: buttonStyle,
      child: child,
    );
  }
}
