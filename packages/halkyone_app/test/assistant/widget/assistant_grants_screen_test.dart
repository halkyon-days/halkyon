import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The operator's assistants (Halkyon's ADR 0021, points 2, 6 and 8,
/// D57 to D63): those set up by provider, granted to several people at
/// once with one budget each, by handles suggested as they are typed; the
/// people granted, changed and taken back; and everyone's use by month,
/// the oldest on the left.
void main() {
  late TestAppDependencies dependencies;
  late FakeAssistantOperatorGateway gateway;

  const claude = SetUpAssistant(
    id: 'claude',
    name: 'Claude',
    protocol: 'anthropic',
    host: 'api.anthropic.com',
    model: 'claude-sonnet-5-5',
    priceInput: 3,
    priceOutput: 15,
    effort: LlmEffort.medium,
    maxEffort: LlmEffort.high,
  );
  const opus = SetUpAssistant(
    id: 'opus',
    name: 'Opus',
    protocol: 'anthropic',
    host: 'api.anthropic.com',
    model: 'claude-opus-5-5',
    priceInput: 5,
    priceOutput: 25,
  );
  const local = SetUpAssistant(
    id: 'local',
    name: 'Local',
    protocol: 'openai',
    host: 'models.example.org',
    model: 'qwen',
  );

  setUp(() {
    dependencies = TestAppDependencies();
    dependencies.operatorGateway
      ..operates = true
      ..add(
        OperatedAccount(
          id: 'anna',
          handle: 'anna',
          since: DateTime.utc(2026, 10),
          isOperator: true,
        ),
      )
      ..add(
        OperatedAccount(
          id: 'ben',
          handle: 'ben',
          since: DateTime.utc(2026, 10, 2),
        ),
      )
      ..add(
        OperatedAccount(
          id: 'bob',
          handle: 'bob',
          since: DateTime.utc(2026, 10, 3),
          waitingSince: DateTime.utc(2026, 10, 3),
        ),
      );
    gateway = dependencies.assistantOperatorGateway
      ..set = const AssistantsSetUp(
        assistants: [claude, opus, local],
        currency: 'EUR',
      )
      ..accounts.addAll({'anna': 'anna', 'ben': 'ben'});
  });

  /// The operator's screen, its assistants opened.
  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(const InstanceOperatorScreen(), dependencies: dependencies),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assistants'));
    await tester.pumpAndSettle();
  }

  /// [finder]'s match in the sheet, where the screen behind has its own.
  Finder inSheet(Finder finder) =>
      find.descendant(of: find.byType(SheetScaffold), matching: finder);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Adds the person [typed] suggests in the sheet.
  Future<void> addPerson(WidgetTester tester, String typed) async {
    await tester.enterText(inSheet(find.byType(TextField)).first, typed);
    await tester.pumpAndSettle();
    await tap(tester, inSheet(find.widgetWithText(ListTile, '@$typed')));
  }

  Future<void> type(WidgetTester tester, String field, String text) async {
    await tester.enterText(
      inSheet(find.widgetWithText(TextField, field)),
      text,
    );
    await tester.pumpAndSettle();
  }

  Finder saveButton() => inSheet(find.byType(FilledButton));

  testWidgets('lists those set up by provider, with their efforts and '
      'whether they have prices', (tester) async {
    await show(tester);

    expect(find.text('Anthropic'), findsOneWidget);
    expect(find.text('models.example.org'), findsOneWidget);
    expect(
      find.text(
        'claude-sonnet-5-5 at api.anthropic.com · Effort medium, up to high',
      ),
      findsOneWidget,
    );
    expect(find.text('claude-opus-5-5 at api.anthropic.com'), findsOneWidget);
    expect(
      find.text(
        'qwen at models.example.org · No prices: counts its tokens only',
      ),
      findsOneWidget,
    );
    expect(find.text('Nobody has an assistant yet.'), findsOneWidget);
  });

  testWidgets('grants several people a whole provider at once, with one '
      'budget each, and lists them', (tester) async {
    await show(tester);
    await tap(tester, find.text('Grant assistants'));
    expect(tester.widget<FilledButton>(saveButton()).onPressed, isNull);
    // What a grant does and how its budget counts, behind the question
    // marks beside People and Budget (decided 3 Nov 2026).
    final note = find.textContaining('They agree once');
    final counts = find.textContaining('Empty for none.');
    expect(note, findsNothing);
    expect(counts, findsNothing);
    await tap(
      tester,
      find.descendant(
        of: find.widgetWithText(ExplainedTitle, 'People'),
        matching: find.byType(HelpButton),
      ),
    );
    expect(note, findsOneWidget);
    await tap(tester, find.text('OK'));
    await tester.ensureVisible(
      find.widgetWithText(ExplainedTitle, 'Budget, for all of them together'),
    );
    await tester.pumpAndSettle();
    await tap(
      tester,
      find.descendant(
        of: find.widgetWithText(
          ExplainedTitle,
          'Budget, for all of them together',
        ),
        matching: find.byType(HelpButton),
      ),
    );
    expect(counts, findsOneWidget);
    await tap(tester, find.text('OK'));

    await addPerson(tester, 'anna');
    await addPerson(tester, 'ben');
    expect(inSheet(find.widgetWithText(InputChip, '@anna')), findsOneWidget);
    expect(inSheet(find.widgetWithText(InputChip, '@ben')), findsOneWidget);
    await tap(
      tester,
      inSheet(find.widgetWithText(CheckboxListTile, 'Anthropic')),
    );
    await type(tester, 'Money a day', '1,5');
    await type(tester, 'Tokens a month', '2,000,000');
    await tap(tester, saveButton());

    for (final account in ['anna', 'ben']) {
      final grantee = gateway.people[account]!;
      expect(
        [for (final grant in grantee.grants) grant.assistant],
        [
          'claude',
          'opus',
        ],
      );
      expect(
        grantee.budget,
        const AssistantBudget(dailyCostMicros: 1500000, monthlyTokens: 2000000),
      );
    }
    expect(find.byType(SheetScaffold), findsNothing);
    expect(find.text('@ben'), findsOneWidget);
    expect(
      find.text(
        'Claude, Opus\n'
        '€1.50 of €1.50 left today\n'
        '2,000,000 of 2,000,000 tokens left this month\n'
        '2 not agreed to yet',
      ),
      findsNWidgets(2),
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('3 assistants · 2 people'), findsOneWidget);
  });

  testWidgets('suggests only handles there are of accounts approved '
      '(D61)', (tester) async {
    await show(tester);
    await tap(tester, find.text('Grant assistants'));

    await tester.enterText(inSheet(find.byType(TextField)).first, 'b');
    await tester.pumpAndSettle();
    expect(inSheet(find.text('@ben')), findsOneWidget);
    expect(inSheet(find.text('@bob')), findsNothing, reason: 'bob waits');

    await tester.enterText(inSheet(find.byType(TextField)).first, 'zed');
    await tester.pumpAndSettle();
    expect(
      inSheet(find.text("No account's handle starts like this.")),
      findsOneWidget,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(inSheet(find.byType(InputChip)), findsNothing);
  });

  testWidgets('a handle typed whole is added by Enter', (tester) async {
    await show(tester);
    await tap(tester, find.text('Grant assistants'));

    await tester.enterText(inSheet(find.byType(TextField)).first, '@Ben');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(inSheet(find.widgetWithText(InputChip, '@ben')), findsOneWidget);
  });

  testWidgets('names whose budget a grant replaces before it does', (
    tester,
  ) async {
    gateway.people['ben'] = AssistantGrantee(
      account: 'ben',
      handle: 'ben',
      grants: [AssistantGrant(assistant: 'local', grantedAt: DateTime(2026))],
      budget: const AssistantBudget(dailyCostMicros: 1000000),
    );
    await show(tester);
    await tap(tester, find.text('Grant assistants'));

    await addPerson(tester, 'anna');
    expect(inSheet(find.textContaining('replaces')), findsNothing);
    await addPerson(tester, 'ben');

    expect(
      inSheet(find.text('Granting replaces the budget this person has:')),
      findsOneWidget,
    );
    expect(inSheet(find.text('@ben: €1.00 a day')), findsOneWidget);
  });

  testWidgets("a limit that isn't one is said so, and nothing is sent", (
    tester,
  ) async {
    await show(tester);
    await tap(tester, find.text('Grant assistants'));
    await addPerson(tester, 'ben');
    await tap(tester, inSheet(find.widgetWithText(CheckboxListTile, 'Local')));

    await type(tester, 'Tokens a day', 'a lot');
    await tap(tester, saveButton());

    expect(inSheet(find.text('Not a number this takes')), findsOneWidget);
    expect(gateway.people, isEmpty);
  });

  testWidgets("changes a person's assistants and budget, and takes every "
      'one back after asking', (tester) async {
    gateway.people['ben'] = AssistantGrantee(
      account: 'ben',
      handle: 'ben',
      grants: [
        AssistantGrant(
          assistant: 'claude',
          grantedAt: DateTime(2026),
          agreedAt: DateTime(2026),
        ),
      ],
      budget: const AssistantBudget(dailyTokens: 1000),
    );
    await show(tester);

    await tap(tester, find.text('@ben'));
    expect(inSheet(find.text('@ben')), findsOneWidget);
    expect(
      tester
          .widget<CheckboxListTile>(
            inSheet(find.widgetWithText(CheckboxListTile, 'Claude')),
          )
          .value,
      isTrue,
    );
    expect(
      tester
          .widget<TextField>(
            inSheet(find.widgetWithText(TextField, 'Tokens a day')),
          )
          .controller!
          .text,
      '1000',
    );
    await tap(tester, inSheet(find.widgetWithText(CheckboxListTile, 'Claude')));
    await tap(tester, inSheet(find.widgetWithText(CheckboxListTile, 'Local')));
    await type(tester, 'Tokens a day', '');
    await tap(tester, saveButton());

    expect(gateway.calls, contains('change ben local'));
    expect(find.text('Local\nNo limits\n1 not agreed to yet'), findsOneWidget);

    await tap(tester, find.byTooltip('Show menu'));
    await tap(tester, find.text('Take back').last);
    expect(find.text('Take back every assistant?'), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'Take back'));

    expect(gateway.people, isEmpty);
    expect(find.text('Nobody has an assistant yet.'), findsOneWidget);
  });

  testWidgets('one granted an assistant no longer set says so, and changing '
      'takes it back', (tester) async {
    gateway.people['ben'] = AssistantGrantee(
      account: 'ben',
      handle: 'ben',
      grants: [
        AssistantGrant(assistant: 'claude', grantedAt: DateTime(2026)),
        AssistantGrant(
          assistant: 'gpt',
          assistantSet: false,
          grantedAt: DateTime(2026),
        ),
      ],
    );
    await show(tester);

    expect(find.textContaining('gpt (no longer set up)'), findsOneWidget);
    await tap(tester, find.text('@ben'));
    expect(
      inSheet(find.text('Saving takes back what is no longer set up: gpt.')),
      findsOneWidget,
    );
  });

  testWidgets('finds the people granted by the start of their handle', (
    tester,
  ) async {
    for (final account in ['anna', 'ben']) {
      gateway.people[account] = AssistantGrantee(
        account: account,
        handle: account,
        grants: [AssistantGrant(assistant: 'local', grantedAt: DateTime(2026))],
      );
    }
    await show(tester);
    expect(find.text('@anna'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'People'), 'be');
    await tester.pumpAndSettle();
    expect(find.text('@anna'), findsNothing);
    expect(find.text('@ben'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'People'), 'zed');
    await tester.pumpAndSettle();
    expect(
      find.text('Nobody with an assistant has a handle starting like this.'),
      findsOneWidget,
    );
  });

  testWidgets('an account found offers its grant, the person in the sheet '
      'already', (tester) async {
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(const InstanceOperatorScreen(), dependencies: dependencies),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Accounts'));
    await tester.enterText(find.byType(TextField), 'ben');
    await tester.pumpAndSettle();

    await tap(tester, find.byTooltip('Show menu'));
    await tap(tester, find.text('Grant assistants'));

    expect(inSheet(find.widgetWithText(InputChip, '@ben')), findsOneWidget);
  });

  testWidgets("everyone's use by UTC month, the oldest on the left, never "
      'what was asked', (tester) async {
    final now = utcMonthOf(DateTime.now());
    gateway.use[now] = [
      AssistantUse(
        assistant: 'claude',
        month: now,
        requests: 3,
        inputTokens: 1200,
        outputTokens: 300,
        costMicros: 8100,
        account: 'ben',
        handle: 'ben',
      ),
    ];
    await show(tester);

    await tap(tester, find.text('Use by month'));

    expect(find.text('Use of assistants'), findsOneWidget);
    expect(find.text('@ben'), findsOneWidget);
    expect(
      find.text('Claude · 3 requests · 1,500 tokens · €0.01'),
      findsOneWidget,
    );
    final months = find.descendant(
      of: find.byType(SegmentedButton<DateTime>),
      matching: find.byType(Text),
    );
    expect(
      tester
          .widget<SegmentedButton<DateTime>>(
            find.byType(SegmentedButton<DateTime>),
          )
          .selected,
      {now},
    );

    await tap(tester, months.first);
    expect(
      gateway.calls.last,
      'figures ${DateTime.utc(now.year, now.month - 2).toIso8601String()}',
    );
    expect(find.text('Nothing used in this month.'), findsOneWidget);
  });
}
