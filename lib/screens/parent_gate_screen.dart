import '../widgets/heritage_surface.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../services/auth_service.dart';
import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import '../widgets/floating_page_header.dart';
import '../widgets/glass.dart';
import '../widgets/spring_press_feedback.dart';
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
    if (_openingDashboard ||
        !mounted ||
        !_parent.canManage ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    _openingDashboard = true;
    _parent.beginDashboardSession();
    if (mounted) Get.off(() => const FamilyDashboardScreen());
  }

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.isCurrentOf(context) == true;
    return Obx(() {
      if (!_parent.credentialsAvailable) {
        return const ParentStorageErrorScreen();
      }
      if (!_parent.pinLockEnabled.value ||
          _parent.dashboardSessionAuthenticated.value) {
        if (currentRoute) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _openDashboard());
        }
        return const Scaffold(body: SizedBox.shrink());
      }
      if (!_parent.isPinSet) {
        return PinSetupScreen(enableLock: true, onFinished: _openDashboard);
      }
      return PinUnlockScreen(onUnlocked: _openDashboard);
    });
  }
}

class PinSetupScreen extends StatefulWidget {
  final bool enableLock;
  final VoidCallback? onFinished;
  final ParentPinRecovery? recovery;

  const PinSetupScreen({
    super.key,
    this.enableLock = false,
    this.onFinished,
    this.recovery,
  });

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  late final _parent = Get.find<ParentService>();
  late final bool Function() _target;
  String _digits = '';
  String? _firstPin;
  String? _message;

  bool get _confirming => _firstPin != null;

  @override
  void initState() {
    super.initState();
    _target = _parent.captureTarget();
  }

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
    final permit = widget.recovery;
    if (!mounted ||
        !_target() ||
        ModalRoute.isCurrentOf(context) != true ||
        _digits.length != 4 ||
        (permit != null && !_parent.isPinRecoveryCurrent(permit))) {
      return;
    }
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
        recovery: widget.recovery,
      ),
    );
    if (completed != true ||
        !mounted ||
        !_target() ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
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

class _PinUnlockScreenState extends State<PinUnlockScreen> {
  late final ParentService _parent = Get.find<ParentService>();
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
    if (_digits.length == 4) unawaited(_verify());
  }

  void _backspace() {
    if (_digits.isEmpty || _verifying) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _verify() async {
    if (!mounted || _verifying) return;
    _verifying = true;
    bool current() => mounted && ModalRoute.isCurrentOf(context) == true;
    if (await _parent.verifyPin(_digits, acceptResult: current)) {
      _verifying = false;
      if (!current()) return;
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
  }

  Future<void> _forgotPin() async {
    if (_verifying) return;
    final reset = await Get.to<bool>(() => const ForgotPinScreen());
    if (reset == true &&
        mounted &&
        _parent.canManage &&
        ModalRoute.isCurrentOf(context) == true) {
      widget.onUnlocked();
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!_parent.credentialsAvailable) return const ParentStorageErrorScreen();
    return _PinKeypadScaffold(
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
        onPressed: _parent.canRecoverPin ? _forgotPin : null,
        child: Text('pin_forgot_link'.tr),
      ),
    );
  });
}

class SecurityQuestionSetupScreen extends StatefulWidget {
  final String pin;
  final bool enableLock;
  final ParentPinRecovery? recovery;

  const SecurityQuestionSetupScreen({
    super.key,
    required this.pin,
    required this.enableLock,
    this.recovery,
  });

  @override
  State<SecurityQuestionSetupScreen> createState() =>
      _SecurityQuestionSetupScreenState();
}

