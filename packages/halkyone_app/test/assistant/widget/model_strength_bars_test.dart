import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

/// How strong a model is beside the others, as 1 to 3 bars (Halkyon's ADR
/// 0021, D71): what they mean is behind a tooltip alone, no text beside
/// them (the developer's, 27 Nov 2026).
void main() {
  Future<void> show(WidgetTester tester, int? strength) => tester.pumpWidget(
    testApp(Scaffold(body: Center(child: ModelStrengthBars(strength)))),
  );

  testWidgets('as many bars filled as it is strong, of three, said to a '
      'screen reader; what they mean behind a tooltip', (tester) async {
    await show(tester, 2);
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Strength 2 of 3'),
      findsOneWidget,
    );
    expect(
      tester
          .widgetList<ModelStrengthBar>(find.byType(ModelStrengthBar))
          .map((bar) => bar.filled),
      [true, true, false],
    );
    expect(
      find.byTooltip('Stronger: for harder questions, and costlier to answer'),
      findsOneWidget,
    );
    expect(find.textContaining('Stronger'), findsNothing, reason: 'unhovered');
  });

  testWidgets('nothing where nothing tells', (tester) async {
    await show(tester, null);
    await tester.pumpAndSettle();
    expect(find.byType(ModelStrengthBar), findsNothing);
  });
}
