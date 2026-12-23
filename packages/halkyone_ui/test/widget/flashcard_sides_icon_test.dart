import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final boundary = GlobalKey();

  /// [child] at 24, in black, [still] where animations are switched off.
  Widget framed(Widget child, {bool still = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: IconTheme(
        data: const IconThemeData(size: 24, color: Color(0xFF000000)),
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.square(dimension: 24, child: child),
          ),
        ),
      ),
    ),
  );

  /// The pixels drawn now, ten a unit.
  Future<Uint8List> pixels(WidgetTester tester) async {
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await tester.runAsync(() async {
      final image = await render.toImage(pixelRatio: 10);
      final bytes = await image.toByteData();
      image.dispose();
      return bytes!.buffer.asUint8List();
    }))!;
  }

  /// The pixels [child] draws, alone.
  Future<Uint8List> pixelsOf(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(framed(child));
    return await pixels(tester);
  }

  late Uint8List question;
  late Uint8List check;

  Future<void> drawStatic(WidgetTester tester) async {
    question = await pixelsOf(
      tester,
      const HalkyonIcon(HalkyonIcons.cardsQuestion),
    );
    check = await pixelsOf(tester, const HalkyonIcon(HalkyonIcons.cardsCheck));
    expect(listEquals(question, check), isFalse);
  }

  testWidgets('at rest it draws cardsQuestion while fronts come first, '
      'cardsCheck once backs do', (tester) async {
    await drawStatic(tester);

    expect(
      await pixelsOf(tester, const FlashcardSidesIcon(backFirst: false)),
      question,
    );
    // Anew, not switched to: drawn at rest at once.
    await tester.pumpWidget(const SizedBox());
    expect(
      await pixelsOf(tester, const FlashcardSidesIcon(backFirst: true)),
      check,
    );
  });

  testWidgets('switched, it turns in under 200 ms, between the two icons '
      'meanwhile, and rests on the other', (tester) async {
    await drawStatic(tester);
    await tester.pumpWidget(framed(const FlashcardSidesIcon(backFirst: false)));

    await tester.pumpWidget(framed(const FlashcardSidesIcon(backFirst: true)));
    await tester.pump(const Duration(milliseconds: 45));
    expect(tester.hasRunningAnimations, isTrue);
    final quarter = await pixels(tester);
    expect(listEquals(quarter, question), isFalse);
    expect(listEquals(quarter, check), isFalse);

    await tester.pump(const Duration(milliseconds: 155));
    expect(tester.hasRunningAnimations, isFalse);
    expect(await pixels(tester), check);

    // And back.
    await tester.pumpWidget(framed(const FlashcardSidesIcon(backFirst: false)));
    await tester.pump(const Duration(milliseconds: 135));
    expect(tester.hasRunningAnimations, isTrue);
    expect(listEquals(await pixels(tester), question), isFalse);
    await tester.pumpAndSettle();
    expect(await pixels(tester), question);
  });

  testWidgets('with animations switched off, it changes at once', (
    tester,
  ) async {
    await drawStatic(tester);
    await tester.pumpWidget(
      framed(const FlashcardSidesIcon(backFirst: false), still: true),
    );

    await tester.pumpWidget(
      framed(const FlashcardSidesIcon(backFirst: true), still: true),
    );
    expect(tester.hasRunningAnimations, isFalse);
    expect(await pixels(tester), check);
  });

  testWidgets('takes the colour and size given, as HalkyonIcon does', (
    tester,
  ) async {
    await tester.pumpWidget(
      framed(
        const Center(
          child: FlashcardSidesIcon(
            backFirst: true,
            size: 18,
            semanticLabel: 'Backs first',
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(FlashcardSidesIcon)),
      const Size.square(18),
    );
    expect(find.bySemanticsLabel('Backs first'), findsOneWidget);
  });
}
