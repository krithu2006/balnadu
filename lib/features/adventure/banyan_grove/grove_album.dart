import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'grove_atmosphere.dart';
import 'grove_content.dart';
import 'grove_flow_viewport.dart';
import 'grove_station_stage.dart';

/// Premium illustrated clothbound botanical reference book for Banyan Grove.
///
/// Features layered paper page edges, stitched binding cover, authentic central
/// gutter spine shadow, golden silk bookmark ribbon, 3D perspective page-turn
/// animation (honoring reduced-motion with instant `jumpToPage`), and a true
/// two-page open spread in landscape.
class GroveDiscoveryBook extends StatefulWidget {
  const GroveDiscoveryBook({
    super.key,
    required this.records,
    required this.languageCode,
    required this.initialIndex,
    required this.wide,
    required this.reducedMotion,
    required this.headingBuilder,
    required this.onRevisitStation,
    required this.revisitLabel,
    this.onPageChanged,
    required this.discovered,
    required this.recalled,
  });

  final List<BanyanGroveRecord> records;
  final bool Function(String id) discovered;
  final bool Function(String id) recalled;
  final String languageCode;
  final int initialIndex;
  final bool wide;
  final bool reducedMotion;
  final Widget Function(String text, {double size, Color color}) headingBuilder;
  final ValueChanged<int> onRevisitStation;
  final String revisitLabel;
  final ValueChanged<int>? onPageChanged;

  @override
  State<GroveDiscoveryBook> createState() => _GroveDiscoveryBookState();
}

class _GroveDiscoveryBookState extends State<GroveDiscoveryBook> {
  late final PageController _pager = PageController(
    initialPage: widget.initialIndex.clamp(
      0,
      math.max(0, widget.records.length - 1),
    ),
  );
  late int _currentIndex = widget.initialIndex.clamp(
    0,
    math.max(0, widget.records.length - 1),
  );
  double _pagePosition = 0;

