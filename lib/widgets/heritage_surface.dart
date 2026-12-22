import 'package:flutter/material.dart';

/// Original painted backgrounds with a transparent center for live content.
enum HeritagePainting {
  manuscript('heritage-manuscript'),
  garden('lotus-garden'),
  stone('carved-stone'),
  botanical('botanical-heritage'),
  profile('profile-folio'),
  inbox('inbox-sprig');

  const HeritagePainting(this.file);

  final String file;
}

class HeritageSurface extends StatelessWidget {
  const HeritageSurface(this.painting, {super.key, this.strength = 1});

  final HeritagePainting painting;
  final double strength;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: SizedBox.expand(
        child: painting == HeritagePainting.inbox
            ? Align(
                alignment: const Alignment(1, .78),
                child: LayoutBuilder(
                  builder: (context, constraints) => SizedBox(
                    width: (constraints.maxWidth * .43).clamp(0, 240),
                    child: _image(BoxFit.contain),
                  ),
                ),
              )
            : _image(BoxFit.cover),
      ),
    ),
  );

  Widget _image(BoxFit fit) => Image.asset(
    'assets/images/heritage_surfaces/${painting.file}.webp',
    fit: fit,
    cacheWidth: painting == HeritagePainting.inbox ? 410 : 720,
    opacity: AlwaysStoppedAnimation(strength),
    excludeFromSemantics: true,
  );
}
