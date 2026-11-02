import '../../services/auth_copy.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import 'auth_feedback_banner.dart';
import 'auth_gateway.dart';
import '../spring_press_feedback.dart';

class AuthHeading extends StatelessWidget {
  const AuthHeading(this.text, {super.key, this.centered = false});
  final String text;
  final bool centered;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      if (AuthGatewayScope.of(context)) {
        final base = TextStyle(
          fontSize: centered ? 34 : 32,
          height: 1.18,
          fontWeight: FontWeight.w400,
          color: Theme.of(context).colorScheme.onSurface,
        );
        return Semantics(
          header: true,
          child: Text(
            text,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: Get.locale == null || Get.locale?.languageCode == 'en'
                ? GoogleFonts.lora(textStyle: base)
                : AppFonts.body(Get.locale, base: base),
          ),
        );
      }
      var size = bounds.maxWidth < 330 ? 42.0 : 48.0;
      if (centered) {
        size =
            (bounds.maxWidth / 8.3 / MediaQuery.textScalerOf(context).scale(1))
                .clamp(20.0, 42.0);
      }
      TextStyle style() => AppFonts.quote(
        Get.locale,
        base: TextStyle(
          fontSize: size,
          height: 1.12,
          fontWeight: FontWeight.w400,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ).copyWith(fontStyle: FontStyle.normal);
      while (size > 20) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style()),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: bounds.maxWidth);
        final lines = painter.computeLineMetrics().length;
        painter.dispose();
        if (lines <= 2) break;
        size -= 1;
      }
      return Semantics(
        header: true,
        child: Text(
          text,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: style(),
        ),
      );
    },
  );
}

class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
    this.filled = true,
    this.google = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading, filled, google;
  @override
  Widget build(BuildContext context) {
    if (AuthGatewayScope.of(context)) {
      return _GatewayButton(
        label: label,
        onPressed: onPressed,
        loading: loading,
        filled: filled,
        google: google,
      );
    }
    final colors = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final ink = filled ? colors.onPrimary : colors.onSurface;
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: filled
            ? colors.primary
            : colors.surface.withValues(alpha: light ? .12 : .45),
        foregroundColor: ink,
        disabledForegroundColor: ink.withValues(alpha: .6),
        overlayColor: light ? ink.withValues(alpha: .12) : null,
        minimumSize: const Size(double.infinity, 58),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
        animationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        side: BorderSide(
          color: filled
              ? Colors.transparent
              : colors.onSurface.withValues(alpha: light ? .18 : .16),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (filled || loading || google) ...[
            SizedBox(
              width: 20,
              height: 20,
              child: loading
                  ? CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ink,
                      semanticsLabel: authText('auth_wait'),
                    )
                  : google
                  ? Image.asset(
                      'assets/logo/google_g.png',
                      excludeFromSemantics: true,
                    )
                  : null,
            ),
            const SizedBox(width: 12),
          ],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
          if (filled) const SizedBox(width: 32),
        ],
      ),
    );
    if (!light || filled) return button;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: button,
      ),
    );
  }
}

