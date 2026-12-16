import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/learning_games.dart';
import '../../data/review_quiz_question.dart';
import '../../services/language_service.dart';
import '../../services/parent_service.dart';
import '../../services/progress_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/request_accepted_haptic.dart';
import '../../widgets/glass.dart';
import '../../widgets/reading_access_gate.dart';
import '../../widgets/spring_press_feedback.dart';
import 'access.dart';
import 'memory_garden_screen.dart';
import 'world_atmosphere.dart';
import 'world_clock.dart';

enum Place {
  heritage(
    hitRect: Rect.fromLTWH(0.030, 0.073, .4, .154),
    signOffset: Offset(0.23, 0.225),
    icon: Icons.account_balance_outlined,
    title: ('Heritage Hills', 'ಪರಂಪರೆಯ ಬೆಟ್ಟ', 'धरोहर पहाड़ी'),
    description: (
      'Discover Jain temples and the places around them.',
      'ಜೈನ ದೇವಾಲಯಗಳು ಮತ್ತು ಅವುಗಳ ಸುತ್ತಲಿನ ಸ್ಥಳಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'जैन मंदिरों और उनके आसपास की जगहों को जानें।',
    ),
  ),
  library(
    hitRect: Rect.fromLTWH(0.570, 0.113, .4, .154),
    signOffset: Offset(0.77, 0.27),
    icon: Icons.menu_book_rounded,
    title: ('Wisdom Library', 'ಜ್ಞಾನ ಗ್ರಂಥಾಲಯ', 'ज्ञान पुस्तकालय'),
    description: (
      'Explore words and objects from the stories.',
      'ಕಥೆಗಳಲ್ಲಿನ ಪದಗಳು ಮತ್ತು ವಸ್ತುಗಳನ್ನು ಅನ್ವೇಷಿಸಿ.',
      'कहानियों के शब्दों और वस्तुओं को जानें।',
    ),
  ),
  symbols(
    hitRect: Rect.fromLTWH(0.030, 0.309, .4, .154),
    signOffset: Offset(0.23, 0.48),
    icon: Icons.spa_outlined,
    title: ('Symbol Forest', 'ಚಿಹ್ನೆಗಳ ವನ', 'चिह्न वन'),
    description: (
      'Learn about Tirthankaras and their symbols.',
      'ತೀರ್ಥಂಕರರು ಮತ್ತು ಅವರ ಚಿಹ್ನೆಗಳ ಬಗ್ಗೆ ತಿಳಿಯಿರಿ.',
      'तीर्थंकरों और उनके चिह्नों के बारे में जानें।',
    ),
  ),
  puzzle(
    hitRect: Rect.fromLTWH(0.570, 0.327, .4, .154),
    signOffset: Offset(0.77, 0.49),
    icon: Icons.extension_outlined,
    title: ('Puzzle Valley', 'ಒಗಟಿನ ಕಣಿವೆ', 'पहेली घाटी'),
    description: (
      'Fit pieces together to reveal a picture.',
      'ಚಿತ್ರವನ್ನು ನೋಡಲು ತುಣುಕುಗಳನ್ನು ಜೋಡಿಸಿ.',
      'टुकड़े जोड़कर चित्र बनाएँ।',
    ),
  ),
  memory(
    hitRect: Rect.fromLTWH(0.300, 0.483, .4, .154),
    signOffset: Offset(0.5, 0.635),
    icon: Icons.local_florist_rounded,
    title: ('Memory Garden', 'ನೆನಪಿನ ತೋಟ', 'यादों का बाग़'),
    description: (
      'Step into the pavilion and match illustrated scenes from the stories.',
      'ಮಂಟಪವನ್ನು ಪ್ರವೇಶಿಸಿ ಕಥೆಗಳ ಚಿತ್ರಗಳನ್ನು ಜೋಡಿಸಿ.',
      'मंडप में आकर कहानियों के चित्रों की जोड़ियाँ मिलाएँ।',
    ),
  ),
  stories(
    hitRect: Rect.fromLTWH(0.030, 0.670, .4, .154),
    signOffset: Offset(0.23, 0.85),
    icon: Icons.auto_stories_outlined,
    title: ('Story Kingdom', 'ಕಥಾ ರಾಜ್ಯ', 'कहानी राज्य'),
    description: (
      'Put scenes in story order.',
      'ದೃಶ್ಯಗಳನ್ನು ಕಥೆಯ ಕ್ರಮದಲ್ಲಿ ಜೋಡಿಸಿ.',
      'दृश्यों को कहानी के क्रम में लगाएँ।',
    ),
  ),
  compassion(
    hitRect: Rect.fromLTWH(0.570, 0.677, .4, .154),
    signOffset: Offset(0.77, 0.86),
    icon: Icons.eco_outlined,
    title: ('Compassion Garden', 'ಕರುಣೆಯ ತೋಟ', 'करुणा उद्यान'),
    description: (
      'Explore kindness and forgiveness through choices.',
      'ಆಯ್ಕೆಗಳ ಮೂಲಕ ದಯೆ ಮತ್ತು ಕ್ಷಮೆಯನ್ನು ತಿಳಿಯಿರಿ.',
      'अपने चुनावों से दया और क्षमा को समझें।',
    ),
  );

