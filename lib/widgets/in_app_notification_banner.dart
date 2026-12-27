import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../data/sample_stories.dart';
import '../screens/notification_centre_screen.dart';
import '../services/in_app_notifications.dart';
import '../services/language_service.dart';
import '../theme/app_theme.dart';
import '../utils/request_accepted_haptic.dart';
import 'glass.dart';
import 'spring_press_feedback.dart';

/// Home is the sole banner host. A modal, keyboard, backgrounding or a tab
/// change releases the host. History remains available from the utility menu.
class HomeNoticeLayer extends StatefulWidget {
  const HomeNoticeLayer({
    super.key,
    required this.service,
    required this.homeSelected,
  });
  final InAppNotifications service;
  final bool homeSelected;

  @override
  State<HomeNoticeLayer> createState() => _HomeNoticeLayerState();
}

class _HomeNoticeLayerState extends State<HomeNoticeLayer>
    with WidgetsBindingObserver {
  bool _foreground = true;
  bool _queued = false;
  bool _desired = false;
  NoticeContext? _catalogueCheck;
  NoticeContext? _check;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    if (!foreground) widget.service.detachBannerHost(this);
    setState(() => _foreground = foreground);
  }

  void _sync(bool eligible, NoticeContext? check) {
    _desired = eligible;
    _check = check;
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted) return;
      final inbox = widget.service;
      if (_desired && inbox.navigationAllowed && inbox.bannersEnabled) {
        inbox.attachBannerHost(this);
      } else {
        inbox.detachBannerHost(this);
      }
      final stamp = _check;
      if (stamp != null &&
          stamp != _catalogueCheck &&
          inbox.contextStamp == stamp) {
        _catalogueCheck = stamp;
        unawaited(inbox.checkBundledStories());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Route teardown can occur while reactive widgets are building.
    final service = widget.service;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => service.detachBannerHost(this),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final home =
        _foreground &&
        widget.homeSelected &&
        ModalRoute.isCurrentOf(context) == true &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    return Obx(() {
      if (Get.isRegistered<LanguageService>()) {
        Get.find<LanguageService>().currentLocale.value;
      }
      final inbox = widget.service;
      final owner = inbox.contextStamp;
      final eligible =
          home &&
          owner != null &&
          inbox.navigationAllowed &&
          inbox.bannersEnabled;
      _sync(eligible, home ? owner : null);
      final item = eligible ? inbox.banner : null;
      if (item == null || owner == null) return const SizedBox.shrink();
      return Stack(
        children: [
          Positioned(
            top: MediaQuery.paddingOf(context).top + 72,
            left: 12,
            right: 12,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 460,
                  maxHeight: (MediaQuery.sizeOf(context).height * .46).clamp(
                    160,
                    340,
                  ),
                ),
                child: LiquidNotificationBanner(
                  key: ValueKey((owner, item.notice.id)),
                  display: NoticePresentation(item.notice, allStories()),
                  onDismiss: () => inbox.dismissBanner(item),
                  onOpen: (context) =>
                      openNoticeDestination(context, inbox, owner, item.notice),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class LiquidNotificationBanner extends StatefulWidget {
  const LiquidNotificationBanner({
    super.key,
    required this.display,
    required this.onDismiss,
    required this.onOpen,
  });

  final NoticePresentation display;
  final VoidCallback onDismiss;
  final Future<void> Function(BuildContext) onOpen;

  @override
  State<LiquidNotificationBanner> createState() =>
      _LiquidNotificationBannerState();
}

class _LiquidNotificationBannerState extends State<LiquidNotificationBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    reverseDuration: const Duration(milliseconds: 210),
  );
  Timer? _timer;
  bool _reduced = false;
  bool _accessible = false;
  bool _started = false;
  bool _closing = false;
  bool _opening = false;
  bool _hover = false;
  bool _keyboard = false;
  bool _reader = false;
  final _pointers = <int>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _accessible = MediaQuery.accessibleNavigationOf(context);
    _reduced = MediaQuery.disableAnimationsOf(context) || _accessible;
    if (_reduced) {
      _motion.value = _closing ? 0 : 1;
      if (_closing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onDismiss();
        });
      }
    } else if (!_started) {
      _motion.forward();
    }
    _started = true;
    _armTimer();
  }

  void _armTimer() {
    _timer?.cancel();
    if (_closing ||
        _opening ||
        _accessible ||
        _hover ||
        _keyboard ||
        _reader ||
        _pointers.isNotEmpty) {
      return;
    }
    _timer = Timer(const Duration(seconds: 8), _dismiss);
  }

  Future<void> _dismiss({bool accepted = false}) async {
    if (_closing || _opening || !mounted) return;
    _closing = true;
    _timer?.cancel();
    if (accepted) requestAcceptedLightHaptic();
    if (!_reduced) {
      try {
        await _motion.reverse().orCancel;
      } on TickerCanceled {
        return;
      }
    }
    if (mounted) widget.onDismiss();
  }

  Future<void> _open() async {
    if (_opening || _closing) return;
    _opening = true;
    _armTimer();
    try {
      await widget.onOpen(context);
    } finally {
      _opening = false;
      if (mounted) _armTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final display = widget.display;
    final theme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(26);
    final animation = _motion.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(0, -.20), end: Offset.zero),
        ),
        child: MouseRegion(
          onEnter: (_) {
            _hover = true;
            _armTimer();
          },
          onExit: (_) {
            _hover = false;
            _armTimer();
          },
          child: Focus(
            canRequestFocus: false,
            onFocusChange: (focused) {
              _keyboard = focused;
              _armTimer();
            },
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape): () =>
                    _dismiss(accepted: true),
              },
              child: Listener(
                onPointerDown: (event) {
                  _pointers.add(event.pointer);
                  _armTimer();
                },
                onPointerUp: (event) {
                  _pointers.remove(event.pointer);
                  _armTimer();
                },
                onPointerCancel: (event) {
                  _pointers.remove(event.pointer);
                  _armTimer();
                },
                child: GlassSurface.overlay(
                  lens: Lens.menu,
                  key: const ValueKey('inbox_banner'),
                  borderRadius: radius,
                  fill: AppColors.glassFillStrong,
                  child: Material(
                    color: AppColors.creamCard.withValues(alpha: .86),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 17, 10, 0),
                          child: Icon(
                            display.icon,
                            color: AppColors.saffronText,
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  container: true,
                                  liveRegion: true,
                                  onDidGainAccessibilityFocus: () {
                                    _reader = true;
                                    _armTimer();
                                  },
                                  onDidLoseAccessibilityFocus: () {
                                    _reader = false;
                                    _armTimer();
                                  },
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        display.title,
                                        style: theme.titleMedium,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        display.body,
                                        style: theme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                if (display.canOpen)
                                  SpringPressFeedback.builder(
                                    builder: (context, states) => TextButton(
                                      key: const ValueKey('inbox_banner_open'),
                                      statesController: states,
                                      onPressed: _open,
                                      child: Text('inbox_open'.tr),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        SpringPressFeedback.builder(
                          builder: (context, states) => IconButton(
                            key: const ValueKey('inbox_banner_close'),
                            statesController: states,
                            tooltip: 'close'.tr,
                            onPressed: () => _dismiss(accepted: true),
                            icon: const Icon(Icons.close_rounded),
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
      ),
    );
  }
}
