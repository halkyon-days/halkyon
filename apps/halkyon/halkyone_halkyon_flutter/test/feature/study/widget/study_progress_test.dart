import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/bloc/study_session_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_progress.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// The round's progress, 300 wide, showing [pills].
  Future<void> show(WidgetTester tester, List<RoundPill> pills) =>
      tester.pumpWidget(
        MaterialApp(
          theme: halkyonTheme(Brightness.light),
          home: Center(
            child: SizedBox(width: 300, child: PillProgress(pills: pills)),
          ),
        ),
      );

  /// The rounded rectangles the progress paints: the pills in round order,
  /// then the rings.
  List<(RRect, PaintingStyle)> painted(WidgetTester tester) {
    final shapes = <(RRect, PaintingStyle)>[];
    expect(
      find.descendant(
        of: find.byType(PillProgress),
        matching: find.byType(CustomPaint),
      ),
      paints..everything((method, arguments) {
        if (method == #drawRRect) {
          shapes.add((
            arguments[0]! as RRect,
            (arguments[1]! as Paint).style,
          ));
        }
        return true;
      }),
    );
    return shapes;
  }

  List<RRect> rings(WidgetTester tester) => [
    for (final (shape, style) in painted(tester))
      if (style == PaintingStyle.stroke) shape,
  ];

  RoundPill pill(
    String id,
    PillState state, [
    Rating? rating,
    bool extra = false,
  ]) => (id: id, state: state, rating: rating, extra: extra);

  testWidgets('the cards done share one ring, which stretches over a card '
      "as it is done, while the card on screen's ring moves on (the "
      "developer's, 2 Dec 2026, as Vaia's)", (tester) async {
    await show(tester, [
      pill('a', PillState.done, Rating.good),
      pill('b', PillState.active),
      pill('c', PillState.pending),
    ]);
    final [doneBefore, activeBefore] = rings(tester);

    await show(tester, [
      pill('a', PillState.done, Rating.good),
      pill('b', PillState.done, Rating.easy),
      pill('c', PillState.active),
    ]);
    await tester.pump(PillProgress.duration ~/ 2);
    final [doneHalfway, activeHalfway] = rings(tester);
    expect(doneHalfway.left, doneBefore.left);
    expect(doneHalfway.right, greaterThan(doneBefore.right));
    expect(activeHalfway.left, greaterThan(activeBefore.left));

    await tester.pumpAndSettle();
    final [doneAfter, activeAfter] = rings(tester);
    expect(doneAfter.right, greaterThan(doneHalfway.right));
    expect(doneAfter.right, lessThan(activeAfter.left));
    expect(activeAfter.left, greaterThan(activeHalfway.left));
  });

  testWidgets('a card going back into the round slides to its new place', (
    tester,
  ) async {
    await show(tester, [
      pill('a', PillState.active),
      pill('b', PillState.pending),
      pill('c', PillState.pending),
    ]);
    final firstAt = painted(tester).first.$1.left;

    await show(tester, [
      pill('b', PillState.active),
      pill('c', PillState.pending),
      pill('a', PillState.again, Rating.again),
    ]);
    await tester.pump(PillProgress.duration ~/ 2);
    // The pills are painted in the round's new order: a is the last.
    final halfway = painted(tester)[2].$1.left;
    await tester.pumpAndSettle();
    final lastAt = painted(tester)[2].$1.left;
    expect(halfway, greaterThan(firstAt));
    expect(halfway, lessThan(lastAt));
  });

  testWidgets('without animations, it changes at once', (tester) async {
    Future<void> showStill(List<RoundPill> pills) => tester.pumpWidget(
      MaterialApp(
        theme: halkyonTheme(Brightness.light),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: SizedBox(width: 300, child: PillProgress(pills: pills)),
          ),
        ),
      ),
    );
    await showStill([
      pill('a', PillState.active),
      pill('b', PillState.pending),
    ]);
    await showStill([
      pill('a', PillState.done, Rating.good),
      pill('b', PillState.active),
    ]);
    await tester.pump();
    final atOnce = rings(tester);
    await tester.pumpAndSettle();
    expect(rings(tester), atOnce);
  });

  testWidgets("a card past the day's limits is outlined until it is rated "
      "(the developer's list of 17 Dec 2026)", (tester) async {
    await show(tester, [
      pill('a', PillState.active),
      pill('b', PillState.pending, null, true),
      pill('c', PillState.pending),
    ]);
    final shapes = painted(tester);
    // The pills in round order, then the ring of the card on screen.
    expect(
      [for (final (_, style) in shapes.take(3)) style],
      [
        PaintingStyle.fill,
        PaintingStyle.stroke,
        PaintingStyle.fill,
      ],
    );

    await show(tester, [
      pill('a', PillState.done, Rating.good),
      pill('b', PillState.active, Rating.good, true),
      pill('c', PillState.pending),
    ]);
    await tester.pumpAndSettle();
    expect(painted(tester)[1].$2, PaintingStyle.fill, reason: 'rated');
  });
}
