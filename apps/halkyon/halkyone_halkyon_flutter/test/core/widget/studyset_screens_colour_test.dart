import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cards;

  setUp(() async {
    cards = FakeCardGateway();
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'languages',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Languages',
            description: RichContent.empty(),
            colorName: 'fern',
          ),
        ),
      )
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(title: 'Japanese', description: RichContent.empty()),
        ),
        parentId: 'languages',
      );
    final repository = CardRepository(cards);
    addTearDown(repository.dispose);
    await repository.create(
      'japanese',
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
  });

  Future<void> show(WidgetTester tester, String location, double width) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, cardGateway: cards),
      location: location,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// The colour the screen's wash takes.
  Color wash(WidgetTester tester) {
    final gradient = find.byType(TopGradient).last;
    return tester.widget<TopGradient>(gradient).color ??
        ScreenColor.of(tester.element(gradient));
  }

  final fern = PaletteColor.fern.background;

  for (final (name, location) in [
    ('studying it', RoutePaths.study('japanese')),
    ('its cards', RoutePaths.cardBrowser('japanese')),
    ('writing a card', RoutePaths.newCard('japanese')),
    ('a note', RoutePaths.newNote('japanese')),
    ('its dictionary', RoutePaths.dictionary('japanese')),
  ]) {
    testWidgets("$name washes in the studyset's colour, inherited from "
        'above it', (tester) async {
      await show(tester, location, 400);

      expect(wash(tester), fern);
    });
  }

  for (final (name, location) in [
    ('studying it', RoutePaths.study('japanese')),
    ('its cards', RoutePaths.cardBrowser('japanese')),
  ]) {
    testWidgets('$name, over the tabs on a wide window, sits framed in its '
        'colour, without the rail', (tester) async {
      await show(tester, location, 1200);

      expect(find.byType(NavigationRail), findsNothing);
      expect(
        tester
            .widget<ScreenTintScope>(find.byType(ScreenTintScope).last)
            .notifier!
            .color,
        fern,
      );
    });
  }
}
