import '../services/auth_copy.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../screens/auth/auth_screen.dart';
import '../services/auth_service.dart';
import '../services/cloud_sync_service.dart';
import '../theme/app_theme.dart';

/// Surrounds the existing Navigator so sign-out also discards pushed routes.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth, required this.child});
  final AuthService auth;
  final Widget child;

  @override
  Widget build(BuildContext context) => Obx(() {
    if (!auth.resolved.value ||
        (Get.isRegistered<CloudSyncService>() &&
            !Get.find<CloudSyncService>().contextReady.value)) {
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
                  label: authText('auth_opening'),
                  child: const CircularProgressIndicator(),
                ),
                if (Get.isRegistered<CloudSyncService>() &&
                    Get.find<CloudSyncService>().message.value != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    authMessage(Get.find<CloudSyncService>().message.value!),
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    onPressed: Get.find<CloudSyncService>().reviewConflict,
                    child: Text(authText('auth_try_again')),
                  ),
                ],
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
