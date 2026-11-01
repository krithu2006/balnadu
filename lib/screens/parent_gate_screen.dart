import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/glass.dart';
import 'family_dashboard_screen.dart';

class ParentGateScreen extends StatefulWidget {
  const ParentGateScreen({super.key});

  @override
  State<ParentGateScreen> createState() => _ParentGateScreenState();
}

class _ParentGateScreenState extends State<ParentGateScreen> {
  late final ParentService _parent = Get.find<ParentService>();

  bool _openingDashboard = false;

  void _openDashboard() {
    if (_openingDashboard || !mounted || !_parent.credentialsAvailable) return;
    _openingDashboard = true;
    _parent.beginDashboardSession();
    if (mounted) Get.off(() => const FamilyDashboardScreen());
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!_parent.credentialsAvailable) return const ParentStorageErrorScreen();
    if (!_parent.pinLockEnabled.value ||
        _parent.dashboardSessionAuthenticated.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openDashboard());
      return const Scaffold(body: SizedBox.shrink());
    }
    if (!_parent.isPinSet) {
      return PinSetupScreen(enableLock: true, onFinished: _openDashboard);
    }
    return PinUnlockScreen(onUnlocked: _openDashboard);
  });
}

class PinSetupScreen extends StatefulWidget {
  final bool enableLock;
  final VoidCallback? onFinished;

  const PinSetupScreen({super.key, this.enableLock = false, this.onFinished});

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  String _digits = '';
  String? _firstPin;
  String? _message;

  bool get _confirming => _firstPin != null;

  void _press(int digit) {
    if (_digits.length >= 4) return;
    setState(() {
      _digits += '$digit';
      _message = null;
    });
    if (_digits.length == 4) {
      Future<void>.delayed(const Duration(milliseconds: 150), _completeEntry);
    }
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _completeEntry() async {
    if (!mounted || _digits.length != 4) return;
    if (!_confirming) {
      setState(() {
        _firstPin = _digits;
        _digits = '';
      });
      return;
    }
    if (_digits != _firstPin) {
      setState(() {
        _digits = '';
        _message = 'pin_error_mismatch'.tr;
      });
      return;
    }
    final completed = await Get.to<bool>(
      () => SecurityQuestionSetupScreen(
        pin: _digits,
        enableLock: widget.enableLock,
      ),
    );
    if (completed != true || !mounted) return;
    if (widget.onFinished != null) {
      widget.onFinished!();
    } else {
      Get.back(result: true);
    }
  }

  @override
  Widget build(BuildContext context) => _PinKeypadScaffold(
    closeInsteadOfBack: false,
    icon: Icons.lock_rounded,
    title: _confirming ? 'pin_confirm_title'.tr : 'pin_setup_title'.tr,
    subtitle: _confirming ? 'pin_confirm_subtitle'.tr : 'pin_setup_subtitle'.tr,
    digits: _digits.length,
    message: _message,
    onDigit: _press,
    onBackspace: _backspace,
  );
}

class PinUnlockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;

  const PinUnlockScreen({super.key, required this.onUnlocked});

  @override
  State<PinUnlockScreen> createState() => _PinUnlockScreenState();
}

class _PinUnlockScreenState extends State<PinUnlockScreen>
    with SingleTickerProviderStateMixin {
  late final ParentService _parent = Get.find<ParentService>();
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  String _digits = '';
  String? _message;
  Timer? _cooldownTimer;
  bool _verifying = false;
  bool _wasLocked = false;

  @override
  void initState() {
    super.initState();
    _wasLocked = _parent.pinIsLocked;
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final locked = _parent.pinIsLocked;
      if (locked || _wasLocked) {
        setState(() {
          _wasLocked = locked;
          if (!locked) _message = null;
        });
      }
    });
  }

  void _press(int digit) {
    if (_verifying ||
        _parent.pinIsLocked ||
        !_parent.credentialsAvailable ||
        _digits.length >= 4) {
      return;
    }
    setState(() {
      _digits += '$digit';
      _message = null;
    });
    if (_digits.length == 4) {
      Future<void>.delayed(const Duration(milliseconds: 130), _verify);
    }
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _verify() async {
    if (!mounted || _verifying) return;
    _verifying = true;
    if (await _parent.verifyPin(_digits)) {
      _verifying = false;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      widget.onUnlocked();
      return;
    }
    _verifying = false;
    if (!mounted) return;
    setState(() {
      _digits = '';
      _message = 'pin_error_wrong'.tr;
      _wasLocked = _parent.pinIsLocked;
    });
    _shake.forward(from: 0);
  }

  Future<void> _forgotPin() async {
    if (_verifying) return;
    final reset = await Get.to<bool>(() => const ForgotPinScreen());
    if (reset == true && mounted) widget.onUnlocked();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!_parent.credentialsAvailable) return const ParentStorageErrorScreen();
    final offset = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -9), weight: 15),
      TweenSequenceItem(tween: Tween(begin: -9, end: 8), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 8, end: -6), weight: 20),
      TweenSequenceItem(tween: Tween(begin: -6, end: 5), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 5, end: 0), weight: 25),
    ]).animate(CurvedAnimation(parent: _shake, curve: Curves.easeOut));
    return AnimatedBuilder(
      animation: offset,
      builder: (context, child) =>
          Transform.translate(offset: Offset(offset.value, 0), child: child),
      child: _PinKeypadScaffold(
        closeInsteadOfBack: true,
        icon: Icons.shield_outlined,
        title: 'pin_enter_title'.tr,
        subtitle: 'pin_enter_subtitle'.tr,
        digits: _digits.length,
        message: _parent.pinIsLocked
            ? 'pin_cooldown'.trParams({
                'seconds': '${_parent.pinLockoutRemaining.inSeconds}',
              })
            : _message,
        onDigit: _press,
        onBackspace: _backspace,
        enabled: !_verifying && !_parent.pinIsLocked,
        footer: TextButton(
          key: const ValueKey('forgot_pin_button'),
          onPressed: _parent.hasRecoveryQuestion ? _forgotPin : null,
          child: Text('pin_forgot_link'.tr),
        ),
      ),
    );
  });
}

