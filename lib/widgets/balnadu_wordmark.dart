import 'package:flutter/material.dart';

/// The Balnadu brand mark: the cursive gold artwork, shared by Home and
/// Discover so the two can never drift apart.
///
/// The mark is deliberately the original `assets/logo/name.png` rather than
/// type set in one of the app's font families. The cursive form is the brand,
/// and regenerating it in Lora — even a well-behaved serif already in the
/// type system — produced a different mark rather than a smaller one.
///
/// What *did* need fixing was its scale. It used to be poured into a 190×70
/// box on Home, rendering ~168×70 and dominating the top of the screen. Here
/// it is bounded by [height] with [BoxFit.contain], landing at 120×50 —
/// about 29% down on both axes, with room to sit beside the streak counter
/// in every language.
///
/// To resize it, change [defaultHeight] alone: width follows from the
/// artwork's aspect ratio, so the mark can never be stretched. Note that a
/// 140-wide mark would need to be 58 tall at this aspect, not 50.
class BalnaduWordmark extends StatelessWidget {
  /// Height of the box the mark is fitted into. Width follows from the
  /// artwork's aspect ratio rather than being set independently.
  static const double defaultHeight = 50;

  /// The artwork's own aspect ratio (1942×809). Sizing the box to it means
  /// [BoxFit.contain] fills the box exactly, so the mark never sits in a
  /// pool of dead space that widens the pill around it.
  static const double _aspect = 1942 / 809;

  final double height;

  const BalnaduWordmark({super.key, this.height = defaultHeight});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: height * _aspect,
      child: Image.asset(
        'assets/logo/name.png',
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
        filterQuality: FilterQuality.high,
        semanticLabel: 'Balnadu',
      ),
    );
  }
}
