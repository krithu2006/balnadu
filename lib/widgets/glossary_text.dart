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
  final int? highlightSentenceStart;
  final int? highlightSentenceEnd;
  final int? highlightWordStart;
  final int? highlightWordEnd;

  const GlossaryText({
    super.key,
    required this.text,
    required this.style,
    this.textAlign = TextAlign.start,
    this.highlightSentenceStart,
    this.highlightSentenceEnd,
    this.highlightWordStart,
    this.highlightWordEnd,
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

    final hasHighlight =
        widget.highlightSentenceStart != null &&
        widget.highlightSentenceEnd != null &&
        widget.highlightWordStart != null &&
        widget.highlightWordEnd != null;
    if (matches.isEmpty && !hasHighlight) {
      return Text(
        widget.text,
        style: widget.style,
        textAlign: widget.textAlign,
      );
    }

    _disposeRecognizers();

    final boundaries = <int>{0, widget.text.length};
    for (final m in matches) {
      boundaries
        ..add(m.start)
        ..add(m.end);
    }
    if (hasHighlight) {
      boundaries
        ..add(widget.highlightSentenceStart!.clamp(0, widget.text.length))
        ..add(widget.highlightSentenceEnd!.clamp(0, widget.text.length))
        ..add(widget.highlightWordStart!.clamp(0, widget.text.length))
        ..add(widget.highlightWordEnd!.clamp(0, widget.text.length));
    }
    final sortedBoundaries = boundaries.toList()..sort();
    final spans = <InlineSpan>[];
    for (var i = 0; i < sortedBoundaries.length - 1; i++) {
      final start = sortedBoundaries[i];
      final end = sortedBoundaries[i + 1];
      if (start == end) continue;
      final match = matches.cast<dynamic>().firstWhere(
        (m) => m.start <= start && end <= m.end,
        orElse: () => null,
      );
      final inSentence =
          hasHighlight &&
          start < widget.highlightSentenceEnd! &&
          end > widget.highlightSentenceStart!;
      final inWord =
          hasHighlight &&
          start < widget.highlightWordEnd! &&
          end > widget.highlightWordStart!;
      var segmentStyle = widget.style;
      if (match != null) {
        segmentStyle = segmentStyle.copyWith(
          color: AppColors.maroon,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: AppColors.saffronDeep,
          decorationThickness: 1.6,
        );
      }
      if (inSentence) {
        segmentStyle = segmentStyle.copyWith(
          backgroundColor: AppColors.saffron.withValues(
            alpha: AppColors.isDark ? .25 : .24,
          ),
        );
      }
      if (inWord) {
        segmentStyle = segmentStyle.copyWith(
          backgroundColor: AppColors.saffronDeep.withValues(
            alpha: AppColors.isDark ? .60 : .42,
          ),
          fontWeight: FontWeight.w800,
        );
      }
      TapGestureRecognizer? recognizer;
      if (match != null) {
        recognizer = TapGestureRecognizer()
          ..onTap = () => showGlossaryPopup(match.termId);
        _recognizers.add(recognizer);
      }
      spans.add(
        TextSpan(
          text: widget.text.substring(start, end),
          recognizer: recognizer,
          style: segmentStyle,
        ),
      );
    }

    return Text.rich(
      TextSpan(style: widget.style, children: spans),
      textAlign: widget.textAlign,
    );
  }
}
