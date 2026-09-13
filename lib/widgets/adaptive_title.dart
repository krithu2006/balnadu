import 'package:flutter/material.dart';

/// Steps a title's font size down as the title gets longer.
///
/// Grapheme count, not code units, so a Devanagari or Kannada title is
/// measured in the characters a reader actually sees.
///
/// This is a coarse first pass and deliberately so — it keeps short titles at
/// full size instead of shrinking everything to the worst case. It is *not*
/// sufficient on its own: character count is a poor proxy for rendered width
/// across scripts, since "ಶ್ರವಣಬೆಳಗೊಳ" is seven graphemes but far wider than
/// seven Latin letters. Pair it with [OneLineTitle], which measures the real
/// thing and takes up the slack.
double adaptiveTitleFontSize(
  String text, {
  required double base,
  required double medium,
  required double small,
  int mediumAbove = 12,
  int smallAbove = 18,
}) {
  final length = text.characters.length;
  if (length <= mediumAbove) return base;
  if (length <= smallAbove) return medium;
  return small;
}

/// A title that is guaranteed to stay on one line.
///
/// Long single-word titles are the reason this exists. "Shravanabelagola" has
/// no space to break at, so a plain wrapping [Text] in a narrow column splits
/// it mid-word — the Home card showed "Shravanabel / agola". Flutter offers no
/// "shrink instead of breaking" mode, so the shrink has to be explicit.
///
/// [BoxFit.scaleDown] only ever reduces: a title that already fits is left at
/// the size [adaptiveTitleFontSize] chose, and only an overflowing one is
/// scaled, by exactly as much as it needs. Because it measures the laid-out
/// text rather than counting characters, it covers every script for free.
class OneLineTitle extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Alignment alignment;

  const OneLineTitle({
    super.key,
    required this.text,
    required this.style,
    this.alignment = Alignment.centerLeft,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(text, maxLines: 1, softWrap: false, style: style),
    );
  }
}
