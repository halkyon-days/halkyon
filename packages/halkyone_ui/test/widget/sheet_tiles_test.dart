import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// A sheet's big tiles, as the assistant's + and a studyset's Add material
/// show them (the developer's, 27 Nov 2026): side by side, as many to a row
/// as fit, each as wide as the others.
void main() {
  Widget tiles(int count, {required double width, List<int>? tapped}) =>
      testApp(
        Center(
          child: SizedBox(
            width: width,
            child: SheetTiles(
              children: [
                for (var index = 0; index < count; index++)
                  SheetTile(
                    icon: LucideIcons.plus,
                    label: 'Tile $index',
                    onTap: () => tapped?.add(index),
                  ),
              ],
            ),
          ),
        ),
      );

  double rowOf(WidgetTester tester, int index) =>
      tester.getTopLeft(find.widgetWithText(SheetTile, 'Tile $index')).dy;

  testWidgets('three fill a row; more go on in rows of three on a phone', (
    tester,
  ) async {
    await tester.pumpWidget(tiles(6, width: 360));

    expect(rowOf(tester, 2), rowOf(tester, 0));
    expect(rowOf(tester, 3), greaterThan(rowOf(tester, 0)));
    expect(rowOf(tester, 5), rowOf(tester, 3));
    expect(
      tester.getSize(find.widgetWithText(SheetTile, 'Tile 0')).width,
      tester.getSize(find.widgetWithText(SheetTile, 'Tile 4')).width,
    );
  });

  testWidgets('fewer than a row share its width', (tester) async {
    await tester.pumpWidget(tiles(2, width: 360));

    expect(
      tester.getSize(find.widgetWithText(SheetTile, 'Tile 0')).width,
      greaterThan(170),
    );
  });

  testWidgets('a tap is its own', (tester) async {
    final tapped = <int>[];
    await tester.pumpWidget(tiles(4, width: 360, tapped: tapped));

    await tester.tap(find.text('Tile 3'));
    expect(tapped, [3]);
  });

  // The developer's feedback of 18 Dec 2026.
  testWidgets('showTileChoice asks on a sheet of tiles and gives the one '
      'tapped', (tester) async {
    String? chosen;
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => chosen = await showTileChoice(
              context,
              title: 'Create',
              choices: const [
                (icon: LucideIcons.libraryBig, label: 'Studyset', value: 's'),
                (icon: LucideIcons.route, label: 'Course', value: 'c'),
              ],
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Create'), findsOneWidget);
    await tester.tap(find.widgetWithText(SheetTile, 'Course'));
    await tester.pumpAndSettle();
    expect(chosen, 'c');
    expect(find.text('Create'), findsNothing);
  });
}
