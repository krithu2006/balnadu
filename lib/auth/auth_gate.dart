import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../screens/auth/auth_screen.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Surrounds the existing Navigator so sign-out also discards pushed routes.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth, required this.child});
  final AuthService auth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!auth.resolved.value) {
      return Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BalnaduAuthLogo(),
                const SizedBox(height: 24),
                const Text('Balnadu'),
                const SizedBox(height: 20),
                Semantics(
                  label: 'Opening Balnadu',
                  child: const CircularProgressIndicator(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return auth.canEnter ? child : AuthScreen(auth: auth);
  });
}
