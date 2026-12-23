import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Library's book, opening and shutting (the developer's feedback of
/// 18 Dec 2026).
void main() {
  Widget framedStill(Widget child) => _Still(child);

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
    await tester.pumpWidget(
      child is _Still ? framed(child.child, still: true) : framed(child),
    );
    return await pixels(tester);
  }

  late Uint8List closed;
  late Uint8List open;

  Future<void> drawStatic(WidgetTester tester) async {
    closed = await pixelsOf(tester, const HalkyonIcon(HalkyonIcons.bookClosed));
    open = await pixelsOf(tester, const HalkyonIcon(HalkyonIcons.bookOpen));
    expect(listEquals(closed, open), isFalse);
  }

  testWidgets('at rest it draws bookClosed while shut, bookOpen while open', (
    tester,
  ) async {
    await drawStatic(tester);
    expect(
      await pixelsOf(
        tester,
        framedStill(const OpeningBookIcon(open: false)),
      ),
      closed,
    );
    expect(
      await pixelsOf(tester, framedStill(const OpeningBookIcon(open: true))),
      open,
    );
  });

  testWidgets('opened, its cover swings over in about a third of a second, '
      'and back as it shuts', (tester) async {
    await drawStatic(tester);
    await tester.pumpWidget(
      framed(const OpeningBookIcon(open: false), still: true),
    );
    await tester.pumpWidget(framed(const OpeningBookIcon(open: false)));

    await tester.pumpWidget(framed(const OpeningBookIcon(open: true)));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.hasRunningAnimations, isTrue);
    final half = await pixels(tester);
    expect(listEquals(half, closed), isFalse);
    expect(listEquals(half, open), isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.hasRunningAnimations, isFalse);
    expect(await pixels(tester), open);

    await tester.pumpWidget(framed(const OpeningBookIcon(open: false)));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(await pixels(tester), closed);
  });

  testWidgets("a tab's other icon replacing it swings from where the last "
      'book shown stood', (tester) async {
    await drawStatic(tester);
    await tester.pumpWidget(
      framed(const OpeningBookIcon(open: true), still: true),
    );
    await tester.pumpWidget(const SizedBox());

    await tester.pumpWidget(
      framed(const OpeningBookIcon(key: ValueKey('other'), open: false)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(await pixels(tester), closed);
  });

  testWidgets('with animations switched off, it changes at once', (
    tester,
  ) async {
    await drawStatic(tester);
    await tester.pumpWidget(
      framed(const OpeningBookIcon(open: false), still: true),
    );
    await tester.pumpWidget(
      framed(const OpeningBookIcon(open: true), still: true),
    );
    expect(tester.hasRunningAnimations, isFalse);
    expect(await pixels(tester), open);
  });
}

/// A child `pixelsOf` draws with animations switched off.
class const _Still(final Widget child) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => child;
}
