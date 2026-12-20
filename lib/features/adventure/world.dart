import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/learning_games.dart';
import '../../data/review_quiz_question.dart';
import '../../services/language_service.dart';
import '../../services/parent_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/request_accepted_haptic.dart';
import '../../widgets/glass.dart';
import '../../widgets/reading_access_gate.dart';
import 'access.dart';
import 'banyan_grove/access.dart';
import 'banyan_grove/grove_butterfly.dart';
import 'banyan_grove/grove_screen.dart';
import 'butterfly_trail/access.dart';
import 'butterfly_trail/screen.dart';
import 'lanchhana/access.dart';
import 'lanchhana/screen.dart';
import 'memory_garden_screen.dart';
import 'world_artwork.dart';
import 'world_atmosphere.dart';
import 'world_copy.dart';
import 'world_clock.dart';

enum Place {
  heritage(
    icon: Icons.account_balance_outlined,
    title: ('Heritage Hills', 'ಪರಂಪರೆಯ ಬೆಟ್ಟ', 'धरोहर पहाड़ी'),
    description: (
      'Discover Jain temples and the places around them.',
      'ಜೈನ ದೇವಾಲಯಗಳು ಮತ್ತು ಅವುಗಳ ಸುತ್ತಲಿನ ಸ್ಥಳಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'जैन मंदिरों और उनके आसपास की जगहों को जानें।',
    ),
  ),
  library(
    icon: Icons.menu_book_rounded,
    title: ('Jnana Library', 'ಜ್ಞಾನ ಗ್ರಂಥಾಲಯ', 'ज्ञान पुस्तकालय'),
    description: (
      'Explore words and objects from the stories.',
      'ಕಥೆಗಳಲ್ಲಿನ ಪದಗಳು ಮತ್ತು ವಸ್ತುಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'कहानियों के शब्दों और वस्तुओं को जानें।',
    ),
  ),
  symbols(
    icon: Icons.spa_outlined,
    title: ('Lanchhana Forest', 'ಲಾಂಛನಗಳ ವನ', 'लांछन वन'),
    description: (
      'Learn about Tirthankaras and their symbols.',
      'ತೀರ್ಥಂಕರರು ಮತ್ತು ಅವರ ಚಿಹ್ನೆಗಳ ಬಗ್ಗೆ ತಿಳಿಯಿರಿ.',
      'तीर्थंकरों और उनके चिह्नों के बारे में जानें।',
    ),
  ),
  puzzle(
    icon: Icons.extension_outlined,
    title: ('Discovery Maze', 'ಹುಡುಕಾಟದ ಚಕ್ರವ್ಯೂಹ', 'खोज की भूलभुलैया'),
    description: (
      'Follow the maze to a new discovery.',
      'ಚಕ್ರವ್ಯೂಹದ ಹಾದಿಯಲ್ಲಿ ಹೊಸದೇನನ್ನಾದರೂ ಕಂಡುಕೊಳ್ಳಿ.',
      'भूलभुलैया की राह पर कुछ नया खोजिए।',
    ),
  ),
  memory(
    icon: Icons.local_florist_rounded,
    title: ('Memory Garden', 'ನೆನಪಿನ ತೋಟ', 'यादों का बाग़'),
    description: (
      'Visit the lotus pond and match illustrated scenes from the stories.',
      'ಕಮಲದ ಕೊಳಕ್ಕೆ ಬನ್ನಿ, ಕಥೆಗಳ ಚಿತ್ರಗಳ ಜೋಡಿಗಳನ್ನು ಹುಡುಕಿ.',
      'कमल के तालाब पर आइए और कहानियों के चित्रों की जोड़ियाँ मिलाइए।',
    ),
  ),
  stories(
    icon: Icons.auto_stories_outlined,
    title: ('Legacy Kingdom', 'ಪರಂಪರೆಯ ರಾಜ್ಯ', 'विरासत का राज्य'),
    description: (
      'Put scenes in story order.',
      'ದೃಶ್ಯಗಳನ್ನು ಕಥೆಯ ಕ್ರಮದಲ್ಲಿ ಜೋಡಿಸಿ.',
      'दृश्यों को कहानी के क्रम में लगाएँ।',
    ),
  ),
  compassion(
    icon: Icons.eco_outlined,
    title: ('Ahimsa Garden', 'ಅಹಿಂಸೆಯ ತೋಟ', 'अहिंसा उद्यान'),
    description: (
      'Explore kindness and forgiveness through choices.',
      'ಆಯ್ಕೆಗಳ ಮೂಲಕ ದಯೆ ಮತ್ತು ಕ್ಷಮೆಯನ್ನು ತಿಳಿಯಿರಿ.',
      'अपने चुनावों से दया और क्षमा को समझें।',
    ),
  );

