import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The reading typeface and spacing (Halkyon's ADR 0060): the text of cards
/// and notes, as the person chose it for this device.
void main() {
  const base = TextStyle(
    fontFamily: appFontFamily,
    fontFamilyFallback: appFontFallback,
    fontSize: 20,
  );

  test('leaves the text as it is by default', () {
    expect(const ReadingLook().apply(base), base);
  });

  test('draws in the typeface chosen, Noto Sans and the CJK fonts '
      'following for what it has no glyph for', () {
    final dyslexic = const ReadingLook(
      typeface: ReadingTypeface.openDyslexic,
    ).apply(base);
    expect(dyslexic.fontFamily, 'packages/halkyone_ui/OpenDyslexic');
    expect(dyslexic.fontFamilyFallback, [appFontFamily, ...appFontFallback]);

    expect(
      const ReadingLook(
        typeface: ReadingTypeface.atkinsonHyperlegible,
      ).apply(base).fontFamily,
      'packages/halkyone_ui/Atkinson Hyperlegible',
    );
  });

  test("widens the spacing as WCAG's text spacing does: letters 0.12 em, "
      'words 0.16 em, lines 1.5', () {
    final wide = const ReadingLook(widerSpacing: true).apply(base);

    expect(wide.letterSpacing, closeTo(2.4, 0.001));
    expect(wide.wordSpacing, closeTo(3.2, 0.001));
    expect(wide.height, 1.5);
    expect(wide.fontFamily, appFontFamily);
  });

  testWidgets('reaches the text below its scope, and is the default '
      'without one', (tester) async {
    late ReadingLook below;
    late ReadingLook outside;
    await tester.pumpWidget(
      Column(
        children: [
          ReadingLookScope(
            look: const ReadingLook(widerSpacing: true),
            child: Builder(
              builder: (context) {
                below = ReadingLookScope.of(context);
                return const SizedBox();
              },
            ),
          ),
          Builder(
            builder: (context) {
              outside = ReadingLookScope.of(context);
              return const SizedBox();
            },
          ),
        ],
      ),
    );

    expect(below, const ReadingLook(widerSpacing: true));
    expect(outside, const ReadingLook());
  });
}
