import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a long value is cut short, with no tooltip of the whole: a '
      'tap opens it whole', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: ChevronField(
              label: 'Description',
              value: 'A long description ' * 40,
              placeholder: 'None yet',
              onTap: () => opened = true,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(Tooltip), findsNothing);
    final text = tester.widget<Text>(find.textContaining('A long'));
    expect(text.maxLines, 3);
    expect(text.overflow, TextOverflow.ellipsis);
    await tester.tap(find.byType(ChevronField));
    expect(opened, isTrue);
  });
}
