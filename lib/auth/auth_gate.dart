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
    if (auth.canEnter) return child;

    // GetMaterialApp.builder places this gate above the app Navigator. When
    // signed out, that Navigator is unmounted, so auth needs its own route for
    // tooltips, text selection and password-reset dialogs to find an Overlay.
    // AuthScreen still switches its three pages internally on this one route.
    return Navigator(
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/auth'),
        builder: (_) => AuthScreen(auth: auth),
      ),
    );
  });
}
