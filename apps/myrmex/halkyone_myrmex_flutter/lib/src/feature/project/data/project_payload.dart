import 'package:flutter/foundation.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// The schema of a project's payload this app writes and reads. It stays 1
/// as fields are added (D17, D28): an older version reads a project with
/// them, and keeps them as it writes the project once it knows to
/// ([ProjectContent.unknown], since D28).
const projectSchemaVersion = 1;

/// The fields of a project's payload this version reads; any other is
/// kept as it was (D28).
const _known = {
  'schemaVersion',
  'name',
  'color',
  'position',
  'view',
  'description',
  'parentId',
  'favorite',
  'defaultView',
  'calendarUrl',
};

/// [content] as its row's payload, before sealing: UTF-8 JSON, the colour by
/// its palette name; what a newer version wrote and this one doesn't know
/// as it was, beneath what this one writes.
ByteData encodeProject(ProjectContent content) =>
    encodeJson(projectSchemaVersion, {
      ...content.unknown,
      'name': content.name,
      'color': ?content.color?.name,
      'position': content.position,
      // As at first, nothing: a project's Display is written once set (D17).
      if (!content.view.isDefault) 'view': encodeView(content.view),
      'description': ?writeNote(content.description),
      'parentId': ?content.parentId,
      if (content.favorite) 'favorite': true,
      if (!content.defaultView.isDefault)
        'defaultView': encodeView(content.defaultView),
      'calendarUrl': ?content.calendarUrl,
    });

/// [view] by its values' names, those left as at first left out.
Map<String, Object?> encodeView(ProjectView view) => {
  if (view.layout != ProjectLayout.list) 'layout': view.layout.name,
  if (view.completed) 'completed': true,
  if (view.occurrences) 'occurrences': true,
  if (view.calendarLayout != CalendarLayout.agenda)
    'calendarLayout': view.calendarLayout.name,
  if (view.grouping != TaskGrouping.none) 'grouping': view.grouping.name,
  if (view.sorting != TaskSorting.manual) 'sorting': view.sorting.name,
  if (view.date != DayRange.all) 'date': view.date.name,
  if (view.deadline != DayRange.all) 'deadline': view.deadline.name,
  if (view.priorities.isNotEmpty)
    'priorities': [for (final p in view.priorities) p.name],
  if (view.labelIds.isNotEmpty) 'labelIds': [...view.labelIds],
  if (view.created != DayRange.all) 'created': view.created.name,
  if (view.descending) 'descending': true,
  if (!listEquals(view.columns, TaskColumn.shownAtFirst))
    'columns': [for (final column in view.columns) column.name],
  if (view.hiddenDetails.isNotEmpty)
    'hiddenDetails': [for (final detail in view.hiddenDetails) detail.name],
  if (view.assignees case final assignees?) 'assignees': assignees.name,
};

/// The view [json] holds; a value this version doesn't know, as at first.
ProjectView decodeView(Object? json) {
  if (json is! Map<String, Object?>) {
    return const ProjectView();
  }
  T named<T extends Enum>(List<T> values, String key, T fallback) =>
      values.asNameMap()[json[key]] ?? fallback;
  final priorities = Priority.values.asNameMap();
  final columns = TaskColumn.values.asNameMap();
  final details = TaskDetail.values.asNameMap();
  return ProjectView(
    layout: named(ProjectLayout.values, 'layout', ProjectLayout.list),
    completed: json['completed'] == true,
    occurrences: json['occurrences'] == true,
    calendarLayout: named(
      CalendarLayout.values,
      'calendarLayout',
      CalendarLayout.agenda,
    ),
    grouping: named(TaskGrouping.values, 'grouping', TaskGrouping.none),
    sorting: named(TaskSorting.values, 'sorting', TaskSorting.manual),
    date: named(DayRange.values, 'date', DayRange.all),
    deadline: named(DayRange.values, 'deadline', DayRange.all),
    priorities: {
      for (final name in json['priorities'] as List<Object?>? ?? const [])
        ?priorities[name],
    },
    labelIds: {
      for (final id in json['labelIds'] as List<Object?>? ?? const [])
        if (id is String) id,
    },
    created: named(DayRange.values, 'created', DayRange.all),
    descending: json['descending'] == true,
    columns: switch (json['columns']) {
      final List<Object?> names => [
        for (final name in names.toSet()) ?columns[name],
      ],
      _ => TaskColumn.shownAtFirst,
    },
    hiddenDetails: {
      for (final name in json['hiddenDetails'] as List<Object?>? ?? const [])
        ?details[name],
    },
    assignees: AssigneeFilter.values.asNameMap()[json['assignees']],
  );
}

/// The project [payload] holds, opened; null for one of a newer schema or one
/// it can't read. A colour it doesn't know is none; a payload of a version
/// before D28 is a project of its own, no favourite, without a
/// description, its Display's defaults as at first.
ProjectContent? decodeProject(ByteData payload) => decodeJson(
  payload,
  version: projectSchemaVersion,
  name: 'Project',
  read: (json) => ProjectContent(
    name: json['name']! as String,
    color: PaletteColor.byName(json['color'] as String?),
    position: (json['position'] as num?)?.toDouble() ?? 0,
    view: decodeView(json['view']),
    description: readNote(json['description']),
    parentId: json['parentId'] as String?,
    favorite: json['favorite'] == true,
    defaultView: decodeView(json['defaultView']),
    calendarUrl: json['calendarUrl'] as String?,
    unknown: {
      for (final MapEntry(:key, :value) in json.entries)
        if (!_known.contains(key)) key: value,
    },
  ),
);
