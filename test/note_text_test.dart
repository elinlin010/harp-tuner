import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:harp_tuner/widgets/note_text.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

Iterable<Text> _accidentalGlyphs(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .where((t) => t.style?.fontFamily == NoteText.fontFamily);

void main() {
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
      expect(
        tester.getRect(find.text('5')).left,
        greaterThan(tester.getRect(find.byType(RichText).first).left),
      );
      expect(find.text('5'), findsOneWidget);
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
    expect(span!.alignment, PlaceholderAlignment.aboveBaseline);
    // The box sits on the baseline and reaches just above the cap top
    // (0.694 em), so the glyph reads as a superscript.
    final box = span!.child as SizedBox;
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
