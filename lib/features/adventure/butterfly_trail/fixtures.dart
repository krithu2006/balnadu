part of 'screen.dart';

extension _TrailFixtures on _ButterflyTrailScreenState {
  Iterable<Widget> _fixtureProps(
    _TrailView view,
    double value,
    double pulse,
  ) sync* {
    switch (_step) {
      case _Step.clearing:
      case _Step.firstStudy:
      case _Step.root:
      case _Step.rootLatch:
      case _Step.rootStudy:
        final atRoot =
            _step == _Step.root ||
            _step == _Step.rootLatch ||
            _step == _Step.rootStudy;
        final revealed = _step == _Step.firstStudy || _step == _Step.rootStudy;
        final open = revealed
            ? 1.0
            : _step == _Step.root
            ? 0.0
            : value;
        final screen = _step == _Step.root ? value : 1.0;
        final doorSwing = ((open - .12) / .88).clamp(0.0, 1.0);
        final studyVisibility = (doorSwing * 4).clamp(0.0, 1.0);
        if (studyVisibility > 0) {
          yield _position(
            view.at(.321, .392, .338, .294),
            Opacity(
              opacity: studyVisibility,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: Color(0xff60361a),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x91481d0c),
                      offset: Offset(2, 4),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: _art(atRoot ? 'squirrel' : 'rabbit'),
                ),
              ),
            ),
          );
        }
        final rightLeaf = view.at(.475, .337, .317, .397);
        yield _hingedFixture(
          rightLeaf,
          'shutter-right',
          doorSwing,
          pivot: .958,
        );
        final leftLeaf = view.at(.16, .337, .317, .397);
        final latch = view.at(.416, .505, .128, .073);
        final turn = (open / .20).clamp(0.0, 1.0);
        yield _hingedFixture(
          leftLeaf,
          'shutter',
          doorSwing,
          pivot: .044,
          attachment: _position(
            latch.shift(-leftLeaf.topLeft),
            Transform.rotate(
              angle: -.28 * turn,
              alignment: Alignment.centerLeft,
              child: _art('latch', fit: BoxFit.contain),
            ),
          ),
        );
        if (atRoot) {
          yield _hingedFixture(
            view.at(.163, .333, .634, .414),
            'screen',
            screen,
            pivot: .086,
          );
        } else {
          yield _position(
            view.at(.62, .248, .105, .067),
            IgnorePointer(child: _art('butterfly', fit: BoxFit.contain)),
          );
        }
        if (_step == _Step.root) {
          yield _hit(
            view.at(.36, .465, .26, .145),
            'screen',
            _t((
              'Move the copper screen',
              'ತಾಮ್ರದ ಪರದೆ ಸರಿಸಿ',
              'ताँबे का परदा हटाएँ',
            )),
            () => unawaited(_work(_Step.root, _Step.rootLatch)),
            highlight: _hint,
          );
        } else if (_step == _Step.rootLatch || _step == _Step.clearing) {
          final from = _step;
          yield _hit(
            view.at(.374, .467, .23, .143),
            'latch',
            _t((
              'Open the leaf shutters',
              'ಎಲೆಯ ಕವಾಟ ತೆರೆಯಿರಿ',
              'पत्ती के पट खोलें',
            )),
            () => unawaited(
              _work(from, atRoot ? _Step.rootStudy : _Step.firstStudy),
            ),
            highlight: _hint,
          );
        }
      case _Step.stream:
      case _Step.streamStudy:
        final slide = _step == _Step.streamStudy ? 1.0 : value;
        yield _position(
          view.at(.76, .297, .22, .11),
          IgnorePointer(child: CustomPaint(painter: _WaterLight(pulse))),
        );
        final tray = view.at(.1339, .3894, .7056, .0981);
        yield _position(
          tray,
          ClipRect(
            clipper: _SliderOpening(slide),
            child: _art('pebbles-display'),
          ),
        );
        yield _position(
          tray,
          IgnorePointer(child: CustomPaint(painter: _TrayDivider(slide))),
        );
        // The center stays inside the rounded ends of the carved rail.
        const travel = .414;
        final knob = view.at(.236 + travel * slide, .535, .122, .068);
        yield _position(
          knob.deflate(knob.width * .10).shift(Offset(0, knob.height * .08)),
          const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0xb34c210c), blurRadius: 3)],
            ),
          ),
        );
        yield _position(knob, _art('knob'));
        if (_step == _Step.stream) {
          yield _hit(
            view.at(.197, .535, .602, .068),
            'slider',
            _t((
              'Slide the wooden knob',
              'ಮರದ ಹಿಡಿಕೆ ಜಾರಿಸಿ',
              'लकड़ी की घुंडी खिसकाएँ',
            )),
            () => unawaited(_work(_Step.stream, _Step.streamStudy)),
            highlight: _hint,
            onDrag: (delta) => _drag(delta / (view.frame.width * travel)),
            onRelease: _release,
            onCancel: _cancelDrag,
          );
        }
      default:
        break;
    }
  }
}

Widget _hingedFixture(
  Rect bounds,
  String art,
  double progress, {
  required double pivot,
  Widget? attachment,
}) {
  final alignment = Alignment(2 * pivot - 1, 0);
  final direction = pivot < .5 ? -1 : 1;
  final rotation = Matrix4.identity()
    ..setEntry(3, 2, .26 / bounds.width)
    ..rotateY(direction * progress * 1.28);
  return _position(
    bounds,
    IgnorePointer(
      child: Transform(
        alignment: alignment,
        transform: rotation,
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: const Offset(2, 3),
              child: ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Color(0x76411d0c),
                  BlendMode.srcIn,
                ),
                child: _art(art),
              ),
            ),
            _art(art),
            ?attachment,
          ],
        ),
      ),
    ),
  );
}

class _TrayDivider extends CustomPainter {
  const _TrayDivider(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    // Match the inset wooden tray's converging sides.
    final outline = Path()
      ..moveTo(size.width * .074, size.height * .014)
      ..lineTo(size.width * .903, size.height * .014)
      ..lineTo(size.width * .996, size.height)
      ..lineTo(0, size.height)
      ..close();
    final x = size.width * progress;
    final width = size.width * .016;
    canvas.save();
    canvas.clipPath(outline);
    canvas.drawRect(
      Rect.fromLTWH(x - width, 0, width * 2, size.height),
      Paint()..color = const Color(0x744b270d),
    );
    canvas.drawRect(
      Rect.fromLTWH(x - width / 2, 0, width, size.height),
      Paint()..color = const Color(0xffb17132),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrayDivider oldDelegate) =>
      oldDelegate.progress != progress;
}