  const Place({
    required this.hitRect,
    required this.signOffset,
    required this.icon,
    required this.title,
    required this.description,
  });

  final Rect hitRect;
  final Offset signOffset;
  final IconData icon;
  final QuizCopy title;
  final QuizCopy description;

  Offset sign(bool wide) => wide
      ? const [
          Offset(.23, .275),
          Offset(.77, .30),
          Offset(.22, .56),
          Offset(.78, .54),
          Offset(.5, .67),
          Offset(.23, .89),
          Offset(.77, .87),
        ][index]
      : signOffset;
  Rect target(bool wide) => wide
      ? Rect.fromCenter(
          center: Offset(
            sign(true).dx,
            const [.16, .175, .42, .425, .58, .765, .75][index],
          ),
          width: this == Place.memory ? .31 : .36,
          height: .19,
        )
      : hitRect;
  bool get isPlayablePilot => this == Place.memory;
}

class AdventureWorld extends StatefulWidget {
  const AdventureWorld({super.key, this.night = false});
  final bool night;

  @override
  State<AdventureWorld> createState() => _AdventureWorldState();
}

class _AdventureWorldState extends State<AdventureWorld>
    with SingleTickerProviderStateMixin {
  bool list = false;
  bool _exploring = false;
  ScrollPosition? _attachedScroll;
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0);
  final ValueNotifier<Place?> _activePlace = ValueNotifier<Place?>(null);

  late final AnimationController _cameraController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _attachedScroll) {
      _attachedScroll?.removeListener(_onParentScroll);
      _attachedScroll = position;
      _attachedScroll?.addListener(_onParentScroll);
      _onParentScroll();
    }
  }

  void _onParentScroll() {
    final pixels = _attachedScroll?.pixels ?? 0.0;
    if ((pixels - _scrollOffset.value).abs() > 0.5) {
      _scrollOffset.value = pixels;
    }
  }

  @override
  void dispose() {
    _attachedScroll?.removeListener(_onParentScroll);
    _scrollOffset.dispose();
    _activePlace.dispose();
    _cameraController.dispose();
    super.dispose();
  }

  void _setHighlight(Place? place) {
    if (_exploring) return;
    if (_activePlace.value != place) {
      _activePlace.value = place;
    }
  }

  Future<void> explore(Place place) async {
    if (_exploring) return;
    if (quietHoursBlockReading || reachedDailyReadingLimit) return;
    requestAcceptedLightHaptic();

    final owner = Get.isRegistered<ParentService>()
        ? Get.find<ParentService>().captureTarget(includeSession: false)
        : null;

    _exploring = true;
    _activePlace.value = place;
    try {
      if (place == Place.memory) {
        if (!adventureReview) return;
        if (!_reduced(context)) {
          await _cameraController.forward(from: 0);
        }
        if (!mounted || owner?.call() == false) {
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
          await _cameraController.reverse();
        } else {
          _cameraController.value = 0;
        }
        return;
      }

      if (!mounted || owner?.call() == false) return;
      await _showDestinationPreview(place);
    } finally {
      if (mounted) {
        _cameraController.value = 0;
        _activePlace.value = null;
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
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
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
                            style: Theme.of(dialogContext).textTheme.labelMedium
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
                              ?.copyWith(color: AppColors.inkSoft, height: 1.4),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const ValueKey('preview_dialog_close'),
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            child: Text(
                              gameCopy((
                                'Back to Adventure World',
                                'ಸಾಹಸ ಲೋಕಕ್ಕೆ ಮರಳಿ',
                                'रोमांच की दुनिया में वापस जाएँ',
                              )),
                            ),
                          ),
                        ),
                      ],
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
    final reduced = _reduced(context);
    final large = MediaQuery.textScalerOf(context).scale(16) > 19;
    final rows = large || list || MediaQuery.accessibleNavigationOf(context);

    return Obx(() {
      if (Get.isRegistered<LanguageService>()) {
        Get.find<LanguageService>().currentLocale.value;
      }
      final progress = Get.find<ProgressService>();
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

      if (rows) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _WorldHeaderStrip(
              night: dark,
              totalPoints: progress.totalPoints,
              isList: list,
              showToggle: !large && !MediaQuery.accessibleNavigationOf(context),
              onToggleList: () => setState(() => list = !list),
              subtitle: _previewBadge,
            ),
            const SizedBox(height: 6),
            for (final p in Place.values)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(18),
                  fill: (dark ? AppColors.creamCard : Colors.white).withValues(
                    alpha: dark ? 0.65 : 0.78,
                  ),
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
                      leading: Icon(p.icon, color: AppColors.saffronText),
                      title: Text(
                        gameCopy(p.title),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        p.isPlayablePilot
                            ? gameTitle(LearningActivity.memory)
                            : _previewBadge,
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
          ],
        );
      }

      return LayoutBuilder(
        builder: (context, outer) {
          final sceneWidth = outer.maxWidth;
          final wide =
              sceneWidth >= 560 &&
              MediaQuery.orientationOf(context) == Orientation.landscape;
          final mapHeight = sceneWidth * (wide ? 2 / 3 : 1.5);
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final cacheWidth = (sceneWidth * dpr).ceil().clamp(
            1,
            wide ? 1536 : 1024,
          );

          return TweenAnimationBuilder<double>(
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0, end: 1),
            builder: (context, value, child) => Transform.translate(
              offset: Offset(0, 12 * (1 - value)),
              child: child,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _WorldHeaderStrip(
                        night: dark,
                        totalPoints: progress.totalPoints,
                        isList: list,
                        showToggle: true,
                        onToggleList: () => setState(() => list = !list),
                        subtitle: gameCopy((
                          'Play Memory Garden • Preview the rest',
                          'ನೆನಪಿನ ತೋಟದಲ್ಲಿ ಆಡಿ • ಉಳಿದವು ಮುನ್ನೋಟ',
                          'यादों का बाग़ खेलें • बाकी की झलक देखें',
                        )),
                      ),
                    ),
                  ],
                ),
                Center(
                  child: SizedBox(
                    width: outer.maxWidth,
                    height: mapHeight,
                    child: ClipRect(
                      child: AnimatedBuilder(
                        animation: _cameraController,
                        builder: (context, child) {
                          final zoom =
                              1.0 +
                              0.26 *
                                  Curves.easeInOutCubic.transform(
                                    _cameraController.value,
                                  );
                          return Transform.scale(
                            scale: zoom,
                            alignment: const Alignment(0, 0.16),
                            child: child,
                          );
                        },
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: sceneWidth,
                            height: mapHeight,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                RepaintBoundary(
                                  child: ShaderMask(
                                    blendMode: BlendMode.dstIn,
                                    shaderCallback: (rect) =>
                                        const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.transparent,
                                            Colors.white,
                                            Colors.white,
                                            Colors.transparent,
                                          ],
                                          stops: [0, .055, .935, 1],
                                        ).createShader(rect),
                                    child: Scenery(
                                      "${wide ? 'wide' : 'tall'}${dark ? 'Moon' : 'Sun'}",
                                      key: const ValueKey('landscape'),
                                      fit: BoxFit.contain,
                                      width: cacheWidth,
                                    ),
                                  ),
                                ),
                                // Animated waterfall, pond shimmer, petals, butterflies & landmark glow.
                                Positioned.fill(
                                  child: ValueListenableBuilder<Place?>(
                                    valueListenable: _activePlace,
                                    builder: (context, active, _) =>
                                        AdventureWorldAtmosphere(
                                          reducedMotion: reduced,
                                          isDark: dark,
                                          scrollOffset: _scrollOffset,
                                          highlightedCenter: active
                                              ?.target(wide)
                                              .center,
                                          highlightedColor:
                                              active?.isPlayablePilot == true
                                              ? AppColors.gold
                                              : null,
                                        ),
                                  ),
                                ),
                                // Unified accessible landmark hit areas (7 TalkBack stops total).
                                for (final p in Place.values)
                                  Positioned(
                                    left: p.target(wide).left * sceneWidth,
                                    top: p.target(wide).top * mapHeight,
                                    width: p.target(wide).width * sceneWidth,
                                    height: p.target(wide).height * mapHeight,
                                    child: Semantics(
                                      button: true,
                                      label:
                                          '${gameCopy(p.title)}. ${p.isPlayablePilot ? gameTitle(LearningActivity.memory) : _previewBadge}',
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          key: ValueKey('landmark_${p.name}'),
                                          borderRadius: BorderRadius.circular(
                                            32,
                                          ),
                                          splashColor: AppColors.gold
                                              .withValues(alpha: 0.24),
                                          highlightColor: AppColors.gold
                                              .withValues(alpha: 0.14),
                                          onTap: () => explore(p),
                                          onHighlightChanged: (active) =>
                                              _setHighlight(active ? p : null),
                                        ),
                                      ),
                                    ),
                                  ),
                                // Compact sculpted storybook signs tucked beside each landmark.
                                for (final p in Place.values)
                                  ValueListenableBuilder<Place?>(
                                    valueListenable: _activePlace,
                                    builder: (context, active, _) =>
                                        _StorybookSignOverlay(
                                          place: p,
                                          sceneWidth: sceneWidth,
                                          mapHeight: mapHeight,
                                          isDark: dark,
                                          reducedMotion: reduced,
                                          isHighlighted: active == p,
                                          onTap: () => explore(p),
                                          onHighlightChanged: (h) =>
                                              _setHighlight(h ? p : null),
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
              ],
            ),
          );
        },
      );
    });
  }
}