class AuthTextField extends StatefulWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.validator,
    this.password = false,
    this.enabled = true,
    this.autofocus = false,
    this.focusNode,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });
  final String label, hint;
  final IconData icon;
  final TextEditingController controller;
  final String? Function(String?) validator;
  final bool password, enabled, autofocus;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  late final FocusNode focus = widget.focusNode ?? FocusNode();
  bool obscured = true;
  @override
  void initState() {
    super.initState();
    focus.addListener(_focusChanged);
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    focus.removeListener(_focusChanged);
    if (widget.focusNode == null) focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = Theme.of(context).brightness == Brightness.light;
    final gateway = AuthGatewayScope.of(context);
    final contrast = gateway && MediaQuery.highContrastOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: widget.label),
              TextSpan(
                text: ' *',
                style: TextStyle(color: colors.secondary),
              ),
            ],
          ),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: gateway ? 13 : 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: gateway ? 6 : 8),
        AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(gateway ? 18 : 19),
            border: Border.all(
              color: contrast
                  ? colors.onSurface.withValues(alpha: .65)
                  : focus.hasFocus
                  ? colors.secondary
                  : colors.onSurface.withValues(
                      alpha: gateway
                          ? (light ? .14 : .17)
                          : (light ? .18 : .12),
                    ),
              width: gateway && !contrast ? .75 : 1,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.surface.withValues(
                  alpha: contrast
                      ? 1
                      : gateway
                      ? (light ? .14 : .12)
                      : (light ? .16 : .9),
                ),
                colors.surface.withValues(
                  alpha: contrast
                      ? 1
                      : gateway
                      ? (light ? .05 : .045)
                      : (light ? .08 : .62),
                ),
              ],
            ),
            boxShadow: light || gateway
                ? const []
                : const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: _FieldBackdrop(
              gateway: gateway,
              light: light,
              child: TextFormField(
                controller: widget.controller,
                focusNode: focus,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                validator: widget.validator,
                errorBuilder: (context, message) => Semantics(
                  liveRegion: true,
                  child: Text(
                    authMessage(message),
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                obscureText: widget.password && obscured,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                autofillHints: widget.autofillHints,
                autocorrect: false,
                enableSuggestions:
                    !widget.password &&
                    widget.keyboardType != TextInputType.emailAddress,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                onFieldSubmitted: (_) => widget.onSubmitted?.call(),
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontSize: 16),
                scrollPadding: const EdgeInsets.only(top: 24, bottom: 96),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: TextStyle(color: colors.onSurfaceVariant),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: gateway ? 13 : 19,
                  ),
                  errorMaxLines: 3,
                  prefixIcon: Icon(
                    widget.icon,
                    size: 22,
                    color: colors.onSurfaceVariant,
                  ),
                  suffixIcon: widget.password
                      ? IconButton(
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          tooltip: authText(
                            obscured
                                ? 'auth_show_password'
                                : 'auth_hide_password',
                            {'field': widget.label.toLowerCase()},
                          ),
                          onPressed: widget.enabled
                              ? () => setState(() => obscured = !obscured)
                              : null,
                          icon: Icon(
                            obscured
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 22,
                            color: colors.onSurfaceVariant,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class AuthError extends StatelessWidget {
  const AuthError(this.message, {super.key, this.onRetry});
  final String? message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => AuthFeedbackBanner(
    message: message,
    title: authText('auth_signin_error_title'),
    onRetry: onRetry,
  );
}

class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(
      vertical: AuthGatewayScope.of(context) ? 14 : 24,
    ),
    child: Row(
      children: [
        const Expanded(child: Divider()),
        Expanded(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              authText('auth_divider'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    ),
  );
}

class _FieldBackdrop extends StatelessWidget {
  const _FieldBackdrop({
    required this.gateway,
    required this.light,
    required this.child,
  });
  final bool gateway, light;
  final Widget child;
  @override
  Widget build(BuildContext context) => gateway
      ? child
      : BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: light ? 18 : 6,
            sigmaY: light ? 18 : 6,
          ),
          child: child,
        );
}

class _GatewayButton extends StatelessWidget {
  const _GatewayButton({
    required this.label,
    required this.onPressed,
    required this.loading,
    required this.filled,
    required this.google,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading, filled, google;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ink = filled ? colors.onPrimary : colors.onSurface;
    return SpringPressFeedback.builder(
      enabled: onPressed != null,
      loading: loading,
      builder: (context, states) => OutlinedButton(
        statesController: states,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: filled
              ? colors.primary
              : colors.onSurface.withValues(alpha: .035),
          foregroundColor: ink,
          disabledForegroundColor: ink.withValues(alpha: .65),
          minimumSize: const Size(double.infinity, 54),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          side: BorderSide(
            color: filled
                ? Colors.transparent
                : colors.onSurface.withValues(alpha: .22),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading || google) ...[
              SizedBox(
                width: 20,
                height: 20,
                child: loading
                    ? CircularProgressIndicator(
                        strokeWidth: 2,
                        color: ink,
                        semanticsLabel: authText('auth_wait'),
                      )
                    : Image.asset(
                        'assets/logo/google_g.png',
                        excludeFromSemantics: true,
                      ),
              ),
              const SizedBox(width: 12),
            ],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
            if (filled && !loading) ...[
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward_rounded, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}
