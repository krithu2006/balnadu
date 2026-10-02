import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../services/cloud_sync_service.dart';
import '../../theme/app_theme.dart';
import '../glass.dart';

/// Lives beside the authorized navigator; never alters authentication routing.
class CloudSyncConflictPresenter extends StatefulWidget {
  const CloudSyncConflictPresenter({super.key});
  @override
  State<CloudSyncConflictPresenter> createState() => _ConflictPresenterState();
}

class _ConflictPresenterState extends State<CloudSyncConflictPresenter> {
  late final CloudSyncService sync;
  Worker? worker;
  DialogRoute<void>? route;
  NavigatorState? navigator;

  @override
  void initState() {
    super.initState();
    sync = Get.find<CloudSyncService>();
    worker = ever(sync.conflict, (_) => _update());
    _update();
  }

  void _update() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final choice = sync.conflict.value;
      if (choice == null) {
        _dismiss();
        return;
      }
      if (route != null) return;
      final overlayContext = Get.overlayContext;
      if (overlayContext == null) return;
      navigator = Navigator.of(overlayContext, rootNavigator: true);
      route = DialogRoute<void>(
        context: overlayContext,
        barrierDismissible: false,
        builder: (_) => CloudSyncConflictDialog(
          foreignOwner: choice.foreignOwner,
          useAccount: () {
            _dismiss();
            unawaited(sync.useAccountProgress());
          },
          keepDevice: () {
            _dismiss();
            unawaited(sync.keepDeviceProgress());
          },
        ),
      );
      unawaited(navigator!.push(route!));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _dismiss() {
    final current = route;
    route = null;
    if (current != null && current.isActive) navigator?.removeRoute(current);
  }

  @override
  void dispose() {
    worker?.dispose();
    // Authentication may remove this presenter while the dialog is open.
    final current = route;
    final nav = navigator;
    if (current != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (current.isActive && nav?.mounted == true) nav!.removeRoute(current);
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class CloudSyncConflictDialog extends StatelessWidget {
  const CloudSyncConflictDialog({
    super.key,
    required this.foreignOwner,
    required this.useAccount,
    required this.keepDevice,
  });
  final bool foreignOwner;
  final VoidCallback useAccount;
  final VoidCallback keepDevice;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    child: GlassSurface(
      borderRadius: BorderRadius.circular(24),
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Progress found',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              foreignOwner
                  ? 'This device has progress from another account. Use this account’s progress to sync. Keeping device progress leaves it local and does not copy it to this account.'
                  : 'Balnadu found progress on this device and in your account. Choose which progress to use. Your current device data is saved locally before a restore.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.saffron),
              onPressed: useAccount,
              child: const Text('Use account progress'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: keepDevice,
              child: const Text('Keep this device progress'),
            ),
          ],
        ),
      ),
    ),
  );
}