class _WorldHeaderStrip extends StatelessWidget {
  const _WorldHeaderStrip({
    required this.night,
    required this.totalPoints,
    required this.isList,
    required this.showToggle,
    required this.onToggleList,
    required this.subtitle,
  });

  final bool night;
  final int totalPoints;
  final bool isList;
  final bool showToggle;
  final VoidCallback onToggleList;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = night;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 14, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gameCopy(('Adventure World', 'ಸಾಹಸ ಲೋಕ', 'रोमांच की दुनिया')),
                  style: AppFonts.display(
                    Get.locale,
                    base: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                      color: dark ? Colors.white : AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: dark ? Colors.white : AppColors.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: (dark ? const Color(0xff102E44) : Colors.white).withValues(
                alpha: dark ? 0.65 : 0.72,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.spa_rounded,
                  color: dark ? const Color(0xffffdf91) : AppColors.saffronText,
                  size: 16,
                ),
                const SizedBox(width: 4),
                Text(
                  '$totalPoints',
                  semanticsLabel: "${'stat_total_points'.tr} $totalPoints",
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: dark ? Colors.white : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          if (showToggle) ...[
            const SizedBox(width: 4),
            IconButton(
              key: const ValueKey('world_view_toggle'),
              tooltip: isList
                  ? gameCopy(('Show map', 'ನಕ್ಷೆ', 'नक्शा'))
                  : gameCopy(('Show list', 'ಪಟ್ಟಿ', 'सूची')),
              onPressed: onToggleList,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: Icon(
                isList
                    ? Icons.map_outlined
                    : Icons.format_list_bulleted_rounded,
                color: dark ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StorybookSignOverlay extends StatelessWidget {
  const _StorybookSignOverlay({
    required this.place,
    required this.sceneWidth,
    required this.mapHeight,
    required this.isDark,
    required this.reducedMotion,
    required this.isHighlighted,
    required this.onTap,
    required this.onHighlightChanged,
  });

  final Place place;
  final double sceneWidth;
  final double mapHeight;
  final bool isDark;
  final bool reducedMotion;
  final bool isHighlighted;
  final VoidCallback onTap;
  final ValueChanged<bool> onHighlightChanged;

  @override
  Widget build(BuildContext context) {
    final active = place.isPlayablePilot;
    final maxSignWidth = (sceneWidth * (active ? 0.56 : 0.48)).clamp(
      136.0,
      active ? 250.0 : 224.0,
    );
    final anchorX =
        (place.sign(sceneWidth > mapHeight).dx * sceneWidth - maxSignWidth / 2)
            .clamp(8.0, sceneWidth - maxSignWidth - 8.0);
    final anchorY = (place.sign(sceneWidth > mapHeight).dy * mapHeight - 24)
        .clamp(6.0, mapHeight - 54.0);

    return Positioned(
      left: anchorX,
      top: anchorY,
      width: maxSignWidth,
      child: Center(
        child: ExcludeSemantics(
          child: SpringPressFeedback(
            child: InkWell(
              key: ValueKey(place.name),
              onTap: onTap,
              onHighlightChanged: onHighlightChanged,
              borderRadius: BorderRadius.circular(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: AnimatedContainer(
                    duration: reducedMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    padding: EdgeInsets.fromLTRB(
                      active ? 9 : 8,
                      5,
                      active ? 10 : 10,
                      5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xEA102E44)
                          : active
                          ? const Color(0xFFF5FFC7)
                          : const Color(0xEFF4FFF8),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                        topRight: Radius.circular(5),
                        bottomLeft: Radius.circular(5),
                      ),
                      border: Border.all(
                        color: active || isHighlighted
                            ? AppColors.gold
                            : AppColors.gold.withValues(alpha: 0.55),
                        width: active || isHighlighted ? 1.5 : 0.95,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (active && isHighlighted
                                      ? AppColors.gold
                                      : Colors.black)
                                  .withValues(alpha: isDark ? 0.38 : 0.20),
                          blurRadius: active ? 10 : 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (active)
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withValues(alpha: 0.28),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              place.icon,
                              size: 14,
                              color: isDark
                                  ? const Color(0xffffdf91)
                                  : AppColors.saffronText,
                            ),
                          )
                        else
                          Icon(
                            place.icon,
                            size: 14,
                            color: isDark
                                ? const Color(0xffffdf91)
                                : AppColors.saffronText,
                          ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            gameCopy(place.title),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppFonts.display(
                              Get.locale,
                              base: TextStyle(
                                color: isDark ? Colors.white : AppColors.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: active ? 13.5 : 12.8,
                                height: 1.15,
                              ),
                            ),
                          ),
                        ),
                        if (active) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              gameCopy(('Play', 'ಆಡಿ', 'खेलें')),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onGold,
                              ),
                            ),
                          ),
                        ],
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
