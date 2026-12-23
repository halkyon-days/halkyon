import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/composer.dart';
import 'package:material_ui/material_ui.dart';

final _desktop = TargetPlatformVariant.only(TargetPlatform.linux);
final _phone = TargetPlatformVariant.only(TargetPlatform.android);

void main() {
  late TextEditingController question;
  late int sent;

  Future<void> showField(WidgetTester tester) async {
    question = TextEditingController();
    addTearDown(question.dispose);
    sent = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SendKeys(
            controller: question,
            onSend: () => sent++,
            child: TextField(
              controller: question,
              maxLines: 5,
              textInputAction: questionInputAction,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
  }

  group("on a desktop's keyboard (the developer's, 1 Dec 2026)", () {
    testWidgets('Enter sends, Ctrl+Enter too, the text left as it was', (
      tester,
    ) async {
      await showField(tester);
      await tester.enterText(find.byType(TextField), 'Why?');

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(sent, 1);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(sent, 2);
      expect(question.text, 'Why?');
    }, variant: _desktop);

    testWidgets('Shift+Enter sends nothing, leaving the line to break', (
      tester,
    ) async {
      await showField(tester);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);

      expect(sent, 0);
      expect(questionInputAction, TextInputAction.newline);
    }, variant: _desktop);

    testWidgets('Enter finishing what an input method composes sends '
        'nothing', (tester) async {
      await showField(tester);
      question.value = const TextEditingValue(
        text: 'ねこ',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);

      expect(sent, 0);
    }, variant: _desktop);

    testWidgets('the field keeps the keyboard once sent', (tester) async {
      await showField(tester);
      lowerKeyboardAfterSending();
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.context, isNotNull);
      expect(
        tester.testTextInput.isVisible,
        isTrue,
      );
    }, variant: _desktop);
  });

  group("on a phone's keyboard", () {
    testWidgets('the send key sends, and the keyboard lowers once a '
        "question goes (the developer's, 1 Dec 2026)", (tester) async {
      await showField(tester);
      expect(questionInputAction, TextInputAction.send);
      expect(tester.testTextInput.isVisible, isTrue);

      lowerKeyboardAfterSending();
      await tester.pump();

      expect(tester.testTextInput.isVisible, isFalse);
    }, variant: _phone);
  });
}
