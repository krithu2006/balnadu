import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';

/// The Balnadu brand mark, set as text rather than artwork.
///
/// This replaces `assets/logo/name.png` — a 1942×809, ~1 MB PNG that was
/// scaled down into a 190×70 box on Home and a 68px-tall box on Discover.
/// Rendering it as type costs nothing in the bundle, stays crisp at any
/// density, and lets the mark follow the theme instead of being a fixed
/// gold bitmap that had to work on both cream and charcoal.
///
/// Lora is chosen deliberately from the app's existing type system. Baloo 2
/// ([AppFonts.display]) already carries the section headers, every card
/// title and the reader's prose; setting the wordmark in it too would make
/// the brand read as one more heading. Lora is the serif already used for
/// quotes, so the mark keeps its own voice without introducing a new family.
///
/// [AppColors.goldText] rather than [AppColors.gold]: it is the
/// contrast-tuned gold in both palettes — deep bronze on cream, bright gold
/// on charcoal — where flat `gold` would wash out on a light background.
class BalnaduWordmark extends StatelessWidget {
  /// Size of the mark. The default is tuned to sit as chrome beside a
  /// streak pill without dominating the screen: Lora is a wide face, and at
  /// 28 the word alone measured ~197pt, which left no room for the streak
  /// pill next to it on a 360pt phone.
  final double fontSize;

  const BalnaduWordmark({super.key, this.fontSize = 24});

  @override
  Widget build(BuildContext context) {
    // Depend on the inherited theme so the mark repaints when Light/Dark
    // changes, even though the colour itself resolves through AppColors.
    Theme.of(context);
    return Text(
      'Balnadu',
      maxLines: 1,
      softWrap: false,
      semanticsLabel: 'Balnadu',
      style: GoogleFonts.lora(
        textStyle: TextStyle(
          fontSize: fontSize,
          // Semi-bold: enough weight to read as a mark, short of the heavy
          // script it replaces.
          fontWeight: FontWeight.w600,
          color: AppColors.goldText,
          height: 1.1,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
