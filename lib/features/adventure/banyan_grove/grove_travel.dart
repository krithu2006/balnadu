import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grove_atmosphere.dart';
import 'grove_butterfly.dart';
import 'grove_config.dart';
import 'grove_content.dart';
import 'grove_flora.dart';
import 'grove_flow_viewport.dart';
import 'grove_station_stage.dart';
import 'grove_widgets.dart';

/// Continuous 2.5D butterfly-guided forest travel scene bridging two learning
/// habitats (e.g. Rishabhanatha → Ajitanatha → Sambhavanatha → Abhinandananatha).
///
/// Features:
/// - Smooth horizontal parallax cross-pan from departing habitat plate into the
///   approaching habitat plate with drifting golden pollen & sunbeams.
/// - Articulated 3D-flapping butterfly travelling continuously along a curved
///   flower-lined path, responding gently to taps and swaying border flowers.
/// - Optional compact mid-journey delayed-recall card (taught-only, zero
///   punishment, never blocks arrival).
/// - 100% skippable at any instant — zero forced waits!
class ForestTravelScene extends StatefulWidget {
  const ForestTravelScene({
    super.key,
    required this.fromRecord,
    required this.toRecord,
    required this.allRecords,
    required this.exploredIds,
    required this.languageCode,
    required this.ambient,
    required this.reducedMotion,
    required this.wide,
    required this.onArrive,
  });

  final BanyanGroveRecord fromRecord;
  final BanyanGroveRecord toRecord;
  final List<BanyanGroveRecord> allRecords;
  final Set<String> exploredIds;
  final String languageCode;
  final Animation<double> ambient;
  final bool reducedMotion;
  final bool wide;
  final VoidCallback onArrive;

  @override
  State<ForestTravelScene> createState() => _ForestTravelSceneState();
}

