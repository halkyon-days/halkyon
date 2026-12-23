import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where ink is drawn, in the icon's 24 units.
typedef Ink = ({double left, double top, double right, double bottom});

/// Lucide's `copy`, as its SVG draws it: drawn as ours are, it must land
/// where Lucide's font draws it, so ours stand in line with Lucide's.
const _copy = HalkyonIconData(_copyOutline);

Path _copyOutline() => Path()
  ..addRRect(RRect.fromLTRBR(8, 8, 22, 22, const Radius.circular(2)))
  ..moveTo(4, 16)
  ..cubicTo(2.9, 16, 2, 15.1, 2, 14)
  ..lineTo(2, 4)
  ..cubicTo(2, 2.9, 2.9, 2, 4, 2)
  ..lineTo(14, 2)
  ..cubicTo(15.1, 2, 16, 2.9, 16, 4);

void main() {
  setUpAll(() async {
    final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
      ..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      );
    await lucide.load();
  });

  /// Where [child], drawn at [size] in black, leaves ink, ten pixels a unit.
  Future<Ink> inkOf(WidgetTester tester, Widget child, double size) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme(
          data: IconThemeData(size: size, color: const Color(0xFF000000)),
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox.square(dimension: size, child: child),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final (width, inked) = (await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 240 / size);
      final bytes = await image.toByteData();
      final width = image.width;
      image.dispose();
      final rgba = bytes!.buffer.asUint8List();
      return (width, [for (var i = 3; i < rgba.length; i += 4) rgba[i] > 128]);
    }))!;
    var left = width;
    var top = width;
    var right = -1;
    var bottom = -1;
    for (var i = 0; i < inked.length; i++) {
      if (inked[i]) {
        final x = i % width;
        final y = i ~/ width;
        left = x < left ? x : left;
        right = x > right ? x : right;
        top = y < top ? y : top;
        bottom = y > bottom ? y : bottom;
      }
    }
    return (
      left: left / 10,
      top: top / 10,
      right: (right + 1) / 10,
      bottom: (bottom + 1) / 10,
    );
  }

  /// Whether [child], drawn at 24 in black, inks the point (x, y) of its 24
  /// units.
  Future<bool Function(double x, double y)> inkedAt(
    WidgetTester tester,
    Widget child,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme(
          data: const IconThemeData(size: 24, color: Color(0xFF000000)),
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox.square(dimension: 24, child: child),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final (width, rgba) = (await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 10);
      final bytes = await image.toByteData();
      final width = image.width;
      image.dispose();
      return (width, bytes!.buffer.asUint8List());
    }))!;
    bool inked(double x, double y) {
      final px = (x * 10).round().clamp(0, width - 1);
      final py = (y * 10).round().clamp(0, width - 1);
      return rgba[(py * width + px) * 4 + 3] > 128;
    }

    return inked;
  }

  testWidgets("drawn as Lucide's SVG, an icon lands where Lucide's font "
      'draws it', (tester) async {
    final font = await inkOf(tester, const Icon(LucideIcons.copy), 24);
    final ours = await inkOf(tester, const HalkyonIcon(_copy), 24);

    expect(ours.left, moreOrLessEquals(font.left, epsilon: 0.3));
    expect(ours.top, moreOrLessEquals(font.top, epsilon: 0.3));
    expect(ours.right, moreOrLessEquals(font.right, epsilon: 0.3));
    expect(ours.bottom, moreOrLessEquals(font.bottom, epsilon: 0.3));
  });

  for (final (name, icon) in [
    ('cardsQuestion', HalkyonIcons.cardsQuestion),
    ('cardsCheck', HalkyonIcons.cardsCheck),
    ('furigana', HalkyonIcons.furigana),
    ('pinyin', HalkyonIcons.pinyin),
    ('zhuyin', HalkyonIcons.zhuyin),
    ('hangul', HalkyonIcons.hangul),
  ]) {
    testWidgets('$name keeps within the square, as Lucide pads it', (
      tester,
    ) async {
      final ink = await inkOf(tester, HalkyonIcon(icon), 24);

      expect(ink.left, greaterThanOrEqualTo(0));
      expect(ink.top, greaterThanOrEqualTo(0));
      expect(ink.right, lessThanOrEqualTo(24));
      expect(ink.bottom, lessThanOrEqualTo(24));
      // Something is drawn.
      expect(ink.right - ink.left, greaterThan(10));
    });
  }

  testWidgets('cardsQuestion is cardsCheck mirrored: its front card on the '
      'left, the tilted back card on the right', (tester) async {
    final question = await inkedAt(
      tester,
      const HalkyonIcon(HalkyonIcons.cardsQuestion),
    );
    final check = await inkedAt(
      tester,
      const HalkyonIcon(HalkyonIcons.cardsCheck),
    );

    // The front card's outer edges: 3 to 15 and 9 to 21, 8 to 22.
    for (final y in [12.0, 16.0, 20.0]) {
      expect(question(3, y), isTrue, reason: 'question, left edge at $y');
      expect(question(15, y), isTrue, reason: 'question, right edge at $y');
      expect(check(9, y), isTrue, reason: 'check, left edge at $y');
      expect(check(21, y), isTrue, reason: 'check, right edge at $y');
      expect(question(21, y), isFalse, reason: 'question, nothing at 21');
      expect(check(3, y), isFalse, reason: 'check, nothing at 3');
    }
    // The back card's tilted side, out beside the front: right, or left.
    expect(question(21.02, 7.2), isTrue);
    expect(check(2.98, 7.2), isTrue);
    expect(question(2.98, 7.2), isFalse);
    expect(check(21.02, 7.2), isFalse);
    // The question mark's dot, not mirrored: below its middle, on the
    // front card's middle.
    expect(question(9, 19), isTrue);
  });

  testWidgets("takes the icon theme's size and colour, or its own", (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: IconTheme(
          data: IconThemeData(size: 32, color: Color(0xFF112233)),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HalkyonIcon(HalkyonIcons.furigana, semanticLabel: 'Furigana'),
                HalkyonIcon(
                  HalkyonIcons.cardsCheck,
                  size: 18,
                  color: Color(0xFFAA0000),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final icons = find.byType(HalkyonIcon);
    expect(tester.getSize(icons.first), const Size.square(32));
    expect(tester.getSize(icons.last), const Size.square(18));
    expect(find.bySemanticsLabel('Furigana'), findsOneWidget);
    final painters = [
      for (final paint in tester.widgetList<CustomPaint>(
        find.descendant(of: icons, matching: find.byType(CustomPaint)),
      ))
        paint.painter! as HalkyonIconPainter,
    ];
    expect(
      [for (final p in painters) p.color],
      [
        const Color(0xFF112233),
        const Color(0xFFAA0000),
      ],
    );
  });
}
