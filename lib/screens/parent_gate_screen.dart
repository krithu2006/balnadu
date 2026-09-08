import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../services/parent_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';
import 'family_dashboard_screen.dart';

/// PIN gate in front of the Family Dashboard. Sets the PIN on first entry,
/// verifies it afterwards.
class ParentGateScreen extends StatefulWidget {
  const ParentGateScreen({super.key});

  @override
  State<ParentGateScreen> createState() => _ParentGateScreenState();
}

class _ParentGateScreenState extends State<ParentGateScreen> {
  final ParentService _parent = Get.find<ParentService>();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  String? _error;
  late final bool _isSettingUp = !_parent.isPinSet;

  @override
  void initState() {
    super.initState();
    // Parent Controls are only gated after the parent explicitly enables the
    // in-dashboard PIN Lock control.
    if (!_parent.pinLockEnabled.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _enterDashboard();
      });
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinController.text.trim();

    if (_isSettingUp) {
      if (pin.length != 4) {
        setState(() => _error = 'pin_error_length'.tr);
        return;
      }
      if (_confirmController.text.trim() != pin) {
        setState(() => _error = 'pin_error_mismatch'.tr);
        return;
      }
      await _parent.setPin(pin);
      _enterDashboard();
      return;
    }

    if (!_parent.verifyPin(pin)) {
      setState(() {
        _error = 'pin_error_wrong'.tr;
        _pinController.clear();
      });
      return;
    }
    _enterDashboard();
  }

  void _enterDashboard() => Get.off(() => const FamilyDashboardScreen());

  Future<void> _forgotPin() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.creamCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('pin_forgot_title'.tr),
        content: Text('pin_forgot_message'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.clay),
            onPressed: () => Get.back(result: true),
            child: Text('pin_forgot_confirm'.tr),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final finalConfirmation = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: AppColors.creamCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('pin_forgot_final_title'.tr),
        content: Text('pin_forgot_final_message'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.clay),
            onPressed: () => Get.back(result: true),
            child: Text('pin_forgot_confirm'.tr),
          ),
        ],
      ),
    );
    if (finalConfirmation != true) return;

    await _parent.resetPinLock();
    if (!mounted) return;
    _enterDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: glassAppBar(title: Text('parent_zone'.tr)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.maroon.withValues(alpha: 0.10),
                ),
                child: Icon(
                  Icons.lock_person_rounded,
                  size: 46,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _isSettingUp ? 'pin_setup_title'.tr : 'pin_enter_title'.tr,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                _isSettingUp
                    ? 'pin_setup_subtitle'.tr
                    : 'pin_enter_subtitle'.tr,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
              ),
              const SizedBox(height: 26),
              _PinField(
                controller: _pinController,
                label: _isSettingUp ? 'pin_new_label'.tr : 'pin_label'.tr,
                autofocus: true,
                onSubmitted: _isSettingUp ? null : (_) => _submit(),
              ),
              if (_isSettingUp) ...[
                const SizedBox(height: 14),
                _PinField(
                  controller: _confirmController,
                  label: 'pin_confirm_label'.tr,
                  onSubmitted: (_) => _submit(),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.clay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  child: Text(
                    _isSettingUp ? 'pin_set_button'.tr : 'pin_unlock_button'.tr,
                  ),
                ),
              ),
              if (!_isSettingUp) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _forgotPin,
                  child: Text('pin_forgot_link'.tr),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PinField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  const _PinField({
    required this.controller,
    required this.label,
    this.autofocus = false,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: true,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 4,
      onSubmitted: onSubmitted,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        letterSpacing: 18,
        fontWeight: FontWeight.w800,
      ),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        filled: true,
        fillColor: AppColors.creamCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: AppColors.saffron.withValues(alpha: 0.5),
          ),
        ),
      ),
    );
  }
}