class _SecurityQuestionSetupScreenState
    extends State<SecurityQuestionSetupScreen> {
  late final _parent = Get.find<ParentService>();
  late final bool Function() _target;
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

  @override
  void initState() {
    super.initState();
    _target = _parent.captureTarget();
  }

  Future<void> _save() async {
    if (_saving || !_target() || ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    final question = _isCustom ? _custom.text.trim() : _selected.tr;
    if (question.isEmpty || _answer.text.trim().isEmpty) {
      setState(() => _error = 'pin_recovery_required'.tr);
      return;
    }
    setState(() => _saving = true);
    try {
      await _parent.configurePin(
        pin: widget.pin,
        question: question,
        answer: _answer.text,
        recovery: widget.recovery,
      );
      if (!_target() || !mounted || ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      if (widget.enableLock) await _parent.setPinLockEnabled(true);
      if (_target() && mounted && ModalRoute.isCurrentOf(context) == true) {
        Get.back(result: true);
      }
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
            underlapOnScroll: true,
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
                  enableSuggestions: false,
                  autocorrect: false,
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
  final AuthService? _auth = Get.isRegistered<AuthService>()
      ? Get.find<AuthService>()
      : null;
  final TextEditingController _answer = TextEditingController();
  final TextEditingController _password = TextEditingController();
  late final bool Function() _target;
  Timer? _unlockTimer;
  String? _error;
  bool _verifying = false;

  bool get _signedIn => _auth?.account.value != null;
  bool get _usesPassword => _auth?.account.value?.canChangePassword == true;
  bool get _needsAnswer => _parent.recoveryNeedsDeviceAnswer;
  bool get _locked => _needsAnswer && _parent.recoveryIsLocked;
  bool get _canVerify => _parent.canRecoverPin;

  @override
  void initState() {
    super.initState();
    _target = _parent.captureTarget(includeSession: false);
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
    if (_locked || !_canVerify || _verifying || !_target()) return;
    final signedIn = _signedIn;
    final input = _answer.text;
    final password = _password.text;
    if ((_needsAnswer && input.trim().isEmpty) ||
        (_usesPassword && password.isEmpty)) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _error = null;
      _answer.clear();
      _password.clear();
    });
    ParentPinRecovery? permit;
    try {
      permit = signedIn
          ? await _parent.verifyAccountRecovery(
              password: _usesPassword ? password : null,
              deviceAnswer: _needsAnswer ? input : null,
            )
          : (await _parent.verifyRecoveryAnswerWithLimit(input)).permit;
      if (!mounted || !_target() || ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      if (permit == null) {
        setState(
          () => _error = signedIn
              ? 'pin_account_verify_error'.tr
              : 'pin_recovery_wrong'.tr,
        );
        _scheduleUnlockRefresh();
        return;
      }
      final reset = await Get.to<bool>(
        () => PinSetupScreen(enableLock: true, recovery: permit),
      );
      if (reset == true &&
          mounted &&
          _target() &&
          _parent.canManage &&
          ModalRoute.isCurrentOf(context) == true) {
        Get.back(result: true);
      }
    } finally {
      if (permit != null) _parent.cancelPinRecovery(permit);
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  void dispose() {
    _unlockTimer?.cancel();
    _answer.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Obx(
    () => Scaffold(
      backgroundColor: AppColors.cream,
      body: _PinAtmosphere(
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              PinnedHeaderSliver(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: RoundGlassBackButton(
                      liquidMaterial: true,
                      optical: true,
                      size: 48,
                    ),
                  ),
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 28),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: _PinHeroIcon(icon: Icons.key_rounded, size: 56),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'pin_recovery_reset_title'.tr,
                        style: _pinTitleStyle(),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (_signedIn
                                ? _canVerify
                                      ? 'pin_account_recovery_help'
                                      : 'pin_account_recovery_unavailable'
                                : 'pin_guest_recovery_help')
                            .tr,
                        style: TextStyle(
                          color: AppColors.inkSoft,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_needsAnswer && _canVerify)
                        GlassSurface.overlay(
                          lens: Lens.menu,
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
                      if (_needsAnswer && _canVerify) ...[
                        const SizedBox(height: 12),
                        TextField(
                          key: const ValueKey('forgot_pin_answer'),
                          controller: _answer,
                          obscureText: true,
                          enableSuggestions: false,
                          autocorrect: false,
                          enabled: !_locked && _canVerify && !_verifying,
                          onSubmitted: (_) => _verify(),
                          decoration: _glassInput('pin_answer_hint'.tr),
                        ),
                      ],
                      if (_usesPassword && _canVerify) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _password,
                          obscureText: true,
                          enableSuggestions: false,
                          autocorrect: false,
                          enabled: !_locked && !_verifying,
                          onSubmitted: (_) => _verify(),
                          decoration: _glassInput('pin_account_password'.tr),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: AppColors.clay,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (_needsAnswer && _canVerify)
                        Text(
                          _locked
                              ? 'pin_soft_lockout'.tr
                              : 'pin_attempts_left'.trParams({
                                  'count': '${_parent.recoveryAttemptsLeft}',
                                }),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.inkFaint,
                            fontSize: 12,
                          ),
                        ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        key: const ValueKey('verify_recovery_button'),
                        onPressed: _locked || !_canVerify || _verifying
                            ? null
                            : _verify,
                        child: Text(
                          _signedIn && !_usesPassword
                              ? 'pin_verify_google'.tr
                              : 'pin_verify'.tr,
                        ),
                      ),
                    ],
                  ),
                ),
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
        child: CallbackShortcuts(
          bindings: enabled
              ? {
                  for (var digit = 0; digit < 10; digit++) ...{
                    SingleActivator(_numberKeys[digit]): () => onDigit(digit),
                    SingleActivator(_numberPadKeys[digit]): () =>
                        onDigit(digit),
                  },
                  const SingleActivator(LogicalKeyboardKey.backspace):
                      onBackspace,
                  const SingleActivator(LogicalKeyboardKey.delete): onBackspace,
                }
              : const {},
          child: Focus(
            autofocus: true,
            child: CustomScrollView(
              slivers: [
                PinnedHeaderSliver(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: RoundGlassBackButton(
                        liquidMaterial: true,
                        optical: true,
                        size: 48,
                        icon: closeInsteadOfBack
                            ? Icons.close_rounded
                            : Icons.arrow_back_rounded,
                      ),
                    ),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                    child: Column(
                      children: [
                        const SizedBox(height: 28),
                        _PinHeroIcon(icon: icon),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: _pinTitleStyle(),
                        ),
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.inkSoft,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        _PinDots(filled: digits),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 34),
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
                        if (footer != null) ...[
                          const SizedBox(height: 8),
                          footer!,
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  static const _numberKeys = [
    LogicalKeyboardKey.digit0,
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];
  static const _numberPadKeys = [
    LogicalKeyboardKey.numpad0,
    LogicalKeyboardKey.numpad1,
    LogicalKeyboardKey.numpad2,
    LogicalKeyboardKey.numpad3,
    LogicalKeyboardKey.numpad4,
    LogicalKeyboardKey.numpad5,
    LogicalKeyboardKey.numpad6,
    LogicalKeyboardKey.numpad7,
    LogicalKeyboardKey.numpad8,
    LogicalKeyboardKey.numpad9,
  ];
}

class _NumericKeypad extends StatelessWidget {
  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;

  const _NumericKeypad({required this.onDigit, required this.onBackspace});

  @override
  Widget build(BuildContext context) {
    const rows = [
      [1, 2, 3],
      [4, 5, 6],
      [7, 8, 9],
      [null, 0, -1],
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: Column(
        children: [
          for (final row in rows) ...[
            if (row != rows.first) const SizedBox(height: 10),
            SizedBox(
              height: 62,
              child: Row(
                children: [
                  for (var index = 0; index < row.length; index++) ...[
                    if (index != 0) const SizedBox(width: 18),
                    Expanded(child: _key(context, row[index])),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _key(BuildContext context, int? key) {
    if (key == null) return const SizedBox.shrink();
    return Semantics(
      label: key == -1 ? 'pin_backspace'.tr : null,
      button: true,
      child: SpringPressFeedback.builder(
        enabled: !MediaQuery.accessibleNavigationOf(context),
        builder: (context, states) => InkWell(
          key: ValueKey(key == -1 ? 'pin_backspace' : 'pin_key_$key'),
          statesController: states,
          customBorder: const CircleBorder(),
          onTap: key == -1 ? onBackspace : () => onDigit(key),
          child: GlassSurface.overlay(
            lens: Lens.button,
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
        ),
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
    lens: Lens.button,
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
      lens: Lens.button,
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
    lens: Lens.menu,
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
      const Positioned.fill(child: HeritageSurface(strength: .55)),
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
              const RoundGlassBackButton(liquidMaterial: true, optical: true),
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
