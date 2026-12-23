import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/open_outline.dart';
import '../support/test_app.dart';

/// A row of the open sidebar (the developer's, 17 Nov 2026): the one open
/// outlined in a subtle grey, neither filled nor recoloured, as the closed
/// rail's item is, in both themes.
void main() {
  Future<void> show(
    WidgetTester tester, {
    required bool selected,
    Brightness brightness = Brightness.light,
    List<String>? tapped,
  }) async {
    await tester.pumpWidget(
      testApp(
        brightness: brightness,
        Scaffold(
          body: SizedBox(
            width: 256,
            child: SidebarItem(
              icon: const Icon(Icons.favorite),
              title: const Text('Japanese'),
              trailing: const Text('12'),
              selected: selected,
              onTap: () => tapped?.add('Japanese'),
            ),
          ),
        ),
      ),
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets('the one open is outlined in outlineVariant, unfilled '
        '(${brightness.name})', (tester) async {
      await show(tester, selected: true, brightness: brightness);
      final scheme = Theme.of(tester.element(find.text('Japanese')))
          .colorScheme;
      final item = find.byType(SidebarItem);
      expect(outlineOf(tester, item), scheme.outlineVariant);
      expect(fillsOf(tester, item), everyElement(Colors.transparent));
    });
  }

  testWidgets('one not open has no outline', (tester) async {
    await show(tester, selected: false);
    expect(outlineOf(tester, find.byType(SidebarItem)), isNull);
  });

  testWidgets('its text and icon keep their colours, open or not', (
    tester,
  ) async {
    Color? textColour() => DefaultTextStyle.of(
      tester.element(find.text('Japanese')),
    ).style.color;
    Color? iconColour() =>
        IconTheme.of(tester.element(find.byIcon(Icons.favorite))).color;

    await show(tester, selected: false);
    final text = textColour();
    final icon = iconColour();
    await show(tester, selected: true);
    expect(textColour(), text);
    expect(iconColour(), icon);
  });

  testWidgets('it is read out as a button, selected while open, and opens '
      'on a tap', (tester) async {
    final tapped = <String>[];
    await show(tester, selected: true, tapped: tapped);
    final semantics = tester.getSemantics(find.byType(InkWell));
    expect(
      semantics,
      isSemantics(isSelected: true, isButton: true, hasSelectedState: true),
    );
    await tester.tap(find.text('Japanese'));
    expect(tapped, ['Japanese']);

    await show(tester, selected: false);
    expect(
      tester.getSemantics(find.byType(InkWell)),
      isSemantics(isSelected: false, isButton: true),
    );
  });
}
