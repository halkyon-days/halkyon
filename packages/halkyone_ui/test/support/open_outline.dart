import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The colour of the outline drawn around [item] as the one open (a
/// `RailItem`'s, a `SidebarItem`'s); null where none is drawn.
Color? outlineOf(WidgetTester tester, Finder item) {
  final sides = [
    for (final box in tester.widgetList<DecoratedBox>(
      find.descendant(of: item, matching: find.byType(DecoratedBox)),
    ))
      if (box.decoration
          case ShapeDecoration(
            shape: OutlinedBorder(:final side),
          )
          when side.style != BorderStyle.none && side.width > 0)
        side,
  ];
  return sides.isEmpty ? null : sides.single.color;
}

/// The colours [item]'s own `Material`s fill it with.
List<Color?> fillsOf(WidgetTester tester, Finder item) => [
  for (final material in tester.widgetList<Material>(
    find.descendant(of: item, matching: find.byType(Material)),
  ))
    if (material.type != MaterialType.transparency) material.color,
];
