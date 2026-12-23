import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:material_ui/material_ui.dart';

/// The operator's screens (Halkyon's ADR 0021, D21 to D24, D33, D61,
/// D62): an overview with a row for each list, however long; approving
/// once the words read out were confirmed, refusing, suspending, naming
/// operators by a handle suggested and taking the role back; and every
/// list read a page at a time.
void main() {
  late TestAppDependencies dependencies;
  late FakeInstanceOperatorGateway gateway;

  final anna = OperatedAccount(
    id: 'anna',
    handle: 'anna',
    since: DateTime.utc(2026, 10),
    isOperator: true,
  );
  final ben = OperatedAccount(
    id: 'ben',
    handle: 'ben',
    since: DateTime.utc(2026, 10, 24),
    waitingSince: DateTime.utc(2026, 10, 24, 9),
    words: const ['abandon', 'ability', 'able', 'about'],
  );
  final bea = OperatedAccount(
    id: 'bea',
    handle: 'bea',
    since: DateTime.utc(2026, 10, 2),
  );

  setUp(() {
    dependencies = TestAppDependencies();
    gateway = dependencies.operatorGateway
      ..operates = true
      ..add(anna)
      ..add(ben)
      ..add(bea);
  });

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(const InstanceOperatorScreen(), dependencies: dependencies),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  group('the overview', () {
    testWidgets('counts who waits, operates and has an account, a row each '
        'leading to its list', (tester) async {
      await show(tester);

      expect(find.text('This instance'), findsOneWidget);
      expect(find.text('1 account waits for approval'), findsOneWidget);
      expect(find.text('1 operator'), findsOneWidget);
      expect(find.text('3 accounts'), findsOneWidget);
      expect(find.text('@ben'), findsNothing, reason: 'on its own screen');
      expect(find.text('Assistants'), findsNothing, reason: 'none set up');
    });

    testWidgets('a row for the assistants where one is set up', (
      tester,
    ) async {
      dependencies.assistantOperatorGateway.set = const AssistantsSetUp(
        assistants: [
          SetUpAssistant(
            id: 'claude',
            name: 'Claude',
            protocol: 'anthropic',
            host: 'api.anthropic.com',
            model: 'claude-sonnet-5-5',
          ),
        ],
      );
      await show(tester);

      expect(find.text('Assistants'), findsOneWidget);
      expect(find.text('1 assistant · nobody granted'), findsOneWidget);
    });

    testWidgets("someone who doesn't operate the instance is shown nothing "
        'of its accounts', (tester) async {
      gateway.operates = false;
      await show(tester);

      expect(
        find.text("Only the instance's operators can do this."),
        findsOneWidget,
      );
      expect(find.text('Waiting'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('an instance out of reach is said so, and read again', (
      tester,
    ) async {
      gateway.failing = const OperatorFailed(OperatorProblem.failed);
      await show(tester);
      expect(find.text("Couldn't reach the server."), findsOneWidget);

      gateway.failing = null;
      await tap(tester, find.text('Try again'));
      expect(find.text('1 account waits for approval'), findsOneWidget);
    });
  });

  group('waiting', () {
    testWidgets('lists who waits and since when; the words only on '
        'asking', (tester) async {
      await show(tester);
      await tap(tester, find.text('Waiting'));

      expect(find.text('@ben'), findsOneWidget);
      expect(find.text('New, waiting since Oct 24, 2026'), findsOneWidget);
      expect(find.text('abandon'), findsNothing);
    });

    testWidgets('a waiting account shows its words to read out, and is '
        'approved only once asked to (D33)', (tester) async {
      await show(tester);
      await tap(tester, find.text('Waiting'));

      await tap(tester, find.text('@ben'));
      for (final word in ben.words!) {
        expect(find.text(word), findsOneWidget);
      }
      expect(
        find.text(
          'Read them these four words, and approve only once they confirm '
          'these are on their screen.',
        ),
        findsOneWidget,
      );
      await tap(tester, find.text('Cancel'));
      expect(gateway.calls, isNot(contains('approve ben')));

      await tap(tester, find.text('@ben'));
      await tap(tester, find.text('Approve'));

      expect(gateway.calls, contains('approve ben'));
      expect(find.text('Nobody waits.'), findsOneWidget);
      await back(tester);
      expect(find.text('Nobody waits for approval'), findsOneWidget);
    });

    testWidgets('refusing a new account asks first, then deletes it', (
      tester,
    ) async {
      await show(tester);
      await tap(tester, find.text('Waiting'));

      await tap(tester, find.text('@ben'));
      await tap(tester, find.widgetWithText(TextButton, 'Refuse'));
      expect(find.text('Refuse this account?'), findsOneWidget);
      expect(
        find.text(
          'It is deleted with everything it has. They can sign up again.',
        ),
        findsOneWidget,
      );
      await tap(tester, find.widgetWithText(FilledButton, 'Refuse'));

      expect(gateway.accounts, isNot(contains('ben')));
      expect(find.text('Nobody waits.'), findsOneWidget);
    });

    testWidgets('a long list is read a page at a time, the next as its end '
        'comes near', (tester) async {
      for (var each = 0; each < operatorPageSize + 20; each++) {
        gateway.add(
          OperatedAccount(
            id: 'p$each',
            handle: 'p${'$each'.padLeft(3, '0')}',
            since: DateTime.utc(2026, 10),
            waitingSince: DateTime.utc(2026, 10, 25, 0, each),
          ),
        );
      }
      await show(tester);
      await tap(tester, find.text('Waiting'));

      expect(gateway.calls.where((call) => call.startsWith('waiting ')), [
        'waiting 0',
      ]);

      await tester.drag(find.byType(ListView), const Offset(0, -6000));
      await tester.pumpAndSettle();

      expect(gateway.calls.where((call) => call.startsWith('waiting ')), [
        'waiting 0',
        'waiting $operatorPageSize',
      ]);
      await tester.drag(find.byType(ListView), const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(find.text('@p069'), findsOneWidget);
    });
  });

  group('accounts', () {
    testWidgets('lists every account by handle, and finds them by its '
        'start', (tester) async {
      await show(tester);
      await tap(tester, find.text('Accounts'));

      for (final handle in ['@anna', '@bea', '@ben']) {
        expect(find.text(handle), findsOneWidget);
      }

      await tester.enterText(find.byType(TextField), '@be');
      await tester.pumpAndSettle();
      expect(find.text('@anna'), findsNothing);
      expect(find.text('@bea'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zed');
      await tester.pumpAndSettle();
      expect(
        find.text("No account's handle starts like this."),
        findsOneWidget,
      );
    });

    testWidgets('an account is suspended after asking, in its place, and '
        'then waits', (tester) async {
      await show(tester);
      await tap(tester, find.text('Accounts'));
      await tester.enterText(find.byType(TextField), 'bea');
      await tester.pumpAndSettle();
      expect(find.text('Since Oct 2, 2026'), findsOneWidget);

      await tap(tester, find.byTooltip('Show menu'));
      await tap(tester, find.text('Suspend').last);
      expect(find.text('Suspend this account?'), findsOneWidget);
      await tap(tester, find.widgetWithText(FilledButton, 'Suspend'));

      expect(gateway.calls, contains('suspend bea'));
      expect(find.text('Since Oct 2, 2026 · Suspended'), findsOneWidget);

      await back(tester);
      expect(find.text('2 accounts wait for approval'), findsOneWidget);
      await tap(tester, find.text('Waiting'));
      await tap(tester, find.text('Suspended since Oct 25, 2026'));
      expect(find.text('zoo'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Refuse'), findsNothing);
    });

    testWidgets('an account is named an operator from its menu', (
      tester,
    ) async {
      await show(tester);
      await tap(tester, find.text('Accounts'));
      await tester.enterText(find.byType(TextField), 'bea');
      await tester.pumpAndSettle();

      await tap(tester, find.byTooltip('Show menu'));
      await tap(tester, find.text('Name as operator'));

      expect(gateway.accounts['bea']!.isOperator, isTrue);
      expect(find.text('Since Oct 2, 2026 · Operator'), findsOneWidget);
    });

    testWidgets('an operator is neither suspended nor offered it', (
      tester,
    ) async {
      await show(tester);
      await tap(tester, find.text('Accounts'));
      await tester.enterText(find.byType(TextField), '@an');
      await tester.pumpAndSettle();

      expect(find.text('Since Oct 1, 2026 · Operator'), findsOneWidget);
      expect(find.byTooltip('Show menu'), findsNothing);
    });
  });

  group('operators', () {
    testWidgets('names an operator only by a handle suggested as it is typed '
        '(D61), then takes the role back after asking', (tester) async {
      await show(tester);
      await tap(tester, find.text('Operators'));

      await tap(tester, find.text('Name an operator'));
      expect(
        find.text(
          'They approve, refuse and suspend accounts here, and name '
          'operators, as you do.',
        ),
        findsOneWidget,
      );
      final name = find.widgetWithText(FilledButton, 'Name');
      await tester.enterText(find.byType(TextField).last, 'be');
      await tester.pumpAndSettle();
      expect(find.text('@bea'), findsOneWidget);
      expect(find.text('@ben'), findsOneWidget, reason: 'approved with it');
      expect(tester.widget<FilledButton>(name).onPressed, isNull);

      await tap(tester, find.text('@bea'));
      expect(tester.widget<FilledButton>(name).onPressed, isNotNull);
      await tap(tester, name);

      expect(gateway.calls, contains('appoint bea'));
      expect(gateway.accounts['bea']!.isOperator, isTrue);
      expect(find.text('Take back'), findsNWidgets(2));

      await tap(tester, find.text('Take back').last);
      expect(find.text('Take back the role?'), findsOneWidget);
      await tap(tester, find.widgetWithText(FilledButton, 'Take back'));

      expect(gateway.accounts['bea']!.isOperator, isFalse);
      expect(find.text('Take back'), findsOneWidget);
    });

    testWidgets('a handle typed whole is the one picked; one nobody has '
        "can't be named", (tester) async {
      await show(tester);
      await tap(tester, find.text('Operators'));
      await tap(tester, find.text('Name an operator'));
      final name = find.widgetWithText(FilledButton, 'Name');

      await tester.enterText(find.byType(TextField).last, 'zed');
      await tester.pumpAndSettle();
      expect(
        find.text("No account's handle starts like this."),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(name).onPressed, isNull);

      await tester.enterText(find.byType(TextField).last, '@Bea');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(name).onPressed, isNotNull);

      await tester.enterText(find.byType(TextField).last, 'anna');
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(name).onPressed,
        isNull,
        reason: 'operates already',
      );
    });

    testWidgets('the last operator stays, and the screen says why', (
      tester,
    ) async {
      await show(tester);
      await tap(tester, find.text('Operators'));

      await tap(tester, find.text('Take back'));
      await tap(tester, find.widgetWithText(FilledButton, 'Take back'));

      expect(
        find.text('The instance needs at least one operator.'),
        findsOneWidget,
      );
      expect(gateway.accounts['anna']!.isOperator, isTrue);
      expect(find.text('@anna'), findsOneWidget);
    });
  });
}
