part of 'screen.dart';

/// Draws props and derives their active regions from the same scene crop.
class _TrailView {
  _TrailView(Size size, BoxFit fit)
    : frame = Alignment.center.inscribe(
        const Size(941, 1672) *
            (fit == BoxFit.cover
                ? math.max(size.width / 941, size.height / 1672)
                : math.min(size.width / 941, size.height / 1672)),
        Offset.zero & size,
      );

  final Rect frame;

  Rect at(double x, double y, double width, double height) => Rect.fromLTWH(
    frame.left + x * frame.width,
    frame.top + y * frame.height,
    width * frame.width,
    height * frame.height,
  );
}

const _portraitPlates = {
  'entrance',
  'clearing',
  'fork',
  'stream',
  'bench',
  'completion',
};

ImageProvider _trailImage(BuildContext context, String file) {
  final original = AssetImage('$_root$file.webp');
  if (!_portraitPlates.contains(file)) return original;
  final media = MediaQuery.of(context);
  final view = media.size;
  final wide = view.width >= 640 && view.aspectRatio > 1.12;
  final target =
      math.max(view.width * (wide ? .59 : 1), view.height * 941 / 1672) *
      media.devicePixelRatio;
  // Quantize dimensions so small viewport changes reuse the same decoding.
  final width = ((target / 96).ceil() * 96).clamp(384, 896);
  return ResizeImage.resizeIfNeeded(width, null, original);
}

Widget _art(String file, {BoxFit fit = BoxFit.fill}) => Builder(
  builder: (context) => Image(
    image: _trailImage(context, file),
    fit: fit,
    excludeFromSemantics: true,
  ),
);

Widget _position(Rect rect, Widget child) => Positioned.fromRect(
  key: child.key == null ? null : ValueKey(('trail-placement', child.key)),
  rect: rect,
  child: child,
);

class _TrailButton extends StatelessWidget {
  const _TrailButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.icon,
    this.leading,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;
  final IconData? icon;
  final IconData? leading;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(primary ? 13 : 23);
    final foreground = primary ? _ink : _paper;
    return Semantics(
      label: label,
      button: true,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: primary ? const Color(0xffe8b96d) : const Color(0xce243e30),
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: BorderSide(
            color: primary ? const Color(0xffffdc92) : const Color(0x66e8c88d),
          ),
        ),
        child: InkWell(
          excludeFromSemantics: true,
          borderRadius: shape,
          onTap: onPressed,
          focusColor: primary ? Colors.black26 : Colors.white30,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            padding: EdgeInsets.symmetric(
              horizontal: icon == null ? 15 : 12,
              vertical: 9,
            ),
            width: icon == null ? null : 48,
            child: icon == null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (leading != null) ...[
                        Icon(leading, size: 20, color: foreground),
                        const SizedBox(width: 7),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: foreground,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  )
                : Icon(icon, color: foreground, size: 23),
          ),
        ),
      ),
    );
  }
}

class _ObjectAction extends StatelessWidget {
  const _ObjectAction({
    super.key,
    required this.label,
    required this.onTap,
    this.highlight = false,
    this.onDrag,
    this.onRelease,
    this.onCancel,
    this.child,
  });

