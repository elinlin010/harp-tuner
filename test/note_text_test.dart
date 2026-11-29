import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/widgets/note_text.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

Iterable<Text> _accidentalGlyphs(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .where((t) => t.style?.fontFamily == NoteText.fontFamily);

void main() {
  testWidgets('text scale applies once, to flat and natural notes alike',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: const Scaffold(
          body: Column(children: [
            NoteText('4G', style: TextStyle(fontSize: 20, height: 1)),
            NoteText('3A♭', style: TextStyle(fontSize: 20, height: 1)),
          ]),
        ),
      ),
    ));
    final natural = tester.getRect(find.text('4G'));
    final flatWord = tester.getRect(find.byWidgetPredicate((w) =>
        w is RichText && !w.softWrap && w.text.toPlainText() == '3A\uFFFC'));
    expect(natural.height, closeTo(26, 0.5)); // 20 × 1.3
    expect(flatWord.height, closeTo(natural.height, 0.5));
  });

  testWidgets('a wrap never separates an accidental from its letter',
      (tester) async {
    const text = 'e.g. A♭4 instead of the harp register 3A♭';
    for (var w = 120.0; w <= 420; w += 4) {
      await tester.pumpWidget(_wrap(SizedBox(
        width: w,
        child: const NoteText(text, style: TextStyle(fontSize: 14)),
      )));
      // Each word holding an accidental is one non-wrapping piece, laid out
      // on a single line, with the ♭ right after its letter.
      for (final word in ['A\uFFFC4', '3A\uFFFC']) {
        final piece = find.byWidgetPredicate((wd) =>
            wd is RichText &&
            !wd.softWrap &&
            wd.text.toPlainText() == word);
        expect(piece, findsOneWidget, reason: 'width $w: "$word"');
        expect(tester.getSize(piece).height, lessThan(14 * 1.6),
            reason: 'width $w: "$word" wrapped');
      }
    }
  });

  group('subscript (gauge octave)', () {
    testWidgets('sits in the accidental column, below it', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const NoteText(
            'A♭',
            style: TextStyle(fontSize: 100, height: 1),
            accidentalScale: 0.5,
            subscript: '4',
            subscriptScale: 0.4,
          ),
        ),
      );
      final flat = tester.getRect(find.text('♭'));
      final sub = tester.getRect(find.text('4'));
      // Left edge of the subscript = left edge of the ♭ ink (0.348 em).
      expect(sub.left, closeTo(flat.left + 0.348 * 50, 0.5));
      expect(sub.top, greaterThan(flat.top));
      expect(tester.widget<Text>(find.text('4')).style!.fontSize, 40);
    });

    testWidgets('takes the accidental column when there is none',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const NoteText(
            'C',
            style: TextStyle(fontSize: 100, height: 1),
            subscript: '5',
          ),
        ),
      );
      final para = tester.renderObject<RenderParagraph>(
          find.byType(RichText).first);
      final origin = para.localToGlobal(Offset.zero);
      final letter = (TextPainter(
        text: const TextSpan(
            text: 'C', style: TextStyle(fontSize: 100, height: 1)),
        textDirection: TextDirection.ltr,
      )..layout());
      final sub = tester.getRect(find.text('5'));
      // Right after the letter, one gap (0.03 em) in…
      expect(sub.left, closeTo(origin.dx + letter.width + 3, 0.5));
      // …and sitting on the letter's baseline.
      final subPara = tester.renderObject<RenderParagraph>(find.text('5'));
      expect(
        sub.top + subPara.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        closeTo(origin.dy + para.computeDistanceToActualBaseline(TextBaseline.alphabetic), 0.5),
      );
      letter.dispose();
    });

    testWidgets('accidental box widens to fit a wide subscript',
        (tester) async {
      await tester.pumpWidget(_wrap(const NoteText(
        'A♮',
        style: TextStyle(fontSize: 100, height: 1),
        subscript: '88',
        subscriptScale: 0.8,
      )));
      final sub = tester.getRect(find.text('88'));
      final box = tester.getRect(find
          .ancestor(of: find.text('♮'), matching: find.byType(SizedBox))
          .first);
      // Ink (0.35 em × 58) is far narrower than "88" at 80px: the box widens
      // to the subscript plus a gap each side, so it never overlaps on.
      expect(box.width, closeTo(sub.width + 2 * 3, 0.5));
      expect(sub.right, lessThanOrEqualTo(box.right + 0.5));
    });

    testWidgets('is part of the screen-reader label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_wrap(const NoteText('A♭', subscript: '4')));
      expect(find.bySemanticsLabel('A♭4'), findsOneWidget);
      handle.dispose();
    });
  });

  testWidgets('plain text without accidentals renders as a normal Text', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const NoteText('4G')));
    expect(find.text('4G'), findsOneWidget);
    expect(_accidentalGlyphs(tester), isEmpty);
  });

  testWidgets('♭ ♮ ♯ use the bundled font at the given scale', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const NoteText(
          'B♭ A♮ A♯',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          accidentalScale: 0.5,
        ),
      ),
    );
    final glyphs = _accidentalGlyphs(tester).toList();
    expect(glyphs.map((t) => t.data), ['♭', '♮', '♯']);
    for (final g in glyphs) {
      expect(g.style!.fontSize, 10);
      expect(g.style!.fontWeight, FontWeight.w700);
    }
  });

  testWidgets('accidentals are raised above the baseline, not beside it', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const NoteText('A♯', style: TextStyle(fontSize: 100))),
    );
    final rich = tester.widget<RichText>(find.byType(RichText).first);
    WidgetSpan? span;
    rich.text.visitChildren((s) {
      if (s is WidgetSpan) span = s;
      return true;
    });
    // The word ("A♯") is one non-wrapping piece on the baseline; inside it
    // the accidental box sits on the baseline and reaches just above the cap
    // top (0.694 em), so the glyph reads as a superscript.
    expect(span!.alignment, PlaceholderAlignment.baseline);
    final word = (span!.child as Text).textSpan!;
    WidgetSpan? acc;
    word.visitChildren((s) {
      if (s is WidgetSpan) acc = s;
      return true;
    });
    expect(acc!.alignment, PlaceholderAlignment.aboveBaseline);
    final box = acc!.child as SizedBox;
    expect(box.height, closeTo((0.694 + 0.04) * 100, 0.5));
    // Side bearings trimmed: much narrower than the glyph's full-width advance.
    expect(box.width, lessThan(0.58 * 100 * 0.7));
  });

  testWidgets('reads as one label for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_wrap(const NoteText('3A♭')));
    expect(find.bySemanticsLabel('3A♭'), findsOneWidget);
    handle.dispose();
  });
}
