import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// Work under way shown as Proton Mail shows it (the developer's, 27 Nov
/// 2026): a hairline whose bright stretch slides across, fading at its
/// ends.
void main() {
  testWidgets('is a hairline as wide as given, as a divider is', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(const Center(child: SizedBox(width: 300, child: LoadingDash()))),
    );
    expect(tester.getSize(find.byType(LoadingDash)), const Size(300, 2));
  });

  testWidgets('its stretch slides from the start to the end, and again', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(const Center(child: SizedBox(width: 300, child: LoadingDash()))),
    );
    double stretchAt() => LoadingDash.stretchOf(
      tester.state(find.byType(LoadingDash)),
    );

    final first = stretchAt();
    await tester.pump(LoadingDash.period * 0.5);
    final half = stretchAt();
    expect(half, greaterThan(first));
    await tester.pump(LoadingDash.period * 0.5);
    expect(stretchAt(), moreOrLessEquals(first, epsilon: 0.01));
  });
}
