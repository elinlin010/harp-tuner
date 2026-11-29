import 'package:flutter/material.dart';

/// Text containing note names (e.g. "3A♭", "G2–E♭7 · E♭ maj") with every
/// ♭ / ♮ / ♯ set as a superscript at the top right of its letter, the way a
/// web page's `<sup>` does. Use it wherever a note name appears, the gauge's
/// big note included, so accidentals look the same everywhere in the app.
///
/// The glyphs come from the bundled `NoteAccidentals` font (a Noto Sans TC
/// subset) rather than whatever fallback font the platform picks, so they have
/// the same shape and metrics on iOS, Android and in tests. Each one is:
/// - shrunk to [accidentalScale] of the text size,
/// - trimmed of its full-width side bearings (the ink is only ~40–50% of the
///   advance), keeping a small gap either side,
/// - raised so its ink top sits just above the letters' cap top.
///   Aligning the glyph's em box instead drops ♯ too low: its ink sits lower
///   in the box than ♭'s.
///
/// An optional [subscript] (the gauge's octave, e.g. "4" in A♭₄) sits in the
/// same column as the last accidental: its left edge lines up with the
/// accidental's ink and its baseline with the letters' baseline. With no
/// accidental it takes the column an accidental would use.
///
/// [style] is merged over the ambient [DefaultTextStyle], so it also follows
/// an enclosing AnimatedDefaultTextStyle.
///
/// Text scaling: everything drawn inside a [WidgetSpan] (each accidental word,
/// accidental glyph and subscript) uses [TextScaler.noScaling], because Flutter
/// already scales a WidgetSpan's child by the ambient text scale. Scaling it
/// again would draw flat notes larger than naturals under accessibility sizes.
class NoteText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;

  /// Accidental size relative to the surrounding text.
  final double accidentalScale;

  /// Text set below the last accidental, in its column (see class docs).
  final String? subscript;

  /// Subscript size relative to the surrounding text.
  final double subscriptScale;

  /// Screen-reader label; defaults to [text] followed by [subscript].
  final String? semanticsLabel;

  static const fontFamily = 'NoteAccidentals';
  static const defaultAccidentalScale = 0.58;
  static const defaultSubscriptScale = 0.36;

  // Outfit's cap height and NoteAccidentals' line metrics, in em.
  static const _textCapHeight = 0.694;
  static const _accAscentShare = 1160 / (1160 + 288); // at height 1.0
  // Ink bounds of each glyph: (left, right) and top, in em (weight 400; the
  // other weights differ by <1%).
  static const _inkX = {
    '♭': (0.348, 0.741),
    '♮': (0.328, 0.678),
    '♯': (0.236, 0.760),
  };
  static const _inkTop = 0.818;
  // Ink top above the cap top, and the gap either side, as fractions of the
  // text size.
  static const _lift = 0.04;
  static const _gap = 0.03;

  static final _accidental = RegExp('[♭♮♯]');
  static final _word = RegExp(r'\S+|\s+');

  const NoteText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.accidentalScale = defaultAccidentalScale,
    this.subscript,
    this.subscriptScale = defaultSubscriptScale,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final sub = (subscript?.isEmpty ?? true) ? null : subscript;
    if (!_accidental.hasMatch(text) && sub == null) {
      return Text(text, style: style, textAlign: textAlign);
    }

    final size = base.fontSize ?? 14;
    final acc = size * accidentalScale;
    final accStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: acc,
      fontWeight: base.fontWeight,
      color: base.color,
      height: 1.0,
    );
    // Glyph baseline height above the text baseline, putting the ink top
    // _lift above the cap top.
    final raise = (_textCapHeight + _lift) * size - _inkTop * acc;
    final gap = _gap * size;

    // Subscript metrics: width, and its baseline from the top of its box.
    final subStyle = base.copyWith(fontSize: size * subscriptScale, height: 1.0);
    double subWidth = 0, subBaseline = 0;
    if (sub != null) {
      final tp = TextPainter(
        text: TextSpan(text: sub, style: subStyle),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling, // drawn inside a WidgetSpan
      )..layout();
      subWidth = tp.width;
      subBaseline = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      tp.dispose();
    }
    Widget subText() =>
        Text(sub!, style: subStyle, textScaler: TextScaler.noScaling);

    final matches = _accidental.allMatches(text).toList();
    final lastMatch = matches.isEmpty ? null : matches.last;

    // The raised box for one accidental, sitting on the baseline: as tall as
    // the raised ink, as wide as the ink plus the gaps. The glyph is placed
    // inside it by its ink. The subscript, if any, shares the last
    // accidental's column: same left ink edge, baseline on the box bottom
    // (= the text baseline).
    Widget accidentalBox(String glyph, bool withSub) {
      final (left, right) = _inkX[glyph]!;
      final boxHeight = raise + _inkTop * acc;
      final accWidth = (right - left) * acc + 2 * gap;
      return SizedBox(
        width: withSub && subWidth + 2 * gap > accWidth
            ? subWidth + 2 * gap
            : accWidth,
        height: boxHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: gap - left * acc,
              top: boxHeight - raise - _accAscentShare * acc,
              child: Text(glyph,
                  style: accStyle, textScaler: TextScaler.noScaling),
            ),
            if (withSub)
              Positioned(
                left: gap,
                top: boxHeight - subBaseline,
                child: subText(),
              ),
          ],
        ),
      );
    }

    // Each word holding an accidental ("3A♭", "A♭4", "5G–1E♭") is laid out as
    // one unbreakable piece, so a wrap can only fall between words and never
    // leaves a lone ♭ at the start of a line. Words without one stay text.
    final spans = <InlineSpan>[];
    for (final word in _word.allMatches(text)) {
      final wordMatches =
          matches.where((m) => m.start >= word.start && m.end <= word.end);
      if (wordMatches.isEmpty) {
        spans.add(TextSpan(text: word.group(0)));
        continue;
      }
      final parts = <InlineSpan>[];
      var start = word.start;
      for (final m in wordMatches) {
        if (m.start > start) {
          parts.add(TextSpan(text: text.substring(start, m.start)));
        }
        parts.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.aboveBaseline,
            baseline: TextBaseline.alphabetic,
            child: accidentalBox(
                m.group(0)!, sub != null && identical(m, lastMatch)),
          ),
        );
        start = m.end;
      }
      if (start < word.end) {
        parts.add(TextSpan(text: text.substring(start, word.end)));
      }
      // The word as its own non-wrapping paragraph, placed on the outer
      // baseline.
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Text.rich(
            TextSpan(style: base, children: parts),
            softWrap: false,
            textScaler: TextScaler.noScaling,
          ),
        ),
      );
    }
    if (sub != null && matches.isEmpty) {
      // No accidental: the subscript takes the column one would use.
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: gap),
            child: subText(),
          ),
        ),
      );
    }

    // Read as one label ("3A♭", "A♭4"), not as separate spans.
    return Semantics(
      label: semanticsLabel ?? '$text${sub ?? ''}',
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(style: base, children: spans),
          textAlign: textAlign,
        ),
      ),
    );
  }
}
