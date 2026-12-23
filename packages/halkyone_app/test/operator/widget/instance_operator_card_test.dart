import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// "This instance" in an app's Settings and the count on its cogs, for
/// whoever operates the instance alone (Halkyon's ADR 0021, D34).
void main() {
  late TestAppDependencies dependencies;

  OperatedAccount waiting(String id) => OperatedAccount(
    id: id,
    handle: id,
    since: DateTime.utc(2026, 10, 24),
    waitingSince: DateTime.utc(2026, 10, 24, 9),
    words: const ['abandon', 'ability', 'able', 'about'],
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
      ..add(waiting('ben'))
      ..add(waiting('cleo'));
  });

  Future<void> show(WidgetTester tester) async {
    await tester.pumpWidget(
      testApp(
        BlocProvider(
          create: (context) =>
              OperatingCubit(AppScope.of(context).instanceOperators),
          child: Scaffold(
            appBar: AppBar(
              actions: const [
                WaitingAccountsBadge(child: Icon(LucideIcons.settings)),
              ],
            ),
            body: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [InstanceOperatorCard(below: 12), Text('Next card')],
            ),
          ),
        ),
        dependencies: dependencies,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('an operator sees how many accounts wait, on the card and the '
      'cog', (tester) async {
    await show(tester);

    expect(find.text('This instance'), findsOneWidget);
    expect(find.text('Accounts and operators'), findsOneWidget);
    expect(find.text('2 accounts wait for approval'), findsOneWidget);
    expect(find.widgetWithText(CountBadge, '2'), findsOneWidget);
    expect(find.widgetWithText(Badge, '2'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('2 accounts wait for approval')),
      findsWidgets,
    );
  });

  testWidgets('the card leads to the screen where they are approved', (
    tester,
  ) async {
    await show(tester);

    await tester.tap(find.text('Accounts and operators'));
    await tester.pumpAndSettle();
    expect(find.text('2 accounts wait for approval'), findsOneWidget);
    await tester.tap(find.text('Waiting'));
    await tester.pumpAndSettle();

    expect(find.text('@ben'), findsOneWidget);
    expect(find.text('@cleo'), findsOneWidget);
  });

  testWidgets('nobody waiting, the card says so and the cog carries '
      'nothing', (tester) async {
    dependencies.operatorGateway.accounts
      ..remove('ben')
      ..remove('cleo');
    await show(tester);

    expect(find.text('Nobody waits for approval'), findsOneWidget);
    expect(find.byType(CountBadge), findsNothing);
    expect(find.byType(Badge), findsNothing);
  });

  testWidgets("someone who doesn't operate the instance sees neither card "
      'nor count, nor the room for them', (tester) async {
    dependencies.operatorGateway.operates = false;
    await show(tester);

    expect(find.text('This instance'), findsNothing);
    expect(find.byType(Badge), findsNothing);
    expect(tester.getTopLeft(find.text('Next card')).dy, kToolbarHeight);
  });
}
