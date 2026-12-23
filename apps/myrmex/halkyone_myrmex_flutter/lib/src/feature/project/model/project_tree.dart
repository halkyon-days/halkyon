import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// A project as Browse lists it (ADR 0033, D28): how deep it stands under
/// the projects it is a sub-project of, and whether it has sub-projects.
typedef ProjectNode = ({StoredProject project, int depth, bool hasChildren});

/// The person's own projects (not the Inbox, none that doesn't open) that
/// can be listed: [projects] without those.
List<StoredProject> _listed(List<StoredProject> projects) => [
  for (final project in projects)
    if (!project.inbox && project.content != null) project,
];

/// [projects] as Browse lists them (D28): each project of its own, in
/// their order, each followed by its sub-projects, one level deeper. A
/// project whose parent isn't listed (deleted, not opening here, or the
/// Inbox) stands as a project of its own; so do projects whose parents
/// run in a circle, as two devices could make them each moving one under
/// the other, so that none is lost.
List<ProjectNode> projectTree(List<StoredProject> projects) {
  final listed = _listed(projects);
  final ids = {for (final project in listed) project.id};
  final children = <String, List<StoredProject>>{};
  for (final project in listed) {
    if (project.content!.parentId case final parent?
        when ids.contains(parent)) {
      (children[parent] ??= []).add(project);
    }
  }
  final tree = <ProjectNode>[];
  final placed = <String>{};
  void place(StoredProject project, int depth) {
    if (!placed.add(project.id)) {
      return;
    }
    final below = children[project.id] ?? const [];
    tree.add((project: project, depth: depth, hasChildren: below.isNotEmpty));
    for (final child in below) {
      place(child, depth + 1);
    }
  }

  for (final project in listed) {
    if (!ids.contains(project.content!.parentId)) {
      place(project, 0);
    }
  }
  // What is left stands in a circle: each a project of its own.
  for (final project in listed) {
    place(project, 0);
  }
  return tree;
}

/// The IDs of the project [id]'s sub-projects, theirs too, at every depth.
Set<String> descendantsOf(List<StoredProject> projects, String id) {
  final found = <String>{};
  var frontier = {id};
  while (frontier.isNotEmpty) {
    frontier = {
      for (final project in projects)
        if (frontier.contains(project.content?.parentId) &&
            project.id != id &&
            found.add(project.id))
          project.id,
    };
  }
  return found;
}

/// The projects the project [id] can be moved under (D28): every one of
/// the person's own but itself and its sub-projects at every depth, which
/// would make it its own parent; for a new project ([id] null), every one.
List<StoredProject> parentChoices(List<StoredProject> projects, String? id) {
  final excluded = id == null
      ? const <String>{}
      : {
          id,
          ...descendantsOf(projects, id),
        };
  return [
    for (final node in projectTree(projects))
      if (!excluded.contains(node.project.id)) node.project,
  ];
}

/// The colour the project [id] shows in: its own, or else its nearest
/// ancestor's (a sub-project inherits it, as Learn's sub-studysets do; the
/// developer's review, 9 Nov 2026); none, the theme's, where no project up
/// to one of its own has one, or the parents run in a circle.
PaletteColor? colorOfProject(List<StoredProject> projects, String id) {
  final byId = {for (final project in projects) project.id: project};
  final seen = <String>{};
  String? at = id;
  while (at != null && seen.add(at)) {
    final content = byId[at]?.content;
    if (content == null) {
      return null;
    }
    if (content.color case final color?) {
      return color;
    }
    at = content.parentId;
  }
  return null;
}