  const Place({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final QuizCopy title;
  final QuizCopy description;

  bool get isPlayablePilot => this == Place.memory;
  bool get forestAvailable =>
      this == Place.symbols &&
      (banyanPrivateReview || butterflyTrailReview || lanchhanaReview);
}

class AdventureWorld extends StatefulWidget {
  const AdventureWorld({super.key, this.night = false});
  final bool night;

  @override
  State<AdventureWorld> createState() => _AdventureWorldState();
}

class _AdventureWorldState extends State<AdventureWorld>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  bool list = false;
  bool _exploring = false;
  bool _foreground = true;
  bool _currentRoute = true;
  bool _guide = false;
  final _guideStart = GlobalKey();
  late final ButterflyCompanionController _worldButterfly =
      ButterflyCompanionController(
        initialAnchor: const Offset(0.50, 0.41),
        behavior: ButterflyBehavior.resting,
      );

  late final AnimationController _cameraController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  late final AnimationController _butterflyClock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  String get _previewBadge => gameCopy(('Preview', 'ಮುನ್ನೋಟ', 'पूर्वावलोकन'));

  String get _comingSoonCopy => gameCopy((
    'Coming in the next chapter · Preview',
    'ಮುಂದಿನ ಅಧ್ಯಾಯದಲ್ಲಿ ಬರಲಿದೆ · ಮುನ್ನೋಟ',
    'अगले अध्याय में आ रहा है · पूर्वावलोकन',
  ));

  bool _reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    final lifecycle = binding.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  void _syncButterflyClock() {
    if (!mounted) return;
    final active = _foreground && _currentRoute && !_reduced(context);
    if (active) {
      if (!_butterflyClock.isAnimating) _butterflyClock.repeat();
    } else {
      _butterflyClock.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    if (!_currentRoute || _reduced(context)) _stopCamera();
    _syncButterflyClock();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _stopCamera();
    _syncButterflyClock();
  }

  void _stopCamera() {
    if (_cameraController.isAnimating) _cameraController.stop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController.dispose();
    _butterflyClock.dispose();
    _worldButterfly.dispose();
    super.dispose();
  }

  Future<void> explore(Place place) async {
    if (_exploring || !_foreground || !_currentRoute) return;
    if (quietHoursBlockReading || reachedDailyReadingLimit) return;
    requestAcceptedLightHaptic();

    final owner = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;

    _exploring = true;
    try {
      if (place == Place.memory) {
        if (!adventureReview) return;
        if (!_reduced(context)) {
          await _cameraController.forward(from: 0).orCancel;
        }
        if (!mounted ||
            owner?.call() == false ||
            !_foreground ||
            !_currentRoute) {
          return;
        }
        await Navigator.of(context).push<void>(
          PageRouteBuilder<void>(
            transitionDuration: _reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            reverseTransitionDuration: _reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 280),
            pageBuilder: (context, animation, secondaryAnimation) =>
                const MemoryGardenScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) =>
                    FadeTransition(opacity: animation, child: child),
          ),
        );
        if (!mounted) return;
        if (!_reduced(context)) {
          await _cameraController.reverse().orCancel;
        } else {
          _cameraController.value = 0;
        }
        return;
      }

      if (!mounted || owner?.call() == false) return;
      if (place.forestAvailable) {
        await Navigator.of(context).push<void>(
          PageRouteBuilder<void>(
            transitionDuration: _reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 260),
            reverseTransitionDuration: _reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            pageBuilder: (_, _, _) => banyanPrivateReview
                ? const BanyanGroveScreen()
                : butterflyTrailReview
                ? const ButterflyTrailScreen()
                : const LanchhanaForestScreen(),
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          ),
        );
      } else {
        await _showDestinationPreview(place);
      }
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) {
        _cameraController.value = 0;
      }
      _exploring = false;
    }
  }

  Future<void> _showDestinationPreview(Place place) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: dark ? 0.58 : 0.42),
      transitionDuration: _reduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Material(
                  type: MaterialType.transparency,
                  child: DecoratedBox(
                    key: const ValueKey('destination_preview_dialog'),
                    decoration: BoxDecoration(
                      color: AppColors.creamCard.withValues(
                        alpha: dark ? 0.95 : 0.97,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.gold, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: dark ? 0.45 : 0.22,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  AppColors.gold.withValues(alpha: 0.36),
                                  AppColors.gold.withValues(alpha: 0.08),
                                ],
                              ),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.6),
                              ),
                            ),
                            child: Icon(
                              place.icon,
                              size: 32,
                              color: AppColors.saffronText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            gameCopy(place.title),
                            textAlign: TextAlign.center,
                            style: AppFonts.display(
                              Get.locale,
                              base: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              _comingSoonCopy,
                              textAlign: TextAlign.center,
                              style: Theme.of(dialogContext)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: AppColors.saffronText,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            gameCopy(place.description),
                            textAlign: TextAlign.center,
                            style: Theme.of(dialogContext).textTheme.bodyMedium
                                ?.copyWith(
                                  color: AppColors.inkSoft,
                                  height: 1.4,
                                ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              key: const ValueKey('preview_dialog_close'),
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                              child: Text(gameCopy(jinaTrailsBack)),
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
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween(begin: 0.94, end: 1.0).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
              child: child,
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = widget.night;
    final large = MediaQuery.textScalerOf(context).scale(16) > 19;
    final rows = large || list || MediaQuery.accessibleNavigationOf(context);

    return Obx(() {
      if (Get.isRegistered<LanguageService>()) {
        Get.find<LanguageService>().currentLocale.value;
      }
      if (quietHoursBlockReading || reachedDailyReadingLimit) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: GlassSurface(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      quietHoursBlockReading
                          ? Icons.nightlight_round
                          : Icons.hourglass_bottom_rounded,
                      size: 32,
                      color: AppColors.saffronText,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      (quietHoursBlockReading
                              ? 'quiet_hours_paused_title'
                              : 'reading_limit_reached_title')
                          .tr,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (!quietHoursBlockReading) ...[
                      const SizedBox(height: 6),
                      Text(
                        'reading_limit_reached_message'.tr,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      }

      return LayoutBuilder(
        builder: (context, outer) {
          final wide =
              outer.maxWidth >= 560 &&
              MediaQuery.orientationOf(context) == Orientation.landscape;
          final artwork = wide
              ? (dark ? WorldArtwork.wideMoon : WorldArtwork.wideSun)
              : (dark ? WorldArtwork.tallMoon : WorldArtwork.tallSun);
          final sceneWidth = outer.maxWidth.clamp(0.0, wide ? 1040.0 : 620.0);
          final mapHeight = sceneWidth / artwork.aspectRatio;
          final cacheWidth =
              (sceneWidth * MediaQuery.devicePixelRatioOf(context))
                  .ceil()
                  .clamp(1, wide ? 1536 : 1024);

          return Center(
            child: SizedBox(
              width: sceneWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _worldHeading(
                    showToggle:
                        !large && !MediaQuery.accessibleNavigationOf(context),
                    showGuide: adventureReview && !rows,
                  ),
                  if (rows) ...[
                    const SizedBox(height: 6),
                    for (final p in Place.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: GlassSurface(
                          borderRadius: BorderRadius.circular(18),
                          fill: (dark ? AppColors.creamCard : Colors.white)
                              .withValues(alpha: dark ? 0.65 : 0.78),
                          border: Border.all(
                            color: p.isPlayablePilot
                                ? AppColors.gold
                                : AppColors.gold.withValues(alpha: 0.32),
                            width: p.isPlayablePilot ? 1.5 : 1,
                          ),
                          boxShadow: const [],
                          child: Material(
                            type: MaterialType.transparency,
                            borderRadius: BorderRadius.circular(18),
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              key: ValueKey(p.name),
                              leading: Icon(
                                p.icon,
                                color: AppColors.saffronText,
                              ),
                              title: Text(
                                gameCopy(p.title),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                p.isPlayablePilot
                                    ? gameTitle(LearningActivity.memory)
                                    : _destinationStatus(p),
                                style: TextStyle(
                                  color: p.isPlayablePilot
                                      ? AppColors.saffronText
                                      : AppColors.inkSoft,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              trailing: Icon(
                                p.isPlayablePilot
                                    ? Icons.play_circle_filled_rounded
                                    : Icons.chevron_right_rounded,
                                color: AppColors.saffronText,
                              ),
                              onTap: () => explore(p),
                            ),
                          ),
                        ),
                      ),
                  ] else
                    SizedBox(
                      key: const ValueKey('landscape'),
                      height: mapHeight,
                      child: Scenery(
                        artwork.name,
                        key: ValueKey(artwork.wide),
                        fit: BoxFit.contain,
                        width: cacheWidth,
                        composeFrame: (name, image) => _paintedMap(
                          WorldArtwork.values.byName(name),
                          image,
                          Size(sceneWidth, mapHeight),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  List<Offset> _worldPerches(WorldArtwork artwork) => switch (artwork) {
    WorldArtwork.tallSun => const [
      Offset(0.50, 0.41),
      Offset(0.45, 0.37),
      Offset(0.55, 0.67),
    ],
    WorldArtwork.tallMoon => const [
      Offset(0.52, 0.42),
      Offset(0.48, 0.36),
      Offset(0.54, 0.70),
    ],
    WorldArtwork.wideSun => const [
      Offset(0.49, 0.41),
      Offset(0.39, 0.38),
      Offset(0.64, 0.70),
    ],
    WorldArtwork.wideMoon => const [
      Offset(0.50, 0.40),
      Offset(0.40, 0.38),
      Offset(0.63, 0.69),
    ],
  };

  Widget _paintedMap(WorldArtwork artwork, Widget image, Size size) {
    final garden = artwork.landmarks[Place.memory.index].$1.center;
    final perches = _worldPerches(artwork);
    final showButterfly =
        adventureReview && (banyanPrivateReview || butterflyTrailReview);
    return ClipRect(
      child: AnimatedBuilder(
        animation: _cameraController,
        builder: (context, child) => Transform.scale(
          scale:
              1 +
              .26 * Curves.easeInOutCubic.transform(_cameraController.value),
          alignment: Alignment(garden.dx * 2 - 1, garden.dy * 2 - 1),
          child: child,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.white,
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [0, .033, .935, 1],
                ).createShader(rect),
                child: image,
              ),
            ),
            Positioned.fill(
              child: AdventureWorldAtmosphere(
                artwork: artwork,
                guide: _guide,
                hideAmbientButterfly: showButterfly,
              ),
            ),
            if (adventureReview)
              Positioned(
                left: artwork.trail.last.dx * size.width,
                top: artwork.trail.last.dy * size.height,
                child: SizedBox(key: _guideStart),
              ),
            for (final place in Place.values) _landmark(place, artwork, size),
            if (showButterfly && !_guide)
              ListenableBuilder(
                listenable: _worldButterfly,
                builder: (_, _) => ArticulatedButterfly(
                  key: const ValueKey('world_interactive_butterfly'),
                  anchor: _worldButterfly.anchor,
                  flutter: _butterflyClock,
                  reducedMotion: _reduced(context),
                  behavior: _worldButterfly.behavior,
                  size: artwork.wide ? 54 : 50,
                  semanticsLabel: gameCopy((
                    'Butterfly guide — tap to watch it flutter near Lanchhana Forest',
                    'ಚಿಟ್ಟೆ ಮಿತ್ರ — ಲಾಂಛನಗಳ ವನದ ಬಳಿ ಹಾರಾಡುವುದನ್ನು ನೋಡಲು ಮುಟ್ಟಿ',
                    'तितली मित्र — लांछन वन के पास उड़ते देखने के लिए छुएँ',
                  )),
                  onTap: () {
                    requestAcceptedSelectionHaptic();
                    _worldButterfly.cyclePerches(perches);
                  },
                ),
              ),
            for (final place in Place.values)
              _LandmarkLettering(
                key: ValueKey('label_${place.name}'),
                place: place,
                artwork: artwork,
                size: size,
                onTap: place.forestAvailable ? () => explore(place) : null,
              ),
          ],
        ),
      ),
    );
  }

  String _destinationStatus(Place place) => place.isPlayablePilot
      ? gameTitle(LearningActivity.memory)
      : place.forestAvailable
      ? gameCopy((
          'Explore emblems',
          'ಲಾಂಛನಗಳನ್ನು ತಿಳಿಯಿರಿ',
          'लांछनों को जानें',
        ))
      : _previewBadge;

  Widget _landmark(Place place, WorldArtwork artwork, Size size) {
    final area = artwork.landmarks[place.index].$1;
    return Positioned.fromRect(
      rect: Rect.fromLTRB(
        size.width * area.left,
        size.height * area.top,
        size.width * area.right,
        size.height * area.bottom,
      ),
      child: Semantics(
        button: true,
        label: '${gameCopy(place.title)}. ${_destinationStatus(place)}',
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey('landmark_${place.name}'),
            borderRadius: BorderRadius.circular(24),
            splashColor: Colors.transparent,
            highlightColor: const Color(0x29ffe7a6),
            focusColor: const Color(0x62ffe7a6),
            onTap: () => explore(place),
          ),
        ),
      ),
    );
  }

  void _toggleGuide() {
    setState(() => _guide = !_guide);
    final start = _guideStart.currentContext;
    final marker = start?.findRenderObject();
    if (_guide &&
        start != null &&
        marker is RenderBox &&
        marker.localToGlobal(Offset.zero).dy >
            MediaQuery.sizeOf(context).height * .72) {
      unawaited(
        Scrollable.ensureVisible(
          start,
          alignment: .46,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  Widget _worldHeading({required bool showToggle, required bool showGuide}) {
    final ink = widget.night ? const Color(0xffffe7a6) : AppColors.ink;
    final reduced = _reduced(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 10, 1),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                gameCopy(jinaTrailsTitle),
                style: AppFonts.display(
                  Get.locale,
                  base: TextStyle(
                    color: ink,
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                    height: 1.22,
                  ),
                ),
              ),
            ),
          ),
          if (showGuide && !reduced)
            IconButton(
              key: const ValueKey('world_butterfly_demo'),
              tooltip: gameCopy((
                'Butterfly path preview',
                'ಚಿಟ್ಟೆಯ ಹಾದಿಯ ಮುನ್ನೋಟ',
                'तितली की राह की झलक',
              )),
              isSelected: _guide,
              onPressed: _toggleGuide,
              icon: Icon(Icons.route_outlined, color: ink),
              selectedIcon: Icon(Icons.route_rounded, color: ink),
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            ),
          if (showToggle)
            IconButton(
              key: const ValueKey('world_view_toggle'),
              tooltip: list
                  ? gameCopy(('Show map', 'ನಕ್ಷೆ ತೋರಿಸಿ', 'नक्शा दिखाएँ'))
                  : gameCopy(('Show list', 'ಪಟ್ಟಿ ತೋರಿಸಿ', 'सूची दिखाएँ')),
              onPressed: () => setState(() => list = !list),
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: Icon(
                list ? Icons.map_outlined : Icons.format_list_bulleted_rounded,
                color: ink,
              ),
            ),
        ],
      ),
    );
  }
}

class _LandmarkLettering extends StatelessWidget {
  const _LandmarkLettering({
    super.key,
    required this.place,
    required this.artwork,
    required this.size,
    this.onTap,
  });

  final Place place;
  final WorldArtwork artwork;
  final Size size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final anchor = artwork.landmarks[place.index].$2;
    final w = (size.width * .43).clamp(0.0, 265.0);
    final edge = (size.width * .025).clamp(0.0, 8.0);
    final x = (anchor.dx * size.width - w / 2).clamp(
      edge,
      size.width - w - edge,
    );
    final font = (size.width * (artwork.wide ? .029 : .044)).clamp(14.5, 25.0);
    final color = artwork.night
        ? const Color(0xffffe7a6)
        : const Color(0xfffffbea);
    final locale = Get.locale;
    final base = TextStyle(
      fontSize: font,
      fontWeight: FontWeight.w500,
      height: 1.19,
    );
    final style = locale == null || locale.languageCode == 'en'
        ? AppFonts.serif(base)
        : AppFonts.display(locale, base: base);
    final name = gameCopy(place.title);
    final scaledFont = MediaQuery.textScalerOf(context).scale(font);
    return Positioned(
      left: x,
      width: w,
      top: anchor.dy * size.height - scaledFont * .58,
      child: IgnorePointer(
        ignoring: onTap == null,
        child: GestureDetector(
          onTap: onTap,
          excludeFromSemantics: true,
          child: ExcludeSemantics(
            child: Column(
              children: [
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: style.copyWith(
                    color: color,
                    shadows: const [
                      Shadow(
                        color: Color(0xff231b13),
                        offset: Offset(-1, 0),
                        blurRadius: 2,
                      ),
                      Shadow(
                        color: Color(0xff231b13),
                        offset: Offset(1, 0),
                        blurRadius: 2,
                      ),
                      Shadow(
                        color: Color(0xff231b13),
                        offset: Offset(0, 1),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                ),
                CustomPaint(
                  size: Size(place.isPlayablePilot ? 40 : 27, 6),
                  painter: _LandmarkFlourish(playable: place.isPlayablePilot),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LandmarkFlourish extends CustomPainter {
  const _LandmarkFlourish({required this.playable});
  final bool playable;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final y = size.height / 2;
    final curve = Path()
      ..moveTo(0, y - 1)
      ..quadraticBezierTo(x * .43, y + 2, x - 3, y)
      ..moveTo(x + 3, y)
      ..quadraticBezierTo(x * 1.57, y + 2, size.width, y - 1);
    final diamond = Path()
      ..moveTo(x, 0)
      ..lineTo(x + 3, y)
      ..lineTo(x, size.height)
      ..lineTo(x - 3, y)
      ..close();
    final paint = Paint()
      ..color = const Color(0xc9231b13)
      ..strokeWidth = 2.3
      ..style = PaintingStyle.stroke;
    canvas.drawPath(curve, paint);
    canvas.drawPath(diamond, paint);
    paint
      ..color = playable ? const Color(0xffffe7a6) : const Color(0xffcc9e49)
      ..strokeWidth = 1;
    canvas.drawPath(curve, paint);
    canvas.drawPath(diamond, paint..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_LandmarkFlourish oldDelegate) =>
      oldDelegate.playable != playable;
}