class SecurityQuestionSetupScreen extends StatefulWidget {
  final String pin;
  final bool enableLock;

  const SecurityQuestionSetupScreen({
    super.key,
    required this.pin,
    required this.enableLock,
  });

  @override
  State<SecurityQuestionSetupScreen> createState() =>
      _SecurityQuestionSetupScreenState();
}

class _SecurityQuestionSetupScreenState
    extends State<SecurityQuestionSetupScreen> {
  static const _questionKeys = [
    'pin_question_pet',
    'pin_question_city',
    'pin_question_maiden',
    'pin_question_custom',
  ];
  final TextEditingController _answer = TextEditingController();
  final TextEditingController _custom = TextEditingController();
  String _selected = _questionKeys.first;
  String? _error;
  bool _saving = false;

  bool get _isCustom => _selected == 'pin_question_custom';

  Future<void> _save() async {
    if (_saving) return;
    final question = _isCustom ? _custom.text.trim() : _selected.tr;
    if (question.isEmpty || _answer.text.trim().isEmpty) {
      setState(() => _error = 'pin_recovery_required'.tr);
      return;
    }
    setState(() => _saving = true);
    try {
      final parent = Get.find<ParentService>();
      await parent.configurePin(
        pin: widget.pin,
        question: question,
        answer: _answer.text,
      );
      if (widget.enableLock) await parent.setPinLockEnabled(true);
      if (mounted) Get.back(result: true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'pin_secure_save_failed'.tr;
        });
      }
    }
  }

  @override
  void dispose() {
    _answer.dispose();
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.cream,
    body: _PinAtmosphere(
      child: SafeArea(
        child: FloatingPageOverlay(
          header: FloatingPageHeader(
            title: 'pin_recovery_setup_title'.tr,
            backKey: const ValueKey('recovery_setup_back_button'),
            titleKey: const ValueKey('recovery_setup_header_title'),
          ),
          collapseOnScroll: true,
          child: FloatingPageScrollView(
            key: const ValueKey('recovery_setup_scroll'),
            padding: EdgeInsets.fromLTRB(
              24,
              FloatingPageOverlay.bodyTopPadding,
              24,
              28,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _PinHeroIcon(icon: Icons.key_rounded, size: 56),
                    _GlassPill(label: 'pin_step_two'.tr),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'pin_recovery_setup_subtitle'.tr,
                  style: TextStyle(color: AppColors.inkSoft, height: 1.45),
                ),
                const SizedBox(height: 20),
                for (final key in _questionKeys) ...[
                  _QuestionChoice(
                    label: key.tr,
                    selected: _selected == key,
                    onTap: () => setState(() => _selected = key),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_isCustom) ...[
                  TextField(
                    key: const ValueKey('recovery_custom_question'),
                    controller: _custom,
                    decoration: _glassInput('pin_custom_question_hint'.tr),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  'pin_your_answer'.tr.toUpperCase(),
                  style: _goldLabelStyle(),
                ),
                const SizedBox(height: 7),
                TextField(
                  key: const ValueKey('recovery_answer_field'),
                  controller: _answer,
                  obscureText: true,
                  onSubmitted: (_) => _save(),
                  decoration: _glassInput('pin_answer_hint'.tr),
                ),
                const SizedBox(height: 8),
                Text(
                  'pin_answer_device_only'.tr,
                  style: TextStyle(color: AppColors.inkFaint, fontSize: 11),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: TextStyle(color: AppColors.clay)),
                ],
                const SizedBox(height: 28),
                ElevatedButton(
                  key: const ValueKey('save_recovery_button'),
                  onPressed: _saving ? null : _save,
                  child: Text('pin_save_finish'.tr),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  late final ParentService _parent = Get.find<ParentService>();
  final TextEditingController _answer = TextEditingController();
  Timer? _unlockTimer;
  String? _error;

  bool get _locked => _parent.recoveryIsLocked;

  @override
  void initState() {
    super.initState();
    _scheduleUnlockRefresh();
  }

  void _scheduleUnlockRefresh() {
    _unlockTimer?.cancel();
    if (!_parent.recoveryIsLocked) return;
    _unlockTimer = Timer(_parent.recoveryLockoutRemaining, () {
      if (!mounted) return;
      setState(() => _error = null);
    });
  }

  Future<void> _verify() async {
    if (_locked) return;
    final result = _parent.verifyRecoveryAnswerWithLimit(_answer.text);
    if (result != RecoveryVerification.verified) {
      setState(() {
        _answer.clear();
        _error = 'pin_recovery_wrong'.tr;
      });
      _scheduleUnlockRefresh();
      return;
    }
    final reset = await Get.to<bool>(
      () => const PinSetupScreen(enableLock: true),
    );
    if (reset == true && mounted) Get.back(result: true);
  }

  @override
  void dispose() {
    _unlockTimer?.cancel();
    _answer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.cream,
    body: _PinAtmosphere(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: RoundGlassBackButton(size: 44),
              ),
              const SizedBox(height: 28),
              const Align(
                alignment: Alignment.centerLeft,
                child: _PinHeroIcon(icon: Icons.key_rounded, size: 56),
              ),
              const SizedBox(height: 16),
              Text('pin_recovery_reset_title'.tr, style: _pinTitleStyle()),
              const SizedBox(height: 6),
              Text(
                'pin_recovery_reset_subtitle'.tr,
                style: TextStyle(color: AppColors.inkSoft, height: 1.45),
              ),
              const SizedBox(height: 24),
              GlassSurface.overlay(
                borderRadius: BorderRadius.circular(20),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'pin_your_question'.tr.toUpperCase(),
                      style: _goldLabelStyle(),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _parent.recoveryQuestion.value,
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('forgot_pin_answer'),
                controller: _answer,
                obscureText: true,
                enabled: !_locked,
                onSubmitted: (_) => _verify(),
                decoration: _glassInput('pin_answer_hint'.tr),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    color: AppColors.clay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const Spacer(),
              Text(
                _locked
                    ? 'pin_soft_lockout'.tr
                    : 'pin_attempts_left'.trParams({
                        'count': '${_parent.recoveryAttemptsLeft}',
                      }),
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.inkFaint, fontSize: 12),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                key: const ValueKey('verify_recovery_button'),
                onPressed: _locked ? null : _verify,
                child: Text('pin_verify'.tr),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PinKeypadScaffold extends StatelessWidget {
  final bool closeInsteadOfBack;
  final IconData icon;
  final String title;
  final String subtitle;
  final int digits;
  final String? message;
  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final Widget? footer;
  final bool enabled;

  const _PinKeypadScaffold({
    required this.closeInsteadOfBack,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.digits,
    required this.message,
    required this.onDigit,
    required this.onBackspace,
    this.footer,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.cream,
    body: _PinAtmosphere(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 22),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: RoundGlassBackButton(
                  size: 44,
                  icon: closeInsteadOfBack
                      ? Icons.close_rounded
                      : Icons.arrow_back_rounded,
                ),
              ),
              const SizedBox(height: 28),
              _PinHeroIcon(icon: icon),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: _pinTitleStyle()),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.inkSoft, height: 1.45),
                ),
              ),
              const SizedBox(height: 28),
              _PinDots(filled: digits),
              SizedBox(
                height: 34,
                child: Center(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      message ?? '',
                      semanticsLabel: message,
                      style: TextStyle(
                        color: AppColors.goldText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const Spacer(),
              IgnorePointer(
                ignoring: !enabled,
                child: ExcludeSemantics(
                  excluding: !enabled,
                  child: ExcludeFocus(
                    excluding: !enabled,
                    child: _NumericKeypad(
                      onDigit: onDigit,
                      onBackspace: onBackspace,
                    ),
                  ),
                ),
              ),
              if (footer != null) ...[const SizedBox(height: 8), footer!],
            ],
          ),
        ),
      ),
    ),
  );
}

class _NumericKeypad extends StatelessWidget {
  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;

  const _NumericKeypad({required this.onDigit, required this.onBackspace});

  @override
  Widget build(BuildContext context) {
    final keys = <int?>[1, 2, 3, 4, 5, 6, 7, 8, 9, null, 0, -1];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisExtent: 62,
          mainAxisSpacing: 10,
          crossAxisSpacing: 18,
        ),
        itemCount: keys.length,
        itemBuilder: (context, index) {
          final key = keys[index];
          if (key == null) return const SizedBox.shrink();
          return InkWell(
            key: ValueKey(key == -1 ? 'pin_backspace' : 'pin_key_$key'),
            customBorder: const CircleBorder(),
            onTap: key == -1 ? onBackspace : () => onDigit(key),
            child: GlassSurface.overlay(
              borderRadius: BorderRadius.circular(31),
              padding: EdgeInsets.zero,
              child: Center(
                child: key == -1
                    ? Icon(
                        Icons.backspace_outlined,
                        color: AppColors.inkSoft,
                        size: 20,
                      )
                    : Text(
                        '$key',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PinDots extends StatelessWidget {
  final int filled;
  const _PinDots({required this.filled});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < 4; i++) ...[
        AnimatedContainer(
          key: ValueKey('pin_dot_$i'),
          duration: const Duration(milliseconds: 180),
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < filled ? AppColors.goldText : Colors.transparent,
            border: Border.all(
              color: i < filled ? AppColors.goldText : AppColors.inkFaint,
            ),
            boxShadow: i < filled
                ? [
                    BoxShadow(
                      color: AppColors.gold.withValues(alpha: .65),
                      blurRadius: 12,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
        ),
        if (i != 3) const SizedBox(width: 16),
      ],
    ],
  );
}

class _PinHeroIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  const _PinHeroIcon({required this.icon, this.size = 64});

  @override
  Widget build(BuildContext context) => GlassSurface.overlay(
    borderRadius: BorderRadius.circular(size * .36),
    padding: EdgeInsets.zero,
    child: SizedBox.square(
      dimension: size,
      child: Icon(icon, color: AppColors.goldText, size: size * .42),
    ),
  );
}

class _QuestionChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _QuestionChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: onTap,
    child: GlassSurface.overlay(
      borderRadius: BorderRadius.circular(18),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: Border.all(
        color: selected
            ? AppColors.goldText
            : AppColors.inkFaint.withValues(alpha: .5),
      ),
      child: Row(
        children: [
          Icon(
            selected ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: selected ? AppColors.goldText : AppColors.inkFaint,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label, style: TextStyle(color: AppColors.ink)),
          ),
        ],
      ),
    ),
  );
}

class _GlassPill extends StatelessWidget {
  final String label;
  const _GlassPill({required this.label});

  @override
  Widget build(BuildContext context) => GlassSurface.chrome(
    borderRadius: BorderRadius.circular(99),
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
    child: Text(
      label,
      style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
    ),
  );
}

class _PinAtmosphere extends StatelessWidget {
  final Widget child;
  const _PinAtmosphere({required this.child});

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ColoredBox(color: AppColors.cream),
      Positioned(
        top: -100,
        left: -80,
        child: _Bloom(color: AppColors.gold, size: 310),
      ),
      Positioned(
        bottom: 40,
        right: -120,
        child: _Bloom(color: AppColors.clay, size: 330),
      ),
      Positioned(
        bottom: -130,
        left: -80,
        child: _Bloom(color: AppColors.maroon, size: 300),
      ),
      child,
    ],
  );
}

class _Bloom extends StatelessWidget {
  final Color color;
  final double size;
  const _Bloom({required this.color, required this.size});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: .22), Colors.transparent],
        ),
      ),
    ),
  );
}

TextStyle _pinTitleStyle() => AppFonts.display(
  Get.locale,
  base: TextStyle(
    color: AppColors.ink,
    fontSize: 24,
    fontWeight: FontWeight.w800,
  ),
);

TextStyle _goldLabelStyle() => TextStyle(
  color: AppColors.goldText,
  fontSize: 10,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.2,
);

InputDecoration _glassInput(String hint) => InputDecoration(
  hintText: hint,
  filled: true,
  fillColor: AppColors.glassFillStrong,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: AppColors.glassBorder),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: AppColors.glassBorder),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: AppColors.goldText, width: 1.4),
  ),
);

/// Unknown credentials never offer first-time setup.
class ParentStorageErrorScreen extends StatelessWidget {
  const ParentStorageErrorScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.cream,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const RoundGlassBackButton(),
              Semantics(
                liveRegion: true,
                child: Text(
                  'pin_storage_unavailable'.tr,
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton(
                onPressed: () => Get.find<ParentService>().retryCredentials(),
                child: Text('pin_storage_retry'.tr),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
