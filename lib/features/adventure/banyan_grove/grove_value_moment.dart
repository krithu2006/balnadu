import 'dart:async';

import 'package:flutter/material.dart';

import 'grove_atmosphere.dart';
import 'grove_butterfly.dart';
import 'grove_content.dart';
import 'grove_widgets.dart';

/// Three gentle, non-quiz interactive Jain value moments embedded directly in
/// the forest adventure. Zero merit scores, zero forced timers, zero penalties,
/// and never attaches moral qualities to specific Tirthankaras.
enum GroveValueMomentKind { ahimsa, patience, compassion }

GroveValueMomentKind? valueMomentForRegion(String regionId) =>
    switch (regionId) {
      banyanFirstRegionId => GroveValueMomentKind.ahimsa,
      'forest-region-02' => GroveValueMomentKind.patience,
      'forest-region-04' => GroveValueMomentKind.compassion,
      _ => null,
    };

GroveCopy valueMomentTitle(GroveValueMomentKind kind) => switch (kind) {
  GroveValueMomentKind.ahimsa => (
    'Ahimsa · Kindness',
    'ಅಹಿಂಸೆ · ದಯೆ',
    'अहिंसा · दया',
  ),
  GroveValueMomentKind.patience => (
    'Patience · Quiet Observation',
    'ತಾಳ್ಮೆ · ಶಾಂತ ವೀಕ್ಷಣೆ',
    'धैर्य · शांत अवलोकन',
  ),
  GroveValueMomentKind.compassion => (
    'Compassion · Care for Nature',
    'ಕರುಣೆ · ಪ್ರಕೃತಿಯ ಆರೈಕೆ',
    'करुणा · प्रकृति की देखभाल',
  ),
};

GroveCopy valueMomentPrompt(GroveValueMomentKind kind) => switch (kind) {
  GroveValueMomentKind.ahimsa => (
    'A tiny ladybug is resting on this leaf. Gently slide the fallen twig aside without disturbing it.',
    'ಒಂದು ಚಿಕ್ಕ ಹುಳು ಈ ಎಲೆಯ ಮೇಲೆ ವಿಶ್ರಮಿಸುತ್ತಿದೆ. ಅದಕ್ಕೆ ತೊಂದರೆ ಕೊಡದೆ ಒಣ ಕೊಂಬೆಯನ್ನು ನಿಧಾನವಾಗಿ ಪಕ್ಕಕ್ಕೆ ಸರಿಸಿ.',
    'एक नन्हा कीट इस पत्ती पर आराम कर रहा है। उसे बिना परेशान किए सूखी टहनी को धीरे से किनारे हटाएँ।',
  ),
  GroveValueMomentKind.patience => (
    'Hold gently on the pond — or tap Wait quietly — so the ripples settle and the lotus can open.',
    'ಕೊಳದಲ್ಲಿ ನಿಧಾನವಾಗಿ ಕೈ ಇಡಿ ಅಥವಾ ಶಾಂತವಾಗಿ ಕಾಯಿರಿ ಒತ್ತಿ — ಅಲೆಗಳು ಶಾಂತವಾದಾಗ ಕಮಲ ಅರಳುತ್ತದೆ.',
    'तालाब पर धीरे से उँगली रखें या शांत रहें दबाएँ — लहरें शांत होते ही कमल खिल उठेगा।',
  ),
  GroveValueMomentKind.compassion => (
    'This little sprout feels warm in the bright sun. Slide or tap the broad leaf to give it gentle shade.',
    'ಈ ಚಿಕ್ಕ ಸಸಿಗೆ ಬಿಸಿಲು ಹೆಚ್ಚಾಗಿದೆ. ಅದಕ್ಕೆ ನೆರಳು ನೀಡಲು ದೊಡ್ಡ ಎಲೆಯನ್ನು ನಿಧಾನವಾಗಿ ಸರಿಸಿ ಅಥವಾ ಮುಟ್ಟಿ.',
    'इस नन्हे पौधे को तेज़ धूप लग रही है। इसे हल्की छाया देने के लिए बड़ा पत्ता धीरे से सरकाएँ या छुएँ।',
  ),
};

GroveCopy valueMomentAction(GroveValueMomentKind kind) => switch (kind) {
  GroveValueMomentKind.ahimsa => (
    'Move twig gently',
    'ಕೊಂಬೆ ನಿಧಾನವಾಗಿ ಸರಿಸಿ',
    'टहनी धीरे हटाएँ',
  ),
  GroveValueMomentKind.patience => (
    'Wait quietly',
    'ಶಾಂತವಾಗಿ ಕಾಯಿರಿ',
    'शांत रहें',
  ),
  GroveValueMomentKind.compassion => (
    'Shade gently',
    'ನೆರಳು ನೀಡಿ',
    'छाया दें',
  ),
};