class _ForestTravelSceneState extends State<ForestTravelScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _travel = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final ButterflyCompanionController _butterfly =
      ButterflyCompanionController(
        initialAnchor: const Offset(0.14, 0.44),
        behavior: ButterflyBehavior.guiding,
      );

  String? _recalledChoice;
  bool? _recallMatched;
  bool _arriving = false;

  String _t(GroveCopy copy) => groveText(copy, widget.languageCode);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.reducedMotion) {
        _travel.value = 1.0;
        _butterfly.resetTo(
          const Offset(0.84, 0.36),
          nextBehavior: ButterflyBehavior.waiting,
        );
      } else {
        _travel.forward(from: 0.0);
        _butterfly.guideTo(
          const Offset(0.82, 0.36),
          waypoints: const <Offset>[
            Offset(0.32, 0.30),
            Offset(0.54, 0.44),
            Offset(0.70, 0.29),
          ],
        );
      }
    });
  }

  @override
  void dispose() {
    _travel.dispose();
    _butterfly.dispose();
    super.dispose();
  }

  void _completeTravel() {
    if (_arriving) return;
    _arriving = true;
    _travel.stop();
    widget.onArrive();
  }

  @override
  Widget build(BuildContext context) {
    final fromBg = groveStationBgAsset(widget.fromRecord);
    final toBg = groveStationBgAsset(widget.toRecord);
    // Strict taught-only delayed recall: only show a recall pair when at least
    // 2 stations have already been explored (never flash an untaught animal!).
    final otherTaught = widget.allRecords
        .where(
          (r) =>
              r.id != widget.fromRecord.id && widget.exploredIds.contains(r.id),
        )
        .toList();
    final showRecall =
        otherTaught.isNotEmpty &&
        widget.exploredIds.contains(widget.fromRecord.id);
    final choices = showRecall
        ? <BanyanGroveRecord>[widget.fromRecord, otherTaught.first]
        : const <BanyanGroveRecord>[];
    if (widget.fromRecord.sequence.isEven && choices.length == 2) {
      choices.insert(0, choices.removeLast());
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Seamless parallax cross-dissolve from departing → approaching habitat
        // (no hard vertical edge seam!)
        AnimatedBuilder(
          animation: _travel,
          builder: (_, _) {
            final p = Curves.easeInOutCubic.transform(
              widget.reducedMotion ? 1.0 : _travel.value,
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                Transform.scale(
                  scale: widget.reducedMotion ? 1.0 : 1.0 + p * 0.22,
                  alignment: Alignment(0.84 - 1.68 * p, -0.25),
                  child: Image.asset(
                    fromBg,
                    cacheWidth: 960,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: Color(0xff1e4931)),
                  ),
                ),
                if (fromBg != toBg)
                  Opacity(
                    opacity: p.clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 1.23 - p * 0.23,
                      alignment: Alignment(-0.85 + 1.70 * p, -0.25),
                      child: Image.asset(
                        toBg,
                        cacheWidth: 960,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Color(0xff1e4931)),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        // A nearby flowering branch crosses the view faster than the terrain.
        if (!widget.reducedMotion)
          Positioned(
            left: -35,
            top: 0,
            width: 180,
            height: 120,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _travel,
                builder: (_, child) => Transform.translate(
                  offset: Offset(-_travel.value * 96, -_travel.value * 18),
                  child: child,
                ),
                child: Image.asset(
                  'assets/adventure/banyan_grove/flora_creeper.webp',
                  cacheWidth: 360,
                  excludeFromSemantics: true,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        // Soft sunlit scrim for crisp typography
        IgnorePointer(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x4a0f281b),
                  Color(0x0c0f281b),
                  Color(0x300d2418),
                  Color(0xb40a1d13),
                ],
                stops: [0, 0.28, 0.62, 1],
              ),
            ),
          ),
        ),
        SunbeamShaftsLayer(
          animation: widget.ambient,
          enabled: !widget.reducedMotion,
        ),
        AmbientPollenLayer(
          animation: widget.ambient,
          enabled: !widget.reducedMotion,
        ),
        // 2. Hide artificial curve during normal travel; render a faint dotted
        // guidance path only when accessibility navigation is explicitly enabled.
        if (MediaQuery.accessibleNavigationOf(context))
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _travel,
              builder: (_, _) => CustomPaint(
                painter: _TravelPathPainter(
                  progress: widget.reducedMotion ? 1.0 : _travel.value,
                ),
              ),
            ),
          ),
        // 3. Swaying foreground flowers along the travel path (butterfly can land!)
        InteractiveFloraLayer(
          specs: const <GroveFloraSpec>[
            GroveFloraSpec(
              id: 'trv_hibiscus',
              anchor: Offset(0.10, 0.66),
              kind: GroveFloraKind.pinkHibiscus,
              scale: 0.92,
              foreground: true,
              isPerch: true,
            ),
            GroveFloraSpec(
              id: 'trv_jasmine',
              anchor: Offset(0.50, 0.68),
              kind: GroveFloraKind.whiteJasmine,
              scale: 0.82,
              foreground: true,
              isPerch: true,
            ),
            GroveFloraSpec(
              id: 'trv_marigold',
              anchor: Offset(0.90, 0.64),
              kind: GroveFloraKind.yellowMarigold,
              scale: 0.90,
              foreground: true,
              isPerch: true,
            ),
            GroveFloraSpec(
              id: 'trv_spray',
              anchor: Offset(0.86, 0.38),
              kind: GroveFloraKind.leafySpray,
              scale: 0.95,
              foreground: true,
              occludesButterfly: true,
            ),
          ],
          ambient: widget.ambient,
          reducedMotion: widget.reducedMotion,
          foregroundOnly: true,
          flowerLabel: _t(('Garden flower', 'ಹೂವು', 'फूल')),
          foliageLabel: _t(('Foliage', 'ಎಲೆಗಳು', 'पत्तियाँ')),
          onFloraTap: (spec) {
            if (spec.isPerch) _butterfly.respondToFlower(spec.anchor);
          },
        ),
        // 4. Continuously travelling articulated butterfly with depth-aware scale
        AnimatedBuilder(
          animation: _travel,
          builder: (_, _) {
            final t = widget.reducedMotion ? 1.0 : _travel.value;
            final depthScale =
                0.76 + math.sin(t * math.pi) * 0.36; // closer mid-clearing!
            return ListenableBuilder(
              listenable: _butterfly,
              builder: (_, _) => ArticulatedButterfly(
                key: const ValueKey('grove-travel-butterfly'),
                anchor: _butterfly.anchor,
                waypoints: _butterfly.waypoints,
                flutter: widget.ambient,
                reducedMotion: widget.reducedMotion,
                behavior: _butterfly.behavior,
                size: (widget.wide ? 72 : 62) * depthScale,
                semanticsLabel: _t((
                  'Butterfly leading to ${_t(widget.toRecord.shortName)}',
                  '${_t(widget.toRecord.shortName)} ಕಡೆಗೆ ಕರೆದೊಯ್ಯುವ ಚಿಟ್ಟೆ',
                  '${_t(widget.toRecord.shortName)} की ओर ले जाती तितली',
                )),
                onTap: _completeTravel,
              ),
            );
          },
        ),
        // 5. Foreground occluding leafy spray (butterfly glides behind then emerges!)
        IgnorePointer(
          child: ExcludeSemantics(
            child: InteractiveFloraLayer(
              specs: const <GroveFloraSpec>[
                GroveFloraSpec(
                  id: 'trv_spray',
                  anchor: Offset(0.86, 0.38),
                  kind: GroveFloraKind.leafySpray,
                  scale: 0.95,
                  foreground: true,
                  occludesButterfly: true,
                ),
              ],
              ambient: widget.ambient,
              reducedMotion: widget.reducedMotion,
              occlusionOnly: true,
            ),
          ),
        ),
        // 6. Header caption + optional quick delayed-recall card + skippable Arrive CTA
        GroveFlowViewport(
          maxWidth: 620,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          gap: 12,
          body: (_, _) => Column(
            children: [
              Text(
                _t((
                  'Travelling through the grove',
                  'ತೋಪಿನ ಹಾದಿಯಲ್ಲಿ ಸಾಗೋಣ',
                  'उपवन की राह पर आगे बढ़ें',
                )),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: groveGoldBright,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 2,
                children: [
                  groveDisplayHeading(
                    context,
                    _t(widget.fromRecord.shortName),
                    size: widget.wide ? 21 : 22,
                    languageCode: widget.languageCode,
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: groveGoldBright,
                    size: 20,
                  ),
                  groveDisplayHeading(
                    context,
                    _t(widget.toRecord.shortName),
                    size: widget.wide ? 21 : 22,
                    languageCode: widget.languageCode,
                  ),
                ],
              ),
            ],
          ),
          footer: // Compact optional mid-journey delayed-recall card
          Container(
            constraints: const BoxConstraints(maxWidth: 430),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            decoration: BoxDecoration(
              color: const Color(0xb8102f20),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: groveGoldBright.withValues(alpha: 0.52),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showRecall) ...[
                  Text(
                    _t((
                      'Along the path: remember ${_t(widget.fromRecord.shortName)}’s emblem?',
                      'ಹಾದಿಯಲ್ಲಿ ನೆನಪಿಸಿಕೊಳ್ಳಿ: ${_t(widget.fromRecord.shortName)} ಲಾಂಛನ ಯಾವುದು?',
                      'रास्ते में याद करें: ${_t(widget.fromRecord.shortName)} का लांछन?',
                    )),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: grovePaper,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var i = 0; i < choices.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: _MiniRecallChoice(
                            record: choices[i],
                            languageCode: widget.languageCode,
                            selected: _recalledChoice == choices[i].id,
                            correct: _recallMatched == null
                                ? null
                                : choices[i].id == widget.fromRecord.id,
                            onTap: () => setState(() {
                              _recalledChoice = choices[i].id;
                              _recallMatched =
                                  choices[i].id == widget.fromRecord.id;
                            }),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (_recallMatched != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _recallMatched!
                          ? _t((
                              'Yes — ${_t(widget.fromRecord.lanchhana)}!',
                              'ಹೌದು — ${_t(widget.fromRecord.lanchhana)}!',
                              'हाँ — ${_t(widget.fromRecord.lanchhana)}!',
                            ))
                          : _t((
                              'It is the ${_t(widget.fromRecord.lanchhana)}. Ready ahead!',
                              'ಅದು ${_t(widget.fromRecord.lanchhana)}. ಮುಂದೆ ಸಾಗೋಣ!',
                              'वह ${_t(widget.fromRecord.lanchhana)} है। आगे चलें!',
                            )),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: groveGoldBright,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ] else
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _t((
                          'Follow the butterfly along the sunlit path toward ${_t(widget.toRecord.shortName)}.',
                          '${_t(widget.toRecord.shortName)} ತಾಣದತ್ತ ಚಿಟ್ಟೆಯೊಂದಿಗೆ ಸಾಗೋಣ.',
                          '${_t(widget.toRecord.shortName)} के पड़ाव की ओर तितली के साथ चलें।',
                        )),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: grovePaper,
                          fontSize: 14.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _t(
                          widget.fromRecord.sequence % 3 == 1
                              ? (
                                  'Every living being deserves kindness. Let’s explore gently without disturbing them.',
                                  'ಪ್ರತಿ ಜೀವಿಯೂ ದಯೆಗೆ ಅರ್ಹ. ಯಾರಿಗೂ ತೊಂದರೆ ಕೊಡದೆ ಶಾಂತವಾಗಿ ನೋಡೋಣ.',
                                  'हर जीव दया का पात्र है। किसी को परेशान किए बिना शांत होकर देखें।',
                                )
                              : widget.fromRecord.sequence % 3 == 2
                              ? (
                                  'Patience helps us notice gentle details all around us.',
                                  'ತಾಳ್ಮೆಯಿಂದ ನೋಡಿದರೆ ಸುತ್ತಲಿನ ಸಣ್ಣ ವಿವರಗಳೂ ಸ್ಪಷ್ಟವಾಗಿ ಕಾಣುತ್ತವೆ.',
                                  'धैर्य से देखने पर आसपास की छोटी-छोटी सुंदर बातें दिखाई देती हैं।',
                                )
                              : (
                                  'Let’s stay truthful, calm, and respectful as we learn.',
                                  'ಸತ್ಯ, ಶಾಂತಿ ಮತ್ತು ಗೌರವದೊಂದಿಗೆ ಕಲಿಯೋಣ.',
                                  'सच्चाई, शांति और सम्मान के साथ सीखते चलें।',
                                ),
                        ),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: groveGoldBright.withValues(alpha: 0.90),
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: GroveButton(
                    key: const ValueKey('grove-travel-arrive'),
                    label: _t((
                      'Arrive at ${_t(widget.toRecord.shortName)}',
                      '${_t(widget.toRecord.shortName)} ತಾಣಕ್ಕೆ ಬನ್ನಿ',
                      '${_t(widget.toRecord.shortName)} पर पहुँचें',
                    )),
                    primary: true,
                    leading: Icons.arrow_forward_rounded,
                    onPressed: _completeTravel,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniRecallChoice extends StatelessWidget {
  const _MiniRecallChoice({
    required this.record,
    required this.languageCode,
    required this.selected,
    required this.correct,
    required this.onTap,
  });

  final BanyanGroveRecord record;
  final String languageCode;
  final bool selected;
  final bool? correct;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderCol = correct == true && selected
        ? const Color(0xff9be7a8)
        : selected
        ? groveGoldBright
        : grovePaper.withValues(alpha: 0.35);
    return Material(
      color: const Color(0x88173b29),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: ValueKey('travel-recall-${record.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderCol, width: selected ? 2.0 : 1.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: Image.asset(
                  record.assetPath,
                  cacheWidth: 110,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.park_outlined,
                    color: groveGoldBright,
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  groveText(record.lanchhana, languageCode),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: grovePaper,
                    fontSize: 12.8,
                    height: 1.18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TravelPathPainter extends CustomPainter {
  const _TravelPathPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width * 0.08, size.height * 0.46)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.28,
        size.width * 0.56,
        size.height * 0.50,
        size.width * 0.90,
        size.height * 0.35,
      );
    canvas.drawPath(
      p,
      Paint()
        ..color = const Color(0x460b1d12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    final metrics = p.computeMetrics();
    for (final m in metrics) {
      final len = math.max(0.0, m.length * progress.clamp(0.0, 1.0));
      var dist = 0.0;
      while (dist < len) {
        final end = math.min(len, dist + 6.0);
        canvas.drawPath(
          m.extractPath(dist, end),
          Paint()
            ..color = const Color(0x66ffe8a8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
        dist += 16.0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TravelPathPainter old) =>
      old.progress != progress;
}
