import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/glossary_service.dart';
import '../theme/app_theme.dart';
import 'glossary_popup.dart';

/// Renders story text with any known glossary terms underlined and tappable.
/// Falls back to a plain [Text] when the passage contains no known terms, so
/// there's no cost for stories that don't use them.
class GlossaryText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  const GlossaryText({
    super.key,
    required this.text,
    required this.style,
    this.textAlign = TextAlign.start,
  });

  @override
  State<GlossaryText> createState() => _GlossaryTextState();
}

class _GlossaryTextState extends State<GlossaryText> {
  /// Recognizers must outlive build and be disposed by us, otherwise every
  /// rebuild leaks one per term.
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    final glossary = Get.find<GlossaryService>();
    final matches = glossary.findMatches(widget.text);

    if (matches.isEmpty) {
      return Text(
        widget.text,
        style: widget.style,
        textAlign: widget.textAlign,
      );
    }

    _disposeRecognizers();

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: widget.text.substring(cursor, m.start)));
      }
      final recognizer = TapGestureRecognizer()
        ..onTap = () => showGlossaryPopup(m.termId);
      _recognizers.add(recognizer);

      spans.add(
        TextSpan(
          text: m.matchedText,
          recognizer: recognizer,
          style: widget.style.copyWith(
            color: AppColors.maroon,
            fontWeight: FontWeight.w700,
            // Dotted underline: present enough to invite a tap, quiet enough
            // not to chop up the line while reading.
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dotted,
            decorationColor: AppColors.saffronDeep,
            decorationThickness: 1.6,
          ),
        ),
      );
      cursor = m.end;
    }
    if (cursor < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: widget.style, children: spans),
      textAlign: widget.textAlign,
    );
  }
}
