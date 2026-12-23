import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

/// What the person sees: whose dependencies are open above it.
class const _Person() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Text('Data of ${PersonScope.of<TestPerson>(context).person.authUserId}');
}

void main() {
  const ada = SignedIn(authUserId: 'ada', isIdentified: true);
  late TestAppDependencies dependencies;

  setUp(() => dependencies = TestAppDependencies());

  Future<void> show(WidgetTester tester, Widget scope) async {
    await tester.pumpWidget(testApp(scope, dependencies: dependencies));
    await tester.pumpAndSettle();
  }

  testWidgets("shows the person's app once their data is open", (
    tester,
  ) async {
    await show(tester, const PersonScope(person: ada, child: _Person()));

    expect(find.text('Data of ada'), findsOneWidget);
    expect(dependencies.opened.single.person, ada);
  });

  testWidgets("says so when the person's data can't be opened, and offers "
      'to try again; an attempt that works shows the app', (tester) async {
    dependencies.openingError = Exception('database locked');
    await show(tester, const PersonScope(person: ada, child: _Person()));

    expect(find.text("Couldn't open this device's data."), findsOneWidget);
    expect(find.text('Data of ada'), findsNothing);

    dependencies.openingError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Data of ada'), findsOneWidget);
  });

  testWidgets('maybeOf finds the dependencies of the person signed in '
      'above, and none where nobody is', (tester) async {
    TestPerson? found;
    Widget looking() => Builder(
      builder: (context) {
        found = PersonScope.maybeOf<TestPerson>(context);
        return const SizedBox();
      },
    );

    await show(tester, PersonScope(person: ada, child: looking()));
    expect(found?.person, ada);

    await show(tester, looking());
    expect(found, isNull);
  });

  testWidgets("closes the person's data when it goes away", (tester) async {
    await show(tester, const PersonScope(person: ada, child: _Person()));

    await show(tester, const Text('Someone else'));

    expect(dependencies.opened.single.disposed, isTrue);
  });

  testWidgets('an override shows its own dependencies below it, the '
      "person's above it, and closes neither", (tester) async {
    const ben = SignedIn(authUserId: 'ben', isIdentified: true);
    final other = TestPerson(ben);
    await show(
      tester,
      PersonScope(
        person: ada,
        child: Column(
          children: [
            const _Person(),
            PersonScopeOverride(dependencies: other, child: const _Person()),
          ],
        ),
      ),
    );

    expect(find.text('Data of ada'), findsOneWidget);
    expect(find.text('Data of ben'), findsOneWidget);

    await show(tester, const Text('Someone else'));
    expect(other.disposed, isFalse);
  });
}
