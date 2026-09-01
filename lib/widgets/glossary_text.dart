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

    final hasSentenceHighlight =
        widget.highlightSentenceStart != null &&
        widget.highlightSentenceEnd != null;
    final hasWordHighlight =
        hasSentenceHighlight &&
        widget.highlightWordStart != null &&
        widget.highlightWordEnd != null;
    if (matches.isEmpty && !hasSentenceHighlight) {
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
    if (hasSentenceHighlight) {
      boundaries
        ..add(widget.highlightSentenceStart!.clamp(0, widget.text.length))
        ..add(widget.highlightSentenceEnd!.clamp(0, widget.text.length));
    }
    if (hasWordHighlight) {
      boundaries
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
          hasSentenceHighlight &&
          start < widget.highlightSentenceEnd! &&
          end > widget.highlightSentenceStart!;
      final inWord =
          hasWordHighlight &&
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
          backgroundColor: AppColors.gold.withValues(
            alpha: AppColors.isDark ? .18 : .20,
          ),
        );
      }
      if (inWord) {
        segmentStyle = segmentStyle.copyWith(
          backgroundColor: Colors.transparent,
          fontWeight: FontWeight.w800,
        );
      }
      TapGestureRecognizer? recognizer;
      VoidCallback? wordOnTap;
      if (match != null) {
        if (inWord) {
          wordOnTap = () => showGlossaryPopup(match.termId);
        } else {
          recognizer = TapGestureRecognizer()
            ..onTap = () => showGlossaryPopup(match.termId);
          _recognizers.add(recognizer);
        }
      }
      final segmentText = widget.text.substring(start, end);
      if (inWord) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _KaraokeWord(
              key: ValueKey('karaoke-word-$start-$end'),
              text: segmentText,
              style: segmentStyle,
              onTap: wordOnTap,
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: segmentText,
            recognizer: recognizer,
            style: segmentStyle,
          ),
        );
      }
    }

    return Text.rich(
      TextSpan(style: widget.style, children: spans),
      textAlign: widget.textAlign,
    );
  }
}

/// Animates only the active word, keeping each progress update cheap even on
/// long pages. The scale is painted rather than laid out, so surrounding text
/// does not jump as karaoke advances.
class _KaraokeWord extends StatelessWidget {
  final String text;
  final TextStyle style;
  final VoidCallback? onTap;

  const _KaraokeWord({
    super.key,
    required this.text,
    required this.style,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.isDark ? AppColors.goldDeep : AppColors.gold;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 190),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        final fill = accent.withValues(
          alpha: (AppColors.isDark ? .46 : .50) * value,
        );
        return Transform.scale(
          scale: .98 + (.07 * value),
          alignment: Alignment.bottomCenter,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  fill.withValues(alpha: fill.a * .72),
                  fill,
                ],
              ),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: AppColors.saffronDeep.withValues(alpha: .38 * value),
                width: .7,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: .14 * value),
                  blurRadius: 5,
                  spreadRadius: .3,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Text(text, style: style),
      ),
    );
  }
}
