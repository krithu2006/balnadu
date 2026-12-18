part of 'screen.dart';

class _Symbol extends StatelessWidget {
  const _Symbol(this.item, {this.size, this.label});
  final Lanchhana item;
  final double? size;
  final String? label;

  @override
  Widget build(BuildContext context) => Image.asset(
    item.illustration,
    width: size,
    height: size,
    fit: BoxFit.contain,
    semanticLabel: label,
    excludeFromSemantics: label == null,
  );
}

class _ForestScene extends StatelessWidget {
  const _ForestScene({
    required this.art,
    required this.aspectRatio,
    required this.child,
    this.ambient = false,
  });
  final String art;
  final double aspectRatio;
  final Widget child;
  final bool ambient;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: aspectRatio,
    child: ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: Image.asset(
              '$_root$art.webp',
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          if (ambient) const _Butterfly(),
          child,
        ],
      ),
    ),
  );
}

class _Butterfly extends StatefulWidget {
  const _Butterfly();

  @override
  State<_Butterfly> createState() => _ButterflyState();
}

class _ButterflyState extends State<_Butterfly>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  bool _visible = false;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _active =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible =
        ModalRoute.isCurrentOf(context) != false &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    _update();
  }

  void _update() {
    if (_visible && _active) {
      if (!_clock.isAnimating) _clock.repeat();
    } else {
      _clock.stop();
      _clock.value = 0;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(painter: _ButterflyPainter(_clock)),
    ),
  );
}

class _ButterflyPainter extends CustomPainter {
  _ButterflyPainter(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final t = ((clock.value - .1) / .38).clamp(0.0, 1.0);
    final alpha = math.sin(t * math.pi);
    if (alpha < .01) return;
    canvas.translate(
      size.width * (.18 + .47 * t),
      size.height * (.45 - .20 * math.sin(t * math.pi)),
    );
    final flap = .5 + .5 * math.sin(clock.value * math.pi * 74).abs();
    final paint = Paint()
      ..color = const Color(0xffc88a49).withValues(alpha: alpha);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(-3 * flap, -1),
        width: 8 * flap,
        height: 8,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(3 * flap, -1), width: 8 * flap, height: 8),
      paint,
    );
    canvas.drawLine(
      const Offset(0, -3),
      const Offset(0, 4),
      Paint()..color = _ink.withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(_ButterflyPainter oldDelegate) =>
      oldDelegate.clock != clock;
}