  final String label;
  final VoidCallback onTap;
  final bool highlight;
  final ValueChanged<double>? onDrag;
  final VoidCallback? onRelease;
  final VoidCallback? onCancel;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    return Semantics(
      label: label,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        excludeFromSemantics: true,
        onHorizontalDragUpdate: onDrag == null
            ? null
            : (event) => onDrag!(event.delta.dx),
        onHorizontalDragEnd: onRelease == null ? null : (_) => onRelease!(),
        onHorizontalDragCancel: onCancel,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            excludeFromSemantics: true,
            borderRadius: radius,
            onTap: onTap,
            splashColor: _gold.withValues(alpha: .22),
            focusColor: _gold.withValues(alpha: .30),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: highlight ? Border.all(color: _gold, width: 2.5) : null,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

extension _TrailPresentation on _ButterflyTrailScreenState {
  String get _hintLabel => _t(('Hint', 'ಸುಳಿವು', 'संकेत'));

  Widget _button(
    String id,
    String label,
    VoidCallback action, {
    bool primary = false,
    IconData? icon,
    IconData? leading,
  }) => _TrailButton(
    key: ValueKey('trail-$id'),
    label: label,
    onPressed: action,
    primary: primary,
    icon: icon,
    leading: leading,
  );

  Widget _trail() => LayoutBuilder(
    builder: (context, bounds) {
      final wide =
          bounds.maxWidth >= 640 && bounds.maxWidth / bounds.maxHeight > 1.12;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (wide)
            ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Color(0xb0183122),
                BlendMode.darken,
              ),
              child: _art('canopy-wide', fit: BoxFit.cover),
            ),
          if (wide)
            Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: bounds.maxWidth * .59,
                height: bounds.maxHeight,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    colors: [Colors.white, Colors.white, Colors.transparent],
                    stops: [0, .84, 1],
                  ).createShader(rect),
                  child: _animatedArt(),
                ),
              ),
            )
          else
            _animatedArt(),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: wide
                      ? const [
                          Color(0x0013271b),
                          Color(0x1013271b),
                          Color(0xdb14271d),
                        ]
                      : const [
                          Color(0x73183324),
                          Colors.transparent,
                          Colors.transparent,
                          Color(0xde14271d),
                        ],
                  stops: wide ? const [0, .48, .87] : const [0, .21, .70, 1],
                  begin: wide ? Alignment.centerLeft : Alignment.topCenter,
                  end: wide ? Alignment.centerRight : Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 5, 12, 0),
                  child: _header(),
                ),
                if (_step == _Step.entrance && !wide)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 16, 15, 0),
                    child: _entranceTitle(),
                  ),
                const Spacer(),
              ],
            ),
          ),
          if (!wide)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          bounds.maxHeight *
                          (_step == _Step.completion ? .47 : .37),
                    ),
                    child: SingleChildScrollView(child: _controls(wide)),
                  ),
                ),
              ),
            ),
          if (wide)
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: bounds.maxWidth * .40,
                child: SafeArea(
                  left: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 48, 20, 8),
                    child: SingleChildScrollView(child: _controls(wide)),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _header() => Row(
    children: [
      _button(
        'back',
        _t(('Back', 'ಹಿಂದಕ್ಕೆ', 'वापस')),
        _back,
        icon: Icons.arrow_back_rounded,
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: _step == _Step.entrance || _step == _Step.completion
                ? const SizedBox.shrink()
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: _ink,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: _line(
                          _t((
                            '$_discoveries of 2',
                            '2 ರಲ್ಲಿ $_discoveries',
                            '2 में से $_discoveries',
                          )),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      _button(
        'sound',
        _mute
            ? _t(('Turn sound on', 'ಧ್ವನಿ ಚಾಲೂ ಮಾಡಿ', 'ध्वनि चालू करें'))
            : _t(('Mute sound', 'ಧ್ವನಿ ನಿಲ್ಲಿಸಿ', 'ध्वनि बंद करें')),
        _toggleSound,
        icon: _mute ? Icons.volume_off_outlined : Icons.volume_up_outlined,
      ),
    ],
  );

  Widget _heading(String label, {double size = 29, Color color = _paper}) {
    final locale = Get.locale ?? Localizations.localeOf(context);
    final base = TextStyle(
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w700,
      height: 1.12,
      shadows: color == _paper
          ? const [Shadow(color: Colors.black87, blurRadius: 9)]
          : null,
    );
    return Text(
      label,
      textAlign: TextAlign.center,
      style: locale.languageCode == 'en'
          ? AppFonts.serif(base)
          : AppFonts.display(locale, base: base),
    );
  }

  Widget _line(String label, {Color color = _paper}) => Text(
    label,
    textAlign: TextAlign.center,
    style: Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: color, height: 1.34),
  );

  Widget _entranceTitle() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      LayoutBuilder(
        builder: (context, bounds) {
          final title = _t(_trailTitle);
          final words = title.split(' ');
          return Wrap(
            alignment: WrapAlignment.center,
            spacing: 9,
            children: [
              for (final word in words)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: bounds.maxWidth),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _heading(word, size: 37, color: _gold),
                  ),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 7),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(width: 27, child: Divider(color: _gold, height: 12)),
          const SizedBox(width: 8),
          Flexible(child: _line(_t(_trailSubtitle), color: _gold)),
          const SizedBox(width: 8),
          const SizedBox(width: 27, child: Divider(color: _gold, height: 12)),
        ],
      ),
    ],
  );

  Widget _fieldNote(_Study study, String place) => Expanded(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: SizedBox(
            width: 50,
            height: 43,
            child: _art(study.art, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 4),
        _line(_t(study.name), color: _gold),
        _line(place),
      ],
    ),
  );

  Widget _controls(bool wide) {
    final group = <Widget>[];
    final next = _t(('Continue', 'ಮುಂದುವರಿಸಿ', 'आगे बढ़ें'));
    switch (_step) {
      case _Step.entrance:
        if (wide) group.add(_entranceTitle());
        group.add(
          _button(
            'follow',
            _t((
              'Follow the butterfly',
              'ಚಿಟ್ಟೆಯ ಹಿಂದೆ ಹೋಗಿ',
              'तितली के पीछे चलें',
            )),
            () => _go(_Step.clearing),
            primary: true,
            leading: Icons.arrow_forward_rounded,
          ),
        );
        group.add(
          _button(
            'album',
            _t(_albumTitle),
            _openAlbum,
            leading: Icons.auto_stories_outlined,
          ),
        );
      case _Step.clearing:
      case _Step.root:
      case _Step.rootLatch:
      case _Step.stream:
        if (wide) group.add(_heading(_location));
        group.add(
          _button('hint', _hintLabel, () {
            if (_canAct && !_busy) _showHint(!_hint);
          }),
        );
        if (_hint) {
          group.add(Semantics(liveRegion: true, child: _line(_mechanicHint)));
        }
      case _Step.firstStudy:
      case _Step.rootStudy:
      case _Step.streamStudy:
        final topic = _step == _Step.firstStudy ? _Study.rabbit : _second;
        group.add(
          Semantics(
            liveRegion: true,
            child: Column(
              children: [
                _heading(_t(topic.name)),
                const SizedBox(height: 3),
                _line(
                  _observed
                      ? _t(topic.clue)
                      : _t((
                          'Look closely',
                          'ಹತ್ತಿರದಿಂದ ನೋಡಿ',
                          'ध्यान से देखें',
                        )),
                ),
              ],
            ),
          ),
        );
        group.add(
          _button(
            'next',
            next,
            () =>
                _go(_step == _Step.firstStudy ? _Step.fork : _Step.recognition),
            primary: true,
          ),
        );
      case _Step.fork:
        if (wide) {
          group.add(_heading(_t(('Choose a path', 'ಹಾದಿ ಆರಿಸಿ', 'राह चुनें'))));
        }
        if (_suggested case final suggested?) {
          group.add(
            _line(
              _t((
                'A new path awaits: ${_t(suggested.name)}',
                'ಹೊಸ ಹಾದಿ: ${_t(suggested.name)}',
                'एक नई राह: ${_t(suggested.name)}',
              )),
            ),
          );
        }
      case _Step.recognition:
        group.add(
          Semantics(
            liveRegion: _matched != null || _hint,
            child: _line(
              _matched == true
                  ? _t((
                      'You spotted the long ears.',
                      'ನೀವು ಉದ್ದನೆಯ ಕಿವಿಗಳನ್ನು ಕಂಡಿರಿ.',
                      'आपने लंबे कान पहचान लिए।',
                    ))
                  : _matched == false || _hint
                  ? _t(_Study.rabbit.clue)
                  : _t((
                      'Which shape matches?',
                      'ಯಾವ ಆಕಾರ ಹೊಂದುತ್ತದೆ?',
                      'कौन-सा आकार मिलता है?',
                    )),
            ),
          ),
        );
        group.add(
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              if (_matched != true)
                _button('hint', _hintLabel, () {
                  if (_canAct) _showHint(true);
                }),
              _button(
                'skip',
                _matched == true ? next : _t(('Skip', 'ಬಿಟ್ಟುಬಿಡಿ', 'छोड़ें')),
                () => _go(_Step.completion),
                primary: _matched == true,
              ),
            ],
          ),
        );
      case _Step.completion:
        final other = _unvisited;
        group.add(
          _heading(_t(('Trail complete', 'ಹಾದಿ ಪೂರ್ಣವಾಯಿತು', 'सफ़र पूरा हुआ'))),
        );
        group.add(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldNote(
                _Study.rabbit,
                _t(('First clearing', 'ಮೊದಲ ಬಯಲು', 'पहला पड़ाव')),
              ),
              const SizedBox(width: 8),
              _fieldNote(_second, _t(_chosen!.name)),
            ],
          ),
        );
        group.add(
          _button(
            'replay',
            other == null
                ? _t((
                    'Try another trail',
                    'ಮತ್ತೊಂದು ಹಾದಿ ಪ್ರಯತ್ನಿಸಿ',
                    'दूसरी राह आज़माएँ',
                  ))
                : _t((
                    'Explore ${_t(other.name)}',
                    '${_t(other.name)} ಅನ್ವೇಷಿಸಿ',
                    '${_t(other.name)} देखें',
                  )),
            _replay,
            primary: true,
          ),
        );
        group.add(
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              if (banyanFixtureReview)
                _button(
                  'fixture-grove',
                  _t(('Fixture grove review', 'ಮಾದರಿ ತೋಪು', 'उपवन नमूना')),
                  _openFixtureGrove,
                ),
              _button('album', _t(_albumTitle), _openAlbum),
              _button(
                'exit',
                _t(('Leave trail', 'ಹಾದಿಯಿಂದ ಹೊರಡಿ', 'राह से लौटें')),
                _exit,
              ),
            ],
          ),
        );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < group.length; i++) ...[
          if (i != 0) const SizedBox(height: 7),
          group[i],
        ],
      ],
    );
  }

  String get _location => switch (_step) {
    _Step.root || _Step.rootLatch => _t(_Bend.root.name),
    _Step.stream => _t(_Bend.stream.name),
    _ => _t(('First clearing', 'ಮೊದಲ ಬಯಲು', 'पहला पड़ाव')),
  };

  String get _mechanicHint => switch (_step) {
    _Step.root => _t((
      'Touch the handle on the copper screen.',
      'ತಾಮ್ರದ ಪರದೆಯ ಹಿಡಿಕೆಯನ್ನು ಮುಟ್ಟಿ.',
      'ताँबे के परदे का कुंडा छुएँ।',
    )),
    _Step.stream => _t((
      'Slide or tap the wooden knob.',
      'ಮರದ ಹಿಡಿಕೆಯನ್ನು ಜಾರಿಸಿ ಅಥವಾ ಮುಟ್ಟಿ.',
      'लकड़ी की घुंडी खिसकाएँ या छुएँ।',
    )),
    _ => _t((
      'Touch the latch between the shutters.',
      'ಎಲೆಗಳ ನಡುವಿನ ಕೀಲನ್ನು ಮುಟ್ಟಿ.',
      'पत्तियों के बीच की कुंडी छुएँ।',
    )),
  };

  // Rebuild moving props separately from the rest of the scene and HUD.
  Widget _animatedArt() => RepaintBoundary(
    child: LayoutBuilder(
      builder: (context, bounds) {
        final view = _TrailView(bounds.biggest, BoxFit.cover);
        final plate = _step == _Step.completion && _unvisited == _Bend.stream
            ? 'fork'
            : _step.plate;
        final still = _position(
          view.frame,
          RepaintBoundary(
            child: AnimatedSwitcher(
              duration: _reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 245),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, ?current],
              ),
              child: KeyedSubtree(key: ValueKey(plate), child: _art(plate)),
            ),
          ),
        );
        return AnimatedBuilder(
          animation: Listenable.merge([_motion, _ambient]),
          child: still,
          builder: (_, still) => Stack(
            clipBehavior: Clip.hardEdge,
            children: [still!, ..._sceneProps(view)],
          ),
        );
      },
    ),
  );

  Iterable<Widget> _sceneProps(_TrailView view) sync* {
    final pulse = _reduced ? 0.0 : math.sin(_ambient.value * math.pi);
    final value = _motion.value;
    switch (_step) {
      case _Step.entrance:
        yield _position(
          view.at(.38, .602, .24, .116),
          Transform.translate(
            offset: Offset(pulse * 13, -pulse * 13),
            child: Transform.rotate(
              angle: -.11 * pulse,
              child: Transform.scale(
                scaleX:
                    1 -
                    .18 * pulse * math.pow(math.sin(_ambient.value * 33), 2),
                child: _art('butterfly', fit: BoxFit.contain),
              ),
            ),
          ),
        );
        yield _hit(
          view.at(.365, .59, .27, .14),
          'butterfly',
          _t((
            'Follow the butterfly',
            'ಚಿಟ್ಟೆಯ ಹಿಂದೆ ಹೋಗಿ',
            'तितली के पीछे चलें',
          )),
          () => _go(_Step.clearing),
        );
      case _Step.fork:
        yield _forkPath(view, _Bend.root, .07);
        yield _forkPath(view, _Bend.stream, .555);
      case _Step.clearing:
      case _Step.firstStudy:
      case _Step.root:
      case _Step.rootLatch:
      case _Step.rootStudy:
      case _Step.stream:
      case _Step.streamStudy:
        yield* _fixtureProps(view, value, pulse);
        if (_step == _Step.firstStudy ||
            _step == _Step.rootStudy ||
            _step == _Step.streamStudy) {
          final stream = _step == _Step.streamStudy;
          final topic = _step == _Step.firstStudy ? _Study.rabbit : _second;
          final target = stream
              ? view.at(.20, .388, .57, .103)
              : view.at(.321, .392, .338, .294);
          yield _hit(
            target,
            'observe',
            _t(topic.clue),
            _observe,
            highlight: _observed,
          );
          if (!_observed) {
            final cue = Rect.fromCenter(
              center: target.bottomRight - const Offset(14, 12),
              width: 27,
              height: 27,
            );
            yield _position(
              cue,
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _ink,
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(BorderSide(color: _gold)),
                  ),
                  child: Icon(Icons.search, size: 16, color: _paper),
                ),
              ),
            );
          }
          if (_observed) {
            final point = switch (topic) {
              _Study.rabbit => view.at(.455, .439, .103, .068),
              _Study.squirrel => view.at(.37, .464, .09, .09),
              _Study.pebbles => view.at(.429, .414, .116, .050),
            };
            yield _position(
              point,
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xffae6633),
                      width: 2.5,
                    ),
                  ),
                ),
              ),
            );
          }
        }
      case _Step.recognition:
        yield _position(
          view.at(.35, .28, .31, .20),
          Semantics(
            label: _t((
              'Reference picture: a rabbit with long ears',
              'ಮಾದರಿ ಚಿತ್ರ: ಉದ್ದ ಕಿವಿಯ ಮೊಲ',
              'संदर्भ चित्र: लंबे कान वाला खरगोश',
            )),
            child: const SizedBox.expand(),
          ),
        );
        if (_hint) {
          yield _position(
            view.at(.369, .292, .27, .205),
            _art('rabbit', fit: BoxFit.contain),
          );
        }
        yield _hit(
          view.at(.09, .512, .374, .14),
          'rabbit',
          _t(('Long ears', 'ಉದ್ದನೆಯ ಕಿವಿಗಳು', 'लंबे कान')),
          () => _recognize(true),
          highlight: _matched == true,
        );
        yield _hit(
          view.at(.53, .512, .377, .14),
          'squirrel',
          _t(('Bushy tail', 'ದಟ್ಟವಾದ ಬಾಲ', 'घनी पूँछ')),
          () => _recognize(false),
          highlight: _matched == false,
        );
      case _Step.completion:
        break;
    }
  }

  Widget _forkPath(_TrailView view, _Bend bend, double x) => _position(
    view.at(x, .21, .37, .365),
    _ObjectAction(
      key: ValueKey('trail-${bend == _Bend.root ? 'root' : 'stream'}'),
      label: _t(bend.name),
      onTap: () => _choose(bend),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xee332d1d),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: _suggested == bend ? _gold : const Color(0x9ee9c184),
              width: _suggested == bend ? 2 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  bend == _Bend.root ? Icons.forest_outlined : Icons.waves,
                  color: _gold,
                  size: 16,
                ),
                const SizedBox(width: 5),
                Flexible(child: _line(_t(bend.name))),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _hit(
    Rect rect,
    String id,
    String label,
    VoidCallback tap, {
    bool highlight = false,
    ValueChanged<double>? onDrag,
    VoidCallback? onRelease,
    VoidCallback? onCancel,
  }) => _position(
    Rect.fromCenter(
      center: rect.center,
      width: math.max(rect.width, 58),
      height: math.max(rect.height, 58),
    ),
    _ObjectAction(
      key: ValueKey('trail-$id'),
      label: label,
      onTap: tap,
      onDrag: onDrag,
      onRelease: onRelease,
      onCancel: onCancel,
      highlight: highlight,
    ),
  );

  Widget _book() {
    final entry = _page == null ? null : _Study.values[_page!];
    return Stack(
      fit: StackFit.expand,
      children: [
        ColorFiltered(
          colorFilter: const ColorFilter.mode(
            Color(0x9911271c),
            BlendMode.darken,
          ),
          child: _art('entrance', fit: BoxFit.cover),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final wide = bounds.maxWidth > bounds.maxHeight * 1.20;
              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 22 : 14,
                  vertical: 6,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _button(
                          'back',
                          _t(('Back', 'ಹಿಂದಕ್ಕೆ', 'वापस')),
                          _back,
                          icon: Icons.arrow_back_rounded,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _heading(
                            _t(_albumTitle),
                            size: wide ? 23 : 28,
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 820),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xff6c5839),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xffb79759),
                                width: 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 20,
                                ),
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(8, 6, 8, 9),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(9),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xffdfbf87),
                                      _paper,
                                      Color(0xffebd19a),
                                    ],
                                    stops: [0, .1, 1],
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: entry == null
                                      ? _bookIndex(wide)
                                      : _bookPage(entry, wide),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (entry != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 7),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.center,
                          children: [
                            if (_page! > 0)
                              _button(
                                'page-prev',
                                _t((
                                  'Previous page',
                                  'ಹಿಂದಿನ ಪುಟ',
                                  'पिछला पन्ना',
                                )),
                                () => _turnPage(-1),
                                icon: Icons.chevron_left,
                              ),
                            _button(
                              'index',
                              _t(('Index', 'ವಿಷಯಸೂಚಿ', 'सूची')),
                              () => _setPage(null),
                            ),
                            if (_page! < _Study.values.length - 1)
                              _button(
                                'page-next',
                                _t(('Next page', 'ಮುಂದಿನ ಪುಟ', 'अगला पन्ना')),
                                () => _turnPage(1),
                                icon: Icons.chevron_right,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _bookIndex(bool wide) => SizedBox.expand(
    child: Flex(
      direction: wide ? Axis.horizontal : Axis.vertical,
      children: [
        for (final study in _Study.values)
          Expanded(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey('trail-study-${study.art}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => _setPage(study.index),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Flex(
                    direction: wide ? Axis.vertical : Axis.horizontal,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _art(study.art, fit: BoxFit.contain),
                      ),
                      const SizedBox(height: 5, width: 9),
                      Expanded(
                        flex: 2,
                        child: Center(
                          child: _heading(
                            _t(study.name),
                            size: 22,
                            color: _ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _bookPage(_Study study, bool wide) => GestureDetector(
    excludeFromSemantics: true,
    onHorizontalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      if (velocity.abs() > 80) _turnPage(velocity < 0 ? 1 : -1);
    },
    child: AnimatedSwitcher(
      duration: _reduced ? Duration.zero : const Duration(milliseconds: 210),
      child: Flex(
        key: ValueKey(study),
        direction: wide ? Axis.horizontal : Axis.vertical,
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: _art(study.art, fit: BoxFit.contain),
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _heading(_t(study.name), size: 31, color: _ink),
                    const SizedBox(height: 8),
                    _line(_t(study.clue), color: _ink),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SliderOpening extends CustomClipper<Rect> {
  const _SliderOpening(this.amount);
  final double amount;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * amount, size.height);
  @override
  bool shouldReclip(_SliderOpening oldClipper) => oldClipper.amount != amount;
}

class _WaterLight extends CustomPainter {
  const _WaterLight(this.pulse);
  final double pulse;
  @override
  void paint(Canvas canvas, Size size) {
    if (pulse == 0) return;
    final paint = Paint()
      ..color = _paper.withValues(alpha: pulse * .17)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final y = size.height * (.43 + .17 * i);
      final x = size.width * (.23 + .08 * i + .11 * pulse);
      canvas.drawLine(Offset(x, y), Offset(x + size.width * .22, y - 2), paint);
    }
  }

  @override
  bool shouldRepaint(_WaterLight oldDelegate) => oldDelegate.pulse != pulse;
}

@Preview(name: 'Butterfly Trail forest art', size: Size(390, 760))
Widget butterflyTrailArtPreview() => _art('entrance', fit: BoxFit.cover);
