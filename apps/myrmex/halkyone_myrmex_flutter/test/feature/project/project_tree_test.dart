import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// Sub-projects (ADR 0033, D28): Browse lists each under its parent, and a
/// project is never moved under itself or a project below it.
void main() {
  StoredProject project(String id, {String? parent}) =>
      StoredProject(id, ProjectContent(name: id, parentId: parent));

  final projects = [
    const StoredProject('inbox', ProjectContent.inbox, inbox: true),
    project('Home'),
    project('Work'),
    project('Garden', parent: 'Home'),
    project('Beds', parent: 'Garden'),
    project('Kitchen', parent: 'Home'),
    const StoredProject('locked', null),
  ];

  test('each project is followed by its sub-projects, a level deeper, in '
      'their order; the Inbox and what does not open are left out', () {
    expect(
      [
        for (final node in projectTree(projects))
          (node.project.id, node.depth, node.hasChildren),
      ],
      [
        ('Home', 0, true),
        ('Garden', 1, true),
        ('Beds', 2, false),
        ('Kitchen', 1, false),
        ('Work', 0, false),
      ],
    );
  });

  test('a project whose parent is gone, or whose parents run in a circle, '
      'stands as a project of its own, none lost', () {
    final tree = projectTree([
      project('Orphan', parent: 'deleted'),
      project('A', parent: 'B'),
      project('B', parent: 'A'),
    ]);
    expect([for (final node in tree) node.project.id], ['Orphan', 'A', 'B']);
    expect(tree.first.depth, 0);
  });

  test('a project is offered as a parent but for itself and its '
      'sub-projects at every depth', () {
    expect(descendantsOf(projects, 'Home'), {'Garden', 'Beds', 'Kitchen'});
    expect(
      [for (final choice in parentChoices(projects, 'Garden')) choice.id],
      ['Home', 'Kitchen', 'Work'],
    );
    expect(
      [for (final choice in parentChoices(projects, 'Home')) choice.id],
      ['Work'],
    );
    expect(
      [for (final choice in parentChoices(projects, null)) choice.id],
      ['Home', 'Garden', 'Beds', 'Kitchen', 'Work'],
    );
  });

  group('Given sub-projects without a colour of their own (inheriting, as '
      "Learn's sub-studysets; the developer's review, 9 Nov 2026),", () {
    StoredProject coloured(String id, PaletteColor? color, {String? parent}) =>
        StoredProject(
          id,
          ProjectContent(name: id, color: color, parentId: parent),
        );
    final family = [
      coloured('Home', PaletteColor.fern),
      coloured('Garden', null, parent: 'Home'),
      coloured('Beds', null, parent: 'Garden'),
      coloured('Kitchen', PaletteColor.carrot, parent: 'Home'),
      coloured('Plain', null),
      coloured('A', null, parent: 'B'),
      coloured('B', null, parent: 'A'),
    ];

    test("then each shows its nearest ancestor's colour, at any depth.", () {
      expect(colorOfProject(family, 'Garden'), PaletteColor.fern);
      expect(colorOfProject(family, 'Beds'), PaletteColor.fern);
    });

    test("then a colour of its own wins over its parent's.", () {
      expect(colorOfProject(family, 'Kitchen'), PaletteColor.carrot);
    });

    test('then a project of its own without one, a circle of parents and '
        "an unknown project show the theme's (none).", () {
      expect(colorOfProject(family, 'Plain'), isNull);
      expect(colorOfProject(family, 'A'), isNull);
      expect(colorOfProject(family, 'missing'), isNull);
    });
  });
}
