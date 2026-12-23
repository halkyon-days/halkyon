import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> leaveAndComeBack(WidgetTester tester) async {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
  }

  bool keyboardAskedFor(WidgetTester tester) =>
      tester.testTextInput.log.any((call) => call.method == 'TextInput.show');

  testWidgets('a field focused when the app was left has its keyboard back '
      'on return', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: KeyboardBackOnResume(
          child: Scaffold(body: TextField(autofocus: true)),
        ),
      ),
    );
    await tester.pump();
    tester.testTextInput.log.clear();

    await leaveAndComeBack(tester);

    expect(keyboardAskedFor(tester), isTrue);
  });

  testWidgets('without a field focused, no keyboard', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: KeyboardBackOnResume(child: Scaffold(body: TextField())),
      ),
    );
    tester.testTextInput.log.clear();

    await leaveAndComeBack(tester);

    expect(keyboardAskedFor(tester), isFalse);
  });
}
