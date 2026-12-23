import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets("a setting's title keeps its explanation behind the question "
      'mark, and a tap on the title still reaches the tile', (tester) async {
    var on = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: HalkyonUiLocalizations.localizationsDelegates,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SwitchListTile(
              title: const ExplainedTitle(
                'Smaller copies',
                help: 'Lossless files kept as Opus.',
              ),
              value: on,
              onChanged: (value) => setState(() => on = value),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Lossless files kept as Opus.'), findsNothing);

    await tester.tap(find.text('Smaller copies'));
    await tester.pump();
    expect(on, isTrue);

    await tester.tap(find.byType(HelpButton));
    await tester.pumpAndSettle();
    expect(find.text('Lossless files kept as Opus.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Smaller copies'),
      ),
      findsOneWidget,
    );
    expect(on, isTrue, reason: 'the question mark leaves the switch alone');
  });
}