GroveCopy valueMomentReflection(GroveValueMomentKind kind) => switch (kind) {
  GroveValueMomentKind.ahimsa => (
    'Thank you! Every living being deserves kindness. When we move gently, we help keep others safe.',
    'ಧನ್ಯವಾದಗಳು! ಪ್ರತಿ ಜೀವಿಯೂ ದಯೆಗೆ ಅರ್ಹ. ನಾವು ನಿಧಾನವಾಗಿ ನಡೆದರೆ ಎಲ್ಲರೂ ಸುರಕ್ಷಿತವಾಗಿರುತ್ತಾರೆ.',
    'धन्यवाद! हर जीव दया का पात्र है। धीरे और सावधानी से चलने से सभी सुरक्षित रहते हैं।',
  ),
  GroveValueMomentKind.patience => (
    'Look closely — when we slow down and stay patient, small wonders unfold right in front of us.',
    'ನೋಡಿ — ನಾವು ಶಾಂತವಾಗಿ ಮತ್ತು ತಾಳ್ಮೆಯಿಂದ ಕಾದಾಗ ಸುತ್ತಲಿನ ಸಣ್ಣ ಅದ್ಭುತಗಳೂ ಸುಂದರವಾಗಿ ಕಾಣುತ್ತವೆ.',
    'देखिए — जब हम शांत और धैर्यवान रहते हैं, तो छोटी-छोटी सुंदर बातें अपने आप दिखाई देती हैं।',
  ),
  GroveValueMomentKind.compassion => (
    'Wonderful care! Even a small act of compassion helps living things around us grow and stay calm.',
    'ಅದ್ಭುತ ಆರೈಕೆ! ಒಂದು ಚಿಕ್ಕ ಕರುಣೆಯ ಕೆಲಸವೂ ನಮ್ಮ ಸುತ್ತಲಿನ ಜೀವಿಗಳಿಗೆ ನೆಮ್ಮದಿ ನೀಡುತ್ತದೆ.',
    'बहुत सुंदर देखभाल! थोड़ी-सी करुणा और ध्यान से हमारे आसपास की हर चीज़ खुश और स्वस्थ रहती है।',
  ),
};

/// Modal overlay presenting a compact, interactive natural value moment with
/// zero punishment, optional drag/hold/tap, and an immediate skip option.
Future<void> showGroveValueMomentSheet({
  required BuildContext context,
  required GroveValueMomentKind kind,
  required String languageCode,
  required Animation<double> ambient,
  required bool reducedMotion,
  VoidCallback? onCompleted,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0xb007160d),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: _GroveValueMomentCard(
        kind: kind,
        languageCode: languageCode,
        ambient: ambient,
        reducedMotion: reducedMotion,
        onDone: (completed) {
          if (completed) onCompleted?.call();
          Navigator.of(ctx).pop();
        },
      ),
    ),
  );
}

class _GroveValueMomentCard extends StatefulWidget {
  const _GroveValueMomentCard({
    required this.kind,
    required this.languageCode,
    required this.ambient,
    required this.reducedMotion,
    required this.onDone,
  });

  final GroveValueMomentKind kind;
  final String languageCode;
  final Animation<double> ambient;
  final bool reducedMotion;
  final ValueChanged<bool> onDone;

  @override
  State<_GroveValueMomentCard> createState() => _GroveValueMomentCardState();
}

class _GroveValueMomentCardState extends State<_GroveValueMomentCard> {
  double _progress = 0.0;
  bool _completed = false;
  Timer? _holdTimer;

  String _t(GroveCopy copy) => groveText(copy, widget.languageCode);

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _complete() {
    if (_completed) return;
    _holdTimer?.cancel();
    setState(() {
      _progress = 1.0;
      _completed = true;
    });
  }