  @override
  void initState() {
    super.initState();
    _pagePosition = _currentIndex.toDouble();
    _pager.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!mounted || !_pager.hasClients) return;
    final next = _pager.page;
    if (next != null && (next - _pagePosition).abs() > 0.001) {
      setState(() => _pagePosition = next);
    }
  }

  void _goToPage(int index) {
    if (!_pager.hasClients) return;
    final maxIdx = widget.records.isEmpty ? 0 : widget.records.length - 1;
    final target = index.clamp(0, maxIdx).toInt();
    if (target == _currentIndex && !_pager.position.isScrollingNotifier.value) {
      return;
    }
    if (widget.reducedMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)) {
      _pager.jumpToPage(target);
    } else {
      _pager.animateToPage(
        target,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pager.removeListener(_handleScroll);
    _pager.dispose();
    super.dispose();
  }

  String _roman(int n) => switch (n) {
    1 => 'I',
    2 => 'II',
    3 => 'III',
    4 => 'IV',
    _ => '$n',
  };

  @override
  Widget build(BuildContext context) {
    final reduce =
        widget.reducedMotion ||
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final total = widget.records.length;

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              widget.wide ? 18 : 12,
              4,
              widget.wide ? 18 : 12,
              6,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: widget.wide ? 820 : 480),
                child: _bookShell(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // PageView with gentle 3D spine-turn transform
                      PageView.builder(
                        controller: _pager,
                        itemCount: total,
                        onPageChanged: (index) {
                          if (!mounted) return;
                          setState(() => _currentIndex = index);
                          widget.onPageChanged?.call(index);
                        },
                        itemBuilder: (context, index) {
                          final rec = widget.records[index];
                          final delta = (index - _pagePosition).clamp(
                            -1.0,
                            1.0,
                          );
                          final page = widget.wide
                              ? _landscapeSpread(rec)
                              : _portraitFolio(rec);
                          if (reduce) return page;
                          final matrix = Matrix4.identity()
                            ..setEntry(3, 2, 0.0012)
                            ..rotateY(delta * 0.24);
                          final opacity = (1.0 - delta.abs() * 0.28).clamp(
                            0.65,
                            1.0,
                          );
                          return Opacity(
                            opacity: opacity,
                            child: Transform(
                              alignment: delta < 0
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              transform: matrix,
                              child: page,
                            ),
                          );
                        },
                      ),
                      // Woven golden silk bookmark ribbon draped at top
                      Positioned(
                        top: -2,
                        right: widget.wide ? 42 : 28,
                        child: IgnorePointer(
                          child: CustomPaint(
                            size: const Size(20, 42),
                            painter: _RibbonPainter(),
                          ),
                        ),
                      ),
                      // Gentle left/right corner page-turn buttons
                      if (_currentIndex > 0)
                        Positioned(
                          left: 4,
                          top: 0,
                          bottom: 0,
                          child: Align(
                            alignment: Alignment(0, widget.wide ? 0 : -0.49),
                            child: _TurnArrow(
                              key: const ValueKey('album-prev'),
                              icon: Icons.chevron_left_rounded,
                              label: groveText((
                                'Previous page',
                                'ಹಿಂದಿನ ಪುಟ',
                                'पिछला पृष्ठ',
                              ), widget.languageCode),
                              onTap: () => _goToPage(_currentIndex - 1),
                            ),
                          ),
                        ),
                      if (_currentIndex < total - 1)
                        Positioned(
                          right: 4,
                          top: 0,
                          bottom: 0,
                          child: Align(
                            alignment: Alignment(0, widget.wide ? 0 : -0.49),
                            child: _TurnArrow(
                              key: const ValueKey('album-next'),
                              icon: Icons.chevron_right_rounded,
                              label: groveText((
                                'Next page',
                                'ಮುಂದಿನ ಪುಟ',
                                'अगला पृष्ठ',
                              ), widget.languageCode),
                              onTap: () => _goToPage(_currentIndex + 1),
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
        // Stitched folio index tabs (48x48 touch targets)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < total; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Semantics(
                    button: true,
                    selected: i == _currentIndex,
                    label:
                        '${widget.records[i].sequence}. ${groveText(widget.records[i].shortName, widget.languageCode)}',
                    child: InkWell(
                      key: ValueKey('album-tab-$i'),
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => _goToPage(i),
                      child: AnimatedContainer(
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: i == _currentIndex
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xfff5cb7c),
                                    Color(0xffd79e4d),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          color: i == _currentIndex
                              ? null
                              : const Color(0xcc143625),
                          border: Border.all(
                            color: i == _currentIndex
                                ? groveGoldBright
                                : groveGold.withValues(alpha: 0.55),
                            width: i == _currentIndex ? 2.2 : 1.1,
                          ),
                          boxShadow: i == _currentIndex
                              ? const [
                                  BoxShadow(
                                    color: Color(0x66ffcf78),
                                    blurRadius: 12,
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: i == _currentIndex ? groveInk : grovePaper,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Wraps pages in a stitched emerald-leather clothbound book shell with
  /// stacked cream paper edges along the outer margin.
  Widget _bookShell({required Widget child}) => Container(
    padding: const EdgeInsets.fromLTRB(9, 8, 9, 11),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xff193c2d), Color(0xff234e3b), Color(0xff143023)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xffc9984f), width: 2.0),
      boxShadow: const [
        BoxShadow(
          color: Color(0xa005110b),
          blurRadius: 30,
          offset: Offset(0, 14),
        ),
      ],
    ),
    child: Container(
      // Outer stacked paper thickness edges
      padding: const EdgeInsets.fromLTRB(3, 2, 5, 4),
      decoration: BoxDecoration(
        color: const Color(0xffdfd0ad),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xffb8a074), width: 0.9),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xfffffaf0), Color(0xfff4e6c7), Color(0xfffbf4e4)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xffcdb688), width: 0.9),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    ),
  );

  /// True open two-page botanical spread for wide/landscape screens.
  Widget _landscapeSpread(BanyanGroveRecord rec) {
    final idx = widget.records.indexOf(rec);
    return Stack(
      fit: StackFit.expand,
      children: [
        Row(
          children: [
            // Left page: full botanical natural-history plate
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 16, 20, 14),
                child: Column(
                  children: [
                    Text(
                      '${groveText(('Plate', 'ಚಿತ್ರ', 'चित्र'), widget.languageCode)} ${_roman(rec.sequence)}',
                      style: TextStyle(
                        color: groveTeak.withValues(alpha: 0.72),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Opacity(
                                opacity: 0.22,
                                child: Image.asset(
                                  groveStationBgAsset(rec),
                                  cacheWidth: 420,
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Image.asset(
                              rec.assetPath,
                              cacheWidth: 640,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.park_outlined,
                                size: 48,
                                color: groveTeak,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      groveText(rec.lanchhana, widget.languageCode),
                      style: const TextStyle(
                        color: groveCopper,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Right page: stitched manuscript typography
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 28, 8),
                child: Center(
                  child: SingleChildScrollView(
                    child: _manuscriptBody(rec, idx, compact: true),
                  ),
                ),
              ),
            ),
          ],
        ),
        // Central binding gutter shadow crease
        Center(
          child: IgnorePointer(
            child: Container(
              width: 22,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    groveTeak.withValues(alpha: 0.16),
                    groveTeak.withValues(alpha: 0.28),
                    groveTeak.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                  stops: const [0, 0.35, 0.5, 0.65, 1],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Tall illustrated folio page for portrait phones.
  Widget _portraitFolio(BanyanGroveRecord rec) {
    final idx = widget.records.indexOf(rec);
    return Stack(
      fit: StackFit.expand,
      children: [
        // Subtle inner spine edge along the left border
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 14,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    groveTeak.withValues(alpha: 0.20),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        GroveFlowViewport(
          padding: const EdgeInsets.fromLTRB(26, 12, 26, 8),
          footer: _visitButton(idx),
          body: (context, viewport) => Column(
            children: [
              // Subtle botanical rule header
              Row(
                children: [
                  const Expanded(child: Divider(color: Color(0x66a56433))),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '${groveText(('Plate', 'ಚಿತ್ರ', 'चित्र'), widget.languageCode)} ${_roman(rec.sequence)} · ${idx + 1} / ${widget.records.length}',
                      style: TextStyle(
                        color: groveTeak.withValues(alpha: 0.78),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: Color(0x66a56433))),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height:
                    (viewport.maxHeight *
                            (MediaQuery.textScalerOf(context).scale(1) > 1.25
                                ? 0.32
                                : 0.44))
                        .clamp(112.0, 305.0),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Opacity(
                        opacity: 0.22,
                        child: Image.asset(
                          groveStationBgAsset(rec),
                          cacheWidth: 480,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Image.asset(
                        rec.assetPath,
                        cacheWidth: 720,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.park_outlined,
                          size: 56,
                          color: groveTeak,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _manuscriptBody(rec, idx, compact: false, showVisit: false),
            ],
          ),
        ),
      ],
    );
  }

  Widget _manuscriptBody(
    BanyanGroveRecord rec,
    int index, {
    required bool compact,
    bool showVisit = true,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '${groveText(banyanOrdinal(rec.sequence), widget.languageCode)} ${groveText(('Tirthankara', 'ತೀರ್ಥಂಕರರು', 'तीर्थंकर'), widget.languageCode)}',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: groveCopper,
          fontSize: compact ? 12.5 : 13.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      widget.headingBuilder(
        groveText(rec.name, widget.languageCode),
        size: compact ? 23 : 27,
        color: groveInk,
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: groveTeak.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: groveCopper.withValues(alpha: 0.35)),
        ),
        child: Text(
          '${groveText(('Lanchhana', 'ಲಾಂಛನ', 'लांछन'), widget.languageCode)} — ${groveText(rec.lanchhana, widget.languageCode)}',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: groveTeak,
            fontWeight: FontWeight.w800,
            fontSize: compact ? 14 : 15.5,
          ),
        ),
      ),
      SizedBox(height: compact ? 5 : 10),
      Text(
        groveText(rec.sentence, widget.languageCode),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: const Color(0xff231a12),
          fontSize: compact ? 13.5 : 16,
          height: compact ? 1.32 : 1.44,
        ),
      ),
      SizedBox(height: compact ? 5 : 10),
      const Divider(color: Color(0x449e5d2c)),
      const SizedBox(height: 3),
      Text(
        groveText(banyanAidDisclaimer, widget.languageCode),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: groveTeak.withValues(alpha: 0.80),
          fontStyle: FontStyle.italic,
          fontSize: compact ? 10.8 : 12.5,
          height: compact ? 1.24 : 1.32,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        groveText(
          widget.recalled(rec.id)
              ? (
                  'Recalled both ways',
                  'ಎರಡೂ ರೀತಿಯಲ್ಲಿ ನೆನಪಿಸಿಕೊಂಡಿದೆ',
                  'दोनों तरह से याद किया',
                )
              : widget.discovered(rec.id)
              ? ('Discovered', 'ಕಂಡುಹಿಡಿದಿದೆ', 'खोज पूरी हुई')
              : ('Ready to explore', 'ಅನ್ವೇಷಣೆಗೆ ಸಿದ್ಧ', 'खोजने के लिए तैयार'),
          widget.languageCode,
        ),
        key: ValueKey('album-progress-${rec.id}'),
        textAlign: TextAlign.center,
        style: const TextStyle(color: groveInk, fontWeight: FontWeight.w700),
      ),
      if (showVisit) _visitButton(index),
    ],
  );

  Widget _visitButton(int index) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: groveTeak,
      minimumSize: const Size(48, 48),
    ),
    onPressed: () => widget.onRevisitStation(index),
    icon: const Icon(Icons.explore_outlined, size: 19),
    label: Text(
      widget.revisitLabel,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
  );
}

class _TurnArrow extends StatelessWidget {
  const _TurnArrow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: groveTeak.withValues(alpha: 0.14),
        ),
        child: Icon(icon, color: groveTeak, size: 28),
      ),
    ),
  );
}

class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - 9)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(1.5, 2)),
      Paint()..color = const Color(0x3a261409),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xffb83f44), Color(0xff8e2b2f)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height - 10),
      Paint()
        ..color = const Color(0x70ffdf9e)
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter old) => false;
}
