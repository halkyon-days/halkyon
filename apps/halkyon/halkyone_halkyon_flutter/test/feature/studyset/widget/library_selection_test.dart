import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show SharedSpaceGateway, SpaceInfo, SpaceRefusal, SpaceRefused;
import 'package:halkyone_app/testing.dart'
    show FakeSharedKeysServer, FakeSharedSpaceServer;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/selectable_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// Selecting several studysets in the Library to delete them together (the
/// developer's, 20 Dec 2026).
void main() {
  late FakeStudysetGateway gateway;
  late FakeCardGateway cardGateway;

  setUp(() {
    gateway = FakeStudysetGateway();
    cardGateway = FakeCardGateway();
    // The newest first: A, B, C, D.
    for (final (index, title) in ['A', 'B', 'C', 'D'].indexed) {
      gateway.receiveRemoteChange(
        title,
        encodeStudysetPayload(StudysetContent.titled('Set $title')),
        updatedAt: DateTime.now().toUtc().subtract(Duration(hours: index + 1)),
      );
    }
  });

  Future<void> show(WidgetTester tester, {SharedSpaceGateway? spaces}) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: gateway,
        cardGateway: cardGateway,
        sharedSpaces: spaces,
      ),
      location: RoutePaths.library,
    );
  }

  Future<void> startSelecting(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select studysets'));
    await tester.pumpAndSettle();
  }

  Future<void> tapCard(WidgetTester tester, String title) async {
    await tester.tap(find.widgetWithText(SelectableCard, title));
    await tester.pumpAndSettle();
  }

  /// Lets the fake core's answers through.
  Future<void> answered(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(Duration.zero);
    }
    await tester.pumpAndSettle();
  }

  Future<void> delete(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Delete the selected'));
    await answered(tester);
  }

  Set<String> selected(WidgetTester tester) => {
    for (final card in tester.widgetList<SelectableCard>(
      find.byType(SelectableCard),
    ))
      if (card.selected) card.title,
  };

  testWidgets('a tap selects a card rather than opening it, Shift selects on '
      'from the one before, and all shown can be selected; Escape stops', (
    tester,
  ) async {
    await show(tester);
    await startSelecting(tester);
    expect(find.text('0 selected'), findsOneWidget);

    await tapCard(tester, 'Set A');
    expect(selected(tester), {'Set A'});
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tapCard(tester, 'Set C');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(selected(tester), {'Set A', 'Set B', 'Set C'});
    await tapCard(tester, 'Set B');
    expect(selected(tester), {'Set A', 'Set C'});
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.byTooltip('Select all shown'));
    await tester.pumpAndSettle();
    expect(selected(tester), {'Set A', 'Set B', 'Set C', 'Set D'});

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(SelectableCard), findsNothing);
    expect(find.text('Library'), findsWidgets);
  });

  testWidgets('deleting asks once, naming each and warning of one not empty; '
      'they wait in Recently deleted, and Undo brings them back', (
    tester,
  ) async {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    await cards.create(
      'B',
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
    await show(tester);
    await startSelecting(tester);
    await tapCard(tester, 'Set A');
    await tapCard(tester, 'Set B');

    // Cancelled, nothing goes and the selection stays.
    await delete(tester);
    expect(find.text('Delete 2 studysets?'), findsOneWidget);
    final sheet = find.byType(SheetScaffold);
    for (final text in ['Set A', 'Set B', '1 flashcard']) {
      expect(
        find.descendant(of: sheet, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(find.textContaining("1 of them isn't empty"), findsOneWidget);
    expect(find.text('Moved to Recently deleted (2)'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(selected(tester), {'Set A', 'Set B'});

    await delete(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await answered(tester);
    expect(find.text('Set A'), findsNothing);
    expect(find.text('Set B'), findsNothing);
    expect(find.text('Set C'), findsOneWidget);
    expect(find.byType(SelectableCard), findsNothing);
    expect(gateway.deleted, isEmpty, reason: 'waiting, not gone');

    await tester.tap(find.text('Undo'));
    await answered(tester);
    expect(find.text('Set A'), findsOneWidget);
    expect(find.text('Set B'), findsOneWidget);
  });

  testWidgets("a shared one of the person's goes for everyone, for good, as "
      "the sheet says; another's stays", (tester) async {
    final server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('ada', handle: 'ada');
    final spaces = server.as('ada');
    final own = await spaces.create('studyset');
    gateway.shared
      ..['A'] = (space: own, viewOnly: false)
      ..['B'] = (space: 'somebody-elses', viewOnly: false);
    await show(tester, spaces: _Deleting(spaces, gateway));
    await startSelecting(tester);
    await tapCard(tester, 'Set A');
    await tapCard(tester, 'Set B');
    await delete(tester);

    expect(find.text('Delete 1 studyset?'), findsOneWidget);
    expect(
      find.text('Deleted for everyone, for good (1)'),
      findsOneWidget,
    );
    expect(find.text('Not yours to delete (1)'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete for good'));
    await answered(tester);

    expect(await spaces.mine(), isEmpty);
    expect(find.text('Set A'), findsNothing);
    expect(find.text('Set B'), findsOneWidget);
    expect(find.text('1 studyset deleted'), findsOneWidget);
  });

  testWidgets('one only viewed cannot be selected', (tester) async {
    gateway.shared['A'] = (space: 'somebody-elses', viewOnly: true);
    await show(tester);
    await startSelecting(tester);
    await tester.tap(find.byTooltip('Select all shown'));
    await tester.pumpAndSettle();

    expect(selected(tester), {'Set B', 'Set C', 'Set D'});
  });

  testWidgets('where deleting one fails, it shows again and is named', (
    tester,
  ) async {
    final server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('ada', handle: 'ada');
    final own = await server.as('ada').create('studyset');
    gateway.shared['A'] = (space: own, viewOnly: false);
    await show(tester, spaces: _Refusing(server.as('ada')));
    await startSelecting(tester);
    await tapCard(tester, 'Set A');
    await delete(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete for good'));
    await answered(tester);

    expect(
      find.text("1 studyset couldn't be deleted: Set A"),
      findsOneWidget,
    );
    expect(find.text('Set A'), findsOneWidget);
  });
}

/// The instance refusing every deletion.
final class _Refusing(final SharedSpaceGateway _spaces)
    extends Fake
    implements SharedSpaceGateway {
  @override
  Future<List<SpaceInfo>> mine() => _spaces.mine();

  @override
  Future<void> delete(String space) async =>
      throw const SpaceRefused(SpaceRefusal.notAllowed);
}

/// The instance, a space deleted there gone from this device's [_rows] too,
/// as the next sync takes it.
final class _Deleting(
  final SharedSpaceGateway _spaces,
  final FakeStudysetGateway _rows,
) extends Fake implements SharedSpaceGateway {
  @override
  Future<List<SpaceInfo>> mine() => _spaces.mine();

  @override
  Future<void> delete(String space) async {
    await _spaces.delete(space);
    for (final MapEntry(:key, :value) in _rows.shared.entries.toList()) {
      if (value.space == space) {
        await _rows.delete(key);
      }
    }
  }
}
