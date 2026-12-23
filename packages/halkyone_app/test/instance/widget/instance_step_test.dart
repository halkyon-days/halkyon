import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

/// Choosing an instance by its address, and, where the app may reach only
/// the instances it was allowed to (the reading companion, Halkyon's ADR
/// 0047, D12), asking for one within the press that chose it.
void main() {
  final builtIn = Instance.parse('test.example.org')!;
  final other = Instance.parse('other.example.org')!;

  late FakeInstanceChecker checker;
  late FakeInstanceAccess access;
  late List<Instance> chosen;

  setUp(() {
    checker = FakeInstanceChecker({other});
    access = FakeInstanceAccess();
    chosen = [];
  });

  Future<void> pumpStep(WidgetTester tester, {InstanceAccess? reach}) =>
      tester.pumpWidget(
        testApp(
          Scaffold(
            body: InstanceStep(
              builtIn: builtIn,
              checker: checker,
              access: reach ?? access,
              onChosen: chosen.add,
            ),
          ),
        ),
      );

  Future<void> type(WidgetTester tester, String address) =>
      tester.enterText(find.byType(TextField), address);

  testWidgets('an address that answers is chosen', (tester) async {
    await pumpStep(tester);
    await type(tester, 'other.example.org');

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(chosen, [other]);
    expect(access.asked, [other]);
  });

  testWidgets('the access is asked for within the press, before anything '
      'is awaited, as a browser allows it only then', (tester) async {
    await pumpStep(tester);
    await type(tester, 'other.example.org');
    final button = tester.widget<FilledButton>(find.byType(FilledButton));

    button.onPressed!();

    expect(access.asked, [other], reason: 'asked before the press returned');
    expect(checker.asked, isEmpty, reason: 'nothing sent before it is asked');
    await tester.pumpAndSettle();
  });

  testWidgets('an instance it may not reach is not checked or chosen, and '
      'says what to allow', (tester) async {
    access.refusing.add(other);
    await pumpStep(tester);
    await type(tester, 'other.example.org');

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(chosen, isEmpty);
    expect(checker.asked, isEmpty);
    expect(
      find.text(
        'Halkyon Test can use other.example.org once you allow it to reach '
        'it.',
      ),
      findsOneWidget,
    );
  });

  testWidgets("the build's own needs no asking", (tester) async {
    await pumpStep(tester);

    await tester.tap(find.text('Use test.example.org'));
    await type(tester, 'test.example.org');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(chosen, [builtIn, builtIn]);
    expect(access.asked, isEmpty);
  });

  testWidgets('an address over plain HTTP elsewhere is refused before the '
      'access is asked for', (tester) async {
    await pumpStep(tester);
    await type(tester, 'http://other.example.org');

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(access.asked, isEmpty);
    expect(chosen, isEmpty);
  });

  testWidgets('a device or a web app reaches every instance unasked', (
    tester,
  ) async {
    await pumpStep(tester, reach: const OpenInstanceAccess());
    await type(tester, 'other.example.org');

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(chosen, [other]);
  });
}