  void _startHold() {
    if (_completed || widget.kind != GroveValueMomentKind.patience) return;
    if (widget.reducedMotion) {
      _complete();
      return;
    }
    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(const Duration(milliseconds: 45), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final next = (_progress + 0.045).clamp(0.0, 1.0);
      if (next >= 1.0) {
        _complete();
      } else {
        setState(() => _progress = next);
      }
    });
  }

  void _stopHold() {
    _holdTimer?.cancel();
    // Never punish releasing early — gently hold current calmness.
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xf2123222), Color(0xf40d2318)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: groveGoldBright.withValues(alpha: 0.62),
          width: 1.5,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xaa030c07),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  kind == GroveValueMomentKind.ahimsa
                      ? Icons.volunteer_activism_outlined
                      : kind == GroveValueMomentKind.patience
                      ? Icons.water_drop_outlined
                      : Icons.eco_outlined,
                  color: groveGoldBright,
                  size: 19,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    _t(valueMomentTitle(kind)),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: groveGoldBright,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Tactile interactive miniature scene
            SizedBox(
              height: 196,
              width: double.infinity,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _interactiveScene(kind),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: widget.reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              child: Text(
                _completed
                    ? _t(valueMomentReflection(kind))
                    : _t(valueMomentPrompt(kind)),
                key: ValueKey(_completed),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _completed ? const Color(0xffdff4dc) : grovePaper,
                  fontSize: 14.5,
                  height: 1.38,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                if (!_completed) ...[
                  GroveButton(
                    key: ValueKey('value-action-${kind.name}'),
                    label: _t(valueMomentAction(kind)),
                    primary: true,
                    compact: true,
                    leading: Icons.touch_app_rounded,
                    onPressed: _complete,
                  ),
                  GroveButton(
                    key: const ValueKey('value-skip'),
                    label: _t(('Skip', 'ಬಿಡಿ', 'छोड़ें')),
                    compact: true,
                    onPressed: () => widget.onDone(false),
                  ),
                ] else
                  GroveButton(
                    key: const ValueKey('value-continue'),
                    label: _t(banyanContinueLabel),
                    primary: true,
                    compact: true,
                    leading: Icons.arrow_forward_rounded,
                    onPressed: () => widget.onDone(true),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _interactiveScene(GroveValueMomentKind kind) {
    final dur = widget.reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 520);
    return switch (kind) {
      GroveValueMomentKind.ahimsa => GestureDetector(
        key: const ValueKey('value-scene-ahimsa'),
        onHorizontalDragUpdate: (d) {
          if (_completed) return;
          final next = (_progress + d.delta.dx.abs() / 110).clamp(0.0, 1.0);
          if (next >= 0.92) {
            _complete();
          } else {
            setState(() => _progress = next);
          }
        },
        onTap: _complete,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff2c5d3a), Color(0xff1c3d26)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              // Smooth sunlit stepping stone
              Center(
                child: Container(
                  width: 122,
                  height: 66,
                  margin: const EdgeInsets.only(top: 56),
                  decoration: BoxDecoration(
                    color: const Color(0xffbfa984),
                    borderRadius: BorderRadius.circular(36),
                    border: Border.all(color: const Color(0xff8e7a58), width: 2),
                  ),
                ),
              ),
              // Resting green leaf + ladybug (stays completely calm & safe!)
              Positioned(
                left: 52,
                top: 44,
                child: CustomPaint(
                  size: const Size(124, 96),
                  painter: _LeafLadybugPainter(),
                ),
              ),
              // Dry twig gently slides out of the way when dragged/tapped
              AnimatedPositioned(
                duration: dur,
                curve: Curves.easeOutCubic,
                left: 112 + _progress * 116,
                top: 84 + _progress * 16,
                child: Transform.rotate(
                  angle: -0.22 + _progress * 0.45,
                  child: Container(
                    width: 112,
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xff7f5832),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xff4e3218)),
                    ),
                  ),
                ),
              ),
              // Butterfly companion celebrates gently once path is safe
              IgnorePointer(
                child: ArticulatedButterfly(
                  anchor: _completed
                      ? const Offset(0.76, 0.30)
                      : const Offset(0.22, 0.24),
                  flutter: widget.ambient,
                  reducedMotion: widget.reducedMotion,
                  behavior: _completed
                      ? ButterflyBehavior.waiting
                      : ButterflyBehavior.guiding,
                  size: 48,
                ),
              ),
            ],
          ),
        ),
      ),
      GroveValueMomentKind.patience => GestureDetector(
        key: const ValueKey('value-scene-patience'),
        onLongPressStart: (_) => _startHold(),
        onLongPressEnd: (_) => _stopHold(),
        onTapDown: (_) => _startHold(),
        onTapUp: (_) => _stopHold(),
        onTapCancel: _stopHold,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff2e6b72), Color(0xff18424a)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              CustomPaint(
                size: Size.infinite,
                painter: _CalmPondPainter(progress: _progress),
              ),
              Center(
                child: AnimatedScale(
                  scale: 0.70 + _progress * 0.38,
                  duration: dur,
                  curve: Curves.easeOutBack,
                  child: Image.asset(
                    'assets/adventure/banyan_grove/flora_lotus.webp',
                    width: 108,
                    height: 108,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.local_florist_rounded,
                      size: 62,
                      color: Color(0xfff49eb0),
                    ),
                  ),
                ),
              ),
              // Gentle stillness progress bar along the bottom edge
              Positioned(
                left: 24,
                right: 24,
                bottom: 12,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 6,
                    backgroundColor: grovePaper.withValues(alpha: 0.2),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      groveGoldBright,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      GroveValueMomentKind.compassion => GestureDetector(
        key: const ValueKey('value-scene-compassion'),
        onHorizontalDragUpdate: (d) {
          if (_completed) return;
          final next = (_progress + d.delta.dx.abs() / 110).clamp(0.0, 1.0);
          if (next >= 0.92) {
            _complete();
          } else {
            setState(() => _progress = next);
          }
        },
        onTap: _complete,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _completed
                  ? const [Color(0xff4a7b4c), Color(0xff23492c)]
                  : const [Color(0xff9b7f3e), Color(0xff344e2b)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              // Warm sun corner
              Positioned(
                right: 18,
                top: 14,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xffffe28a).withValues(
                      alpha: _completed ? 0.55 : 0.92,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xffffd86a).withValues(alpha: 0.45),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                ),
              ),
              // Sprout perks upright as shade moves overhead
              Positioned(
                left: 0,
                right: 0,
                bottom: 22,
                child: Center(
                  child: AnimatedRotation(
                    turns: _completed ? 0.0 : -0.075 * (1 - _progress),
                    alignment: Alignment.bottomCenter,
                    duration: dur,
                    child: Icon(
                      Icons.spa_rounded,
                      size: 74,
                      color: Color.lerp(
                        const Color(0xff9ba85a),
                        const Color(0xff8be391),
                        _progress,
                      ),
                    ),
                  ),
                ),
              ),
              // Broad cool shade leaf glides gently over sprout
              AnimatedPositioned(
                duration: dur,
                curve: Curves.easeOutCubic,
                left: 16 + _progress * 108,
                top: 28 + _progress * 16,
                child: Transform.rotate(
                  angle: -0.35 + _progress * 0.25,
                  child: Icon(
                    Icons.eco_rounded,
                    size: 76,
                    color: const Color(0xff3d8550).withValues(alpha: 0.94),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    };
  }
}

class _LeafLadybugPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leaf = Path()
      ..moveTo(10, 62)
      ..quadraticBezierTo(52, 8, 114, 24)
      ..quadraticBezierTo(84, 84, 10, 62);
    canvas.drawPath(leaf, Paint()..color = const Color(0xff529b59));
    canvas.drawLine(
      const Offset(18, 60),
      const Offset(102, 29),
      Paint()
        ..color = const Color(0xff9ad88c)
        ..strokeWidth = 2.2,
    );
    // Tiny resting ladybug — calm, dignified, undisturbed
    canvas.drawCircle(
      const Offset(66, 46),
      11,
      Paint()..color = const Color(0xffc94032),
    );
    canvas.drawCircle(
      const Offset(55, 44),
      5.2,
      Paint()..color = const Color(0xff231f1b),
    );
    canvas.drawLine(
      const Offset(60, 46),
      const Offset(77, 46),
      Paint()
        ..color = const Color(0xff231f1b)
        ..strokeWidth = 1.4,
    );
    for (final pt in const [
      Offset(63, 40),
      Offset(71, 41),
      Offset(64, 52),
      Offset(72, 51),
    ]) {
      canvas.drawCircle(pt, 2.0, Paint()..color = const Color(0xff231f1b));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CalmPondPainter extends CustomPainter {
  const _CalmPondPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rippleStrength = (1.0 - progress).clamp(0.0, 1.0);
    for (var i = 1; i <= 3; i++) {
      final r = 34.0 + i * 26.0 + (progress * 10);
      canvas.drawOval(
        Rect.fromCenter(center: center, width: r * 2.2, height: r * 1.15),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 + rippleStrength * 1.6
          ..color = const Color(0xffb5eef2).withValues(
            alpha: 0.14 + rippleStrength * 0.34,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalmPondPainter old) =>
      old.progress != progress;
}
