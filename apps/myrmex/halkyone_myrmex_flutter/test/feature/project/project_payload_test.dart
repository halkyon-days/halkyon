import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// A project's payload (ADR 0033, D6): UTF-8 JSON with its schema's version,
/// read back as it was written, and never read half.
void main() {
  ByteData json(Object value) =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(value))));

  test('a project reads back as it was written', () {
    const home = ProjectContent(
      name: 'Home',
      color: PaletteColor.fern,
      position: 2.5,
    );

    expect(decodeProject(encodeProject(home)), home);
    expect(
      decodeProject(encodeProject(ProjectContent.inbox)),
      ProjectContent.inbox,
    );
  });

  test("a project's Display reads back as it was set, by names; left "
      'as at first, nothing of it is written (D17)', () {
    const view = ProjectView(
      layout: ProjectLayout.calendar,
      completed: true,
      occurrences: true,
      grouping: TaskGrouping.label,
      sorting: TaskSorting.priority,
      date: DayRange.next7Days,
      deadline: DayRange.none,
      priorities: {Priority.p1, Priority.none},
      labelIds: {'l1'},
    );
    const home = ProjectContent(name: 'Home', view: view);
    expect(decodeProject(encodeProject(home)), home);

    final written = jsonDecode(
      utf8.decode(Uint8List.sublistView(encodeProject(home))),
    ) as Map<String, Object?>;
    expect(written['view'], {
      'layout': 'calendar',
      'completed': true,
      'occurrences': true,
      'grouping': 'label',
      'sorting': 'priority',
      'date': 'next7Days',
      'deadline': 'none',
      'priorities': ['p1', 'none'],
      'labelIds': ['l1'],
    });
  });

  test(
    "the Inbox's Calendar keeps its layout, Agenda or 3-day, written "
    "only where it isn't the Agenda (the developer's review, 7 Nov 2026)",
    () {
      const threeDay = ProjectView(
        layout: ProjectLayout.calendar,
        calendarLayout: CalendarLayout.threeDay,
      );
      expect(encodeView(threeDay), {
        'layout': 'calendar',
        'calendarLayout': 'threeDay',
      });
      expect(decodeView(encodeView(threeDay)), threeDay);
      expect(encodeView(const ProjectView(layout: ProjectLayout.calendar)), {
        'layout': 'calendar',
      });
      expect(
        decodeView({'layout': 'calendar', 'calendarLayout': 'week'}),
        const ProjectView(layout: ProjectLayout.calendar),
        reason: 'a layout this version does not know: the Agenda',
      );
    },
  );

  test('a Display value this version does not know reads as at first', () {
    final read = decodeProject(
      json({
        'schemaVersion': 1,
        'name': 'Home',
        'view': {'layout': 'timeline', 'sorting': 'mood', 'completed': true},
      }),
    );
    expect(read?.view, const ProjectView(completed: true));
    expect(
      decodeView(encodeView(const ProjectView(layout: ProjectLayout.table))),
      const ProjectView(layout: ProjectLayout.table),
    );
    const table = ProjectView(
      layout: ProjectLayout.table,
      created: DayRange.thisWeek,
      descending: true,
      columns: [TaskColumn.created, TaskColumn.task, TaskColumn.description],
      hiddenDetails: {TaskDetail.comments},
      assignees: AssigneeFilter.others,
    );
    expect(decodeView(encodeView(table)), table);
    // None chosen is left out, and one unknown is none chosen (ADR 0052,
    // D9).
    expect(encodeView(const ProjectView()), isEmpty);
    expect(decodeView({'assignees': 'robots'}).assignees, isNull);
    expect(
      decodeView({
        'columns': ['task', 'mood', 'task'],
      }).columns,
      [TaskColumn.task],
      reason: 'one unknown, one twice',
    );
  });

  test('the payload names its schema and the colour by its name', () {
    final written = jsonDecode(
      utf8.decode(
        Uint8List.sublistView(
          encodeProject(
            const ProjectContent(
              name: 'Home',
              color: PaletteColor.fern,
            ),
          ),
        ),
      ),
    ) as Map<String, Object?>;

    expect(written, {
      'schemaVersion': 1,
      'name': 'Home',
      'color': 'fern',
      'position': 0.0,
    });
  });

  test("a colour this app doesn't know is none; a newer schema, a payload "
      'without a name or one that is no JSON is skipped', () {
    expect(
      decodeProject(json({'schemaVersion': 1, 'name': 'A', 'color': 'mauve'})),
      const ProjectContent(name: 'A'),
    );
    expect(decodeProject(json({'schemaVersion': 2, 'name': 'A'})), isNull);
    expect(decodeProject(json({'schemaVersion': 1})), isNull);
    expect(decodeProject(ByteData(0)), isNull);
    expect(
      decodeProject(ByteData.sublistView(Uint8List.fromList([0xff, 0]))),
      isNull,
    );
  });

  group('since D28', () {
    Map<String, Object?> written(ByteData payload) =>
        jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
            as Map<String, Object?>;

    test('its description, parent, favourite and default Display read back '
        'as written', () {
      final garden = ProjectContent(
        name: 'Garden',
        description: noteOf('Beds and the shed'),
        parentId: 'home',
        favorite: true,
        view: const ProjectView(layout: ProjectLayout.board, completed: true),
        defaultView: const ProjectView(layout: ProjectLayout.board),
      );
      expect(decodeProject(encodeProject(garden)), garden);
      expect(written(encodeProject(garden)), {
        'schemaVersion': 1,
        'name': 'Garden',
        'position': 0.0,
        'view': {'layout': 'board', 'completed': true},
        'description': noteOf('Beds and the shed').toJson(),
        'parentId': 'home',
        'favorite': true,
        'defaultView': {'layout': 'board'},
      });
    });

    test('a payload from before reads as a project of its own, no '
        'favourite, its Display defaults as at first', () {
      final older = decodeProject(
        json({
          'schemaVersion': 1,
          'name': 'Home',
          'position': 1,
          'view': {'layout': 'calendar'},
        }),
      );
      expect(older?.description, isNull);
      expect(older?.parentId, isNull);
      expect(older?.favorite, isFalse);
      expect(older?.defaultView, const ProjectView());
      expect(older?.unknown, isEmpty);
      expect(older?.viewIsDefault, isFalse, reason: 'its Display was set');
    });

    test('what a newer version wrote that this one doesn’t know is kept, '
        'and written back as it was, however the project changes here', () {
      final newer = {
        'schemaVersion': 1,
        'name': 'Home',
        'position': 0.0,
        'icon': 'house',
        'members': ['a', 'b'],
      };
      final read = decodeProject(json(newer))!;
      expect(read.unknown, {
        'icon': 'house',
        'members': ['a', 'b'],
      });
      final renamed = read.copyWith(name: 'House');
      expect(written(encodeProject(renamed)), {...newer, 'name': 'House'});
      expect(decodeProject(encodeProject(renamed)), renamed);
    });
  });

  group('since D39', () {
    test("its calendar's feed reads back as written, none left out", () {
      const school = ProjectContent(
        name: 'School',
        calendarUrl: 'https://example.org/timetable.ics',
      );
      expect(decodeProject(encodeProject(school)), school);
      expect(
        decodeProject(encodeProject(const ProjectContent(name: 'Home')))
            ?.calendarUrl,
        isNull,
      );
      expect(
        const ProjectContent(
          name: 'School',
          calendarUrl: 'https://a.example',
        ).copyWith(calendarUrl: () => null).calendarUrl,
        isNull,
      );
    });
  });
}
