import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// The search every list has, and the chips narrowing it (ADR 0061).
void main() {
  testWidgets('the search hands on what is typed, and × clears it, shown '
      'only once there is something to clear', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: ListSearchBar(hintText: 'Search books', onChanged: changes.add),
        ),
      ),
    );
    expect(find.text('Search books'), findsOneWidget);
    expect(find.byIcon(LucideIcons.x), findsNothing);

    await tester.enterText(find.byType(TextField), 'kanji');
    await tester.pump();
    expect(changes, ['kanji']);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(changes, ['kanji', '']);
    expect(find.text('kanji'), findsNothing);
    expect(find.byIcon(LucideIcons.x), findsNothing);
  });

  testWidgets('it stops at the length every search has', (tester) async {
    await tester.pumpWidget(
      testApp(const Scaffold(body: ListSearchBar(hintText: 'Search'))),
    );
    await tester.enterText(find.byType(TextField), 'a' * 300);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      hasLength(TextLimits.search),
    );
  });

  testWidgets('it is rounded and filled, and as high with a text as without', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Align(
            child: ListSearchBar(hintText: 'Search', controller: controller),
          ),
        ),
      ),
    );
    final empty = tester.getSize(find.byType(ListSearchBar));
    expect(empty.height, ListSearchBar.height);

    controller.text = 'kanji';
    await tester.pump();
    expect(tester.getSize(find.byType(ListSearchBar)), empty);
  });

  testWidgets('it fills its height on the desktop too, so that a button '
      'beside it is centred on it', (tester) async {
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Row(
            children: [
              const Expanded(child: ListSearchBar(hintText: 'Search')),
              IconButton(icon: const Icon(LucideIcons.x), onPressed: () {}),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getCenter(find.byType(EditableText)).dy,
      tester.getCenter(find.byIcon(LucideIcons.x)).dy,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('a filter chip stands for one filter, marked while it narrows, '
      'and opens its sheet', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: ListFilters(
            children: [
              ListFilterChip(
                icon: LucideIcons.user,
                label: 'Author',
                onOpen: () => opened++,
              ),
              ListFilterChip(
                icon: LucideIcons.calendar,
                label: '2021',
                narrows: true,
                onOpen: () {},
              ),
            ],
          ),
        ),
      ),
    );
    bool marked(String label) => tester
        .widget<FilterChip>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(FilterChip),
          ),
        )
        .selected;
    expect(marked('Author'), isFalse);
    expect(marked('2021'), isTrue);

    await tester.tap(find.text('Author'));
    expect(opened, 1);
  });

  testWidgets("the filters stay in one row, swiped sideways where they don't "
      "fit (the developer's, 27 Nov 2026)", (tester) async {
    tester.view.physicalSize = const Size(300, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: ListFilters(
            children: [
              for (final label in ['Author', 'Publisher', 'Genre', 'Year'])
                ListFilterChip(
                  icon: LucideIcons.user,
                  label: label,
                  onOpen: () {},
                ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getTopLeft(find.text('Year')).dy,
      tester.getTopLeft(find.text('Author')).dy,
    );
    expect(find.text('Year').hitTestable(), findsNothing);
    await tester.drag(find.text('Author'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Year').hitTestable(), findsOneWidget);
  });

  testWidgets('a sheet of values ticks several, every change at once, says '
      'how many hold each, and finds one among many', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var chosen = <String>{};
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showFilterValuesSheet(
                context,
                title: 'Author',
                values: [
                  for (var i = 1; i <= 20; i++) (value: 'Author $i', count: i),
                ],
                chosen: const {'Author 2'},
                onChanged: (values) => chosen = values,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Author 1'));
    await tester.pump();
    expect(chosen, {'Author 1', 'Author 2'});
    await tester.tap(find.text('Author 2'));
    await tester.pump();
    expect(chosen, {'Author 1'});

    await tester.enterText(find.byType(TextField), '17');
    await tester.pump();
    expect(find.text('Author 17'), findsOneWidget);
    expect(find.text('Author 1'), findsNothing);
  });

  testWidgets('a sheet of thousands of values builds only those in view, '
      'shows each as it is labelled, and finds it by label and value', (
    tester,
  ) async {
    var chosen = <String>{};
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showFilterValuesSheet(
                context,
                title: 'Author',
                values: [
                  for (var i = 1; i <= 5000; i++) (value: 'Ann $i', count: i),
                ],
                labelOf: (value) => '${value.split(' ').last}, Ann',
                chosen: const {},
                onChanged: (values) => chosen = values,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile).evaluate().length, lessThan(40));
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField), '4711, a');
    await tester.pump();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    await tester.tap(find.text('4711, Ann'));
    await tester.pump();
    expect(chosen, {'Ann 4711'});

    await tester.enterText(find.byType(TextField), 'ann 4711');
    await tester.pump();
    expect(find.text('4711, Ann'), findsOneWidget);
  });

  testWidgets('a sheet of choices picks one, at once, or any', (tester) async {
    final picked = <String?>[];
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showFilterChoiceSheet<String>(
                context,
                title: 'Tag',
                choices: const [(null, 'All tags'), ('1', 'noun')],
                chosen: null,
                onChanged: picked.add,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('noun'));
    await tester.pump();
    await tester.tap(find.text('All tags'));
    await tester.pump();

    expect(picked, ['1', null]);
    expect(find.byType(TextField), findsNothing);
  });

  test('a chip says its name, the one value chosen, or how many', () {
    expect(filterLabel('Author', const {}), 'Author');
    expect(filterLabel('Author', const {'Ann Lee'}), 'Ann Lee');
    expect(filterLabel('Author', const {'Ann Lee', 'Bo Orr'}), 'Author (2)');
  });
}
