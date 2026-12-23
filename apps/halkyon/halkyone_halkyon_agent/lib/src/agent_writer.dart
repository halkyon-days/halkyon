import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';

/// What the agent writes itself (Halkyon's ADR 0044, D10 as amended on 20 Dec
/// 2026): in the studysets it is an Editor of alone, its role looked at anew
/// for every call. It deletes nothing. A change names the version of the item
/// it was read in, and is refused once somebody changed it since. Every item
/// of a call is looked at before the first is written. Each call says the ids
/// and versions written.
class AgentWriter(final AgentLibrary _library) {
  /// The longest title and script the app's fields take (its `TextLimits`,
  /// which need Flutter).
  static const _longestTitle = 120;
  static const _longestCode = 20000;

  /// Writes cards into the studyset [studysetId], in their order: those with
  /// an `id` changed by the parts given, the others new, at its end.
  Future<List<Map<String, Object?>>> cards(
    String studysetId,
    List<Map<String, Object?>> items,
  ) async {
    await _writable(studysetId);
    final there = {
      for (final card in await _library.cards.cardsOf(studysetId))
        card.id: card,
    };
    final written = <({Card? card, CardContent content})>[];
    for (final (i, json) in items.indexed) {
      final item = _Item(json, 'Card ${i + 1}', const {
        'type',
        'front',
        'back',
        'reading',
        'meanings',
        'hints',
        'explanation',
      });
      final card = item.existing(there, 'card', studysetId, (c) => c.heads);
      final type = item.text('type');
      final cardType = card == null
          ? CardType.values
                .where((t) => t.name == (type ?? CardType.frontBack.name))
                .firstOrNull
          : card.content.type;
      if (cardType == null ||
          !AgentLibrary.writableTypes.contains(cardType) ||
          (type != null && type != cardType.name)) {
        item.refuse(
          'cards are frontBack or vocabulary here, and keep their type.',
        );
      }
      if (card == null) {
        item.needs('front');
      }
      written.add((
        card: card,
        content: AgentLibrary.withParts(
          card?.content ??
              CardContent(
                type: cardType,
                front: RichContent.empty(),
                back: RichContent.empty(),
              ),
          front: item.text('front'),
          back: item.text('back'),
          reading: item.text('reading'),
          meanings: item.texts('meanings'),
          hints: item.texts('hints'),
          explanation: item.text('explanation'),
        ),
      ));
    }
    final made = await _library.cards.createAll(studysetId, [
      for (final (:card, :content) in written)
        if (card == null) content,
    ]);
    for (final (:card, :content) in written) {
      if (card != null) {
        await _library.cards.save(card, content);
      }
    }
    final ids = made.iterator;
    final now = {
      for (final card in await _library.cards.cardsOf(studysetId))
        card.id: versionOf(card.heads),
    };
    return [
      for (final (:card, content: _) in written)
        _said(card?.id ?? (ids..moveNext()).current, now),
    ];
  }

  /// Writes notes into the studyset [studysetId], as [cards] does.
  Future<List<Map<String, Object?>>> notes(
    String studysetId,
    List<Map<String, Object?>> items,
  ) async {
    await _writable(studysetId);
    final there = {
      for (final note in await _library.notes.notesOf(studysetId))
        note.id: note,
    };
    final written = <({Note? note, NoteContent content})>[];
    for (final (i, json) in items.indexed) {
      final item = _Item(json, 'Note ${i + 1}', const {'title', 'body'});
      final note = item.existing(there, 'note', studysetId, (n) => n.heads);
      if (note == null) {
        item
          ..needs('title')
          ..needs('body');
      }
      var content = note?.content ?? NoteContent.empty();
      if (item.title('title') case final title?) {
        content = content.withField(NoteField.title, title);
      }
      if (item.rich('body') case final body?) {
        content = content.withField(NoteField.body, body);
      }
      written.add((note: note, content: content));
    }
    final ids = <String>[];
    for (final (:note, :content) in written) {
      if (note == null) {
        ids.add((await _library.notes.create(studysetId, content)).noteId);
      } else {
        await _library.notes.saveEdit(note.id, content, basedOn: note.heads);
        ids.add(note.id);
      }
    }
    final now = {
      for (final note in await _library.notes.notesOf(studysetId))
        note.id: versionOf(note.heads),
    };
    return [for (final id in ids) _said(id, now)];
  }

  /// Changes what the studyset or topic [id] itself says: its title, tagline,
  /// introduction, subject and colour (the developer's, 20 Dec 2026), as a
  /// person who is an Editor does under Edit. Who shares it, where it stands
  /// and whether it is archived or goes stay people's.
  Future<Map<String, Object?>> studyset(
    String id, {
    String? version,
    String? title,
    String? tagline,
    String? introduction,
    String? subject,
    String? color,
  }) async {
    final shared = await _writable(id);
    final item = _Item(
      {
        'id': id,
        'version': version,
        'title': title,
        'tagline': tagline,
        'introduction': introduction,
        'subject': subject,
        'color': color,
      },
      'The studyset',
      _studysetParts,
    );
    final studyset = item.existing(
      shared,
      'studyset',
      id,
      null,
      version: (studyset) => versionOfStudyset(studyset.content),
    )!;
    if (subject != null && studyset.parentId != null) {
      item.refuse("a topic's subject is its studyset's: give it there.");
    }
    await _library.studysets.updateContent(
      id,
      _studysetWith(studyset.content, item),
    );
    return await _saidStudyset(id);
  }

  static const _studysetParts = {
    'title',
    'tagline',
    'introduction',
    'subject',
    'color',
  };

  /// [before] with what [item] gives of [_studysetParts]. A subject brings its
  /// colour, as chosen in the app, unless one is given.
  static StudysetContent _studysetWith(StudysetContent before, _Item item) {
    final subject = item.oneOf('subject', [
      for (final subject in Subject.values) subject.id,
    ]);
    final tagline = item.text('tagline')?.trim();
    if (tagline != null && tagline.length > _longestTitle) {
      item.refuse('"tagline" has $_longestTitle characters at most.');
    }
    return before
        .copyWith(
          title: item.title('title'),
          description: item.rich('introduction'),
        )
        .withDetails(
          secondaryTitle: switch (tagline) {
            null => before.secondaryTitle,
            '' => null,
            final tagline => tagline,
          },
          license: before.license,
          licenseHolder: before.licenseHolder,
          licenseYear: before.licenseYear,
        )
        .withLook(
          subject: subject ?? before.subject,
          colorName:
              item.oneOf('color', studysetColorNames) ??
              Subject.byId(subject)?.colorName ??
              before.colorName,
        );
  }

  Future<Map<String, Object?>> _saidStudyset(String id) async => _said(id, {
    for (final studyset in await _library.studysets.all())
      studyset.id: versionOfStudyset(studyset.content),
  });

  /// Makes a topic in the studyset or topic [parentId], or changes the topic
  /// [id] there.
  Future<Map<String, Object?>> topic(
    String parentId, {
    String? id,
    String? version,
    String? title,
    String? tagline,
    String? introduction,
    String? color,
  }) async {
    final shared = await _writable(parentId);
    final item = _Item(
      {
        'id': id,
        'version': version,
        'title': title,
        'tagline': tagline,
        'introduction': introduction,
        'color': color,
      },
      'The topic',
      _studysetParts.difference(const {'subject'}),
    );
    final topic = item.existing(
      {
        for (final studyset in shared.values)
          if (studyset.parentId == parentId) studyset.id: studyset,
      },
      'topic',
      parentId,
      null,
      version: (studyset) => versionOfStudyset(studyset.content),
    );
    if (topic == null) {
      item.needs('title');
    } else {
      _editable(topic);
    }
    final content = _studysetWith(
      topic?.content ?? StudysetContent.titled(''),
      item,
    );
    final written =
        topic?.id ??
        await _library.studysets.create(content, parentId: parentId);
    if (topic != null) {
      await _library.studysets.updateContent(written, content);
    }
    return await _saidStudyset(written);
  }

  /// Makes a learning path in the studyset [studysetId], or changes the path
  /// [id] there.
  Future<Map<String, Object?>> path(
    String studysetId, {
    String? id,
    String? version,
    String? title,
    String? tagline,
    String? description,
  }) async {
    await _writable(studysetId);
    final item = _Item(
      {
        'id': id,
        'version': version,
        'title': title,
        'tagline': tagline,
        'description': description,
      },
      'The path',
      const {'title', 'tagline', 'description'},
    );
    final path = item.existing(
      {
        for (final path in await _library.paths.pathsOf(studysetId))
          path.id: path,
      },
      'path',
      studysetId,
      null,
      version: (path) => versionOfPath(path.content),
    );
    if (path == null) {
      item.needs('title');
    }
    final before = path?.content ?? LearningPathContent.titled('');
    final content = LearningPathContent(
      title: item.title('title') ?? before.title,
      secondaryTitle: tagline ?? before.secondaryTitle,
      description: item.rich('description') ?? before.description,
      published: before.published,
    );
    final written =
        path?.id ?? await _library.paths.createPath(studysetId, content);
    if (path != null) {
      await _library.paths.updatePath(written, content);
    }
    return _said(written, {
      for (final path in await _library.paths.pathsOf(studysetId))
        path.id: versionOfPath(path.content),
    });
  }

  /// Writes steps into the path [pathId] of the studyset [studysetId], as
  /// [cards] does.
  Future<List<Map<String, Object?>>> steps(
    String studysetId,
    String pathId,
    List<Map<String, Object?>> items,
  ) async {
    await _writable(studysetId);
    if (!(await _library.paths.pathIdsIn(studysetId)).contains(pathId)) {
      throw AgentRefused('No path $pathId in $studysetId.');
    }
    final there = {
      for (final step in await _library.paths.stepsOf(pathId)) step.id: step,
    };
    final written =
        <({LearningPathStep? step, StepKind kind, StepContent content})>[];
    for (final (i, json) in items.indexed) {
      final item = _Item(json, 'Step ${i + 1}', const {
        'kind',
        'title',
        'body',
        'exercise',
        'right_feedback',
        'wrong_feedback',
        'sources',
      });
      final step = item.existing(there, 'step', pathId, (s) => s.heads);
      final named = item.text('kind');
      final kind =
          step?.kind ??
          StepKind.values.where((k) => k.name == named).firstOrNull ??
          item.refuse(
            'a step is of a kind: '
            '${StepKind.values.map((k) => k.name).join(', ')}.',
          );
      if (named != null && named != kind.name) {
        item.refuse('it is a ${kind.name} step and stays one.');
      }
      written.add((
        step: step,
        kind: kind,
        content: stepWith(
          step?.content ?? StepContent.empty(kind),
          kind,
          title: item.title('title'),
          body: item.text('body'),
          exercise: item.object('exercise'),
          rightFeedback: item.text('right_feedback'),
          wrongFeedback: item.text('wrong_feedback'),
          sources: item.list('sources'),
        ),
      ));
    }
    final made = await _library.paths.createSteps(pathId, [
      for (final (:step, :kind, :content) in written)
        if (step == null) (kind: kind, content: content),
    ]);
    for (final (:step, kind: _, :content) in written) {
      if (step != null) {
        await _library.paths.saveStep(step.id, content, basedOn: step.heads);
      }
    }
    final ids = made.iterator;
    final now = {
      for (final step in await _library.paths.stepsOf(pathId))
        step.id: versionOf(step.heads),
    };
    return [
      for (final (:step, kind: _, content: _) in written)
        _said(step?.id ?? (ids..moveNext()).current, now),
    ];
  }

  /// Makes a practice environment in the studyset [studysetId], or changes
  /// the one [json] names.
  Future<Map<String, Object?>> environment(
    String studysetId,
    Map<String, Object?> json,
  ) async {
    await _writable(studysetId);
    final item = _Item(json, 'The environment', const {
      'title',
      'release',
      'cpus',
      'memory_mb',
      'disk_gb',
      'cloud_init',
      'fresh_vm',
    });
    final environment = item.existing(
      {
        for (final environment in await _library.practice.environmentsOf(
          studysetId,
        ))
          environment.id: environment,
      },
      'environment',
      studysetId,
      (e) => e.heads,
    );
    if (environment == null) {
      item.needs('title');
    }
    final before = environment?.content ?? const EnvironmentContent(title: '');
    final release = item.text('release') ?? before.release;
    if (release.trim().isEmpty) {
      item.refuse('it needs a release, such as 24.04.');
    }
    final content = EnvironmentContent(
      title: item.title('title') ?? before.title,
      release: release,
      cpus: item.number('cpus') ?? before.cpus,
      memoryMb: item.number('memory_mb') ?? before.memoryMb,
      diskGb: item.number('disk_gb') ?? before.diskGb,
      cloudInit: item.code('cloud_init') ?? before.cloudInit,
      freshVm: item.yes('fresh_vm') ?? before.freshVm,
    );
    final written =
        environment?.id ??
        (await _library.practice.createEnvironment(studysetId, content)).id;
    if (environment != null) {
      await _library.practice.saveEnvironment(
        written,
        content,
        basedOn: environment.heads,
      );
    }
    return _said(written, {
      for (final environment in await _library.practice.environmentsOf(
        studysetId,
      ))
        environment.id: versionOf(environment.heads),
    });
  }

  /// Writes scenarios of the environment [environmentId], the studyset
  /// [studysetId]'s or one's above it, into [studysetId], as [cards] does.
  Future<List<Map<String, Object?>>> scenarios(
    String studysetId,
    String environmentId,
    List<Map<String, Object?>> items,
  ) async {
    final shared = await _writable(studysetId);
    var found = false;
    for (
      var above = shared[studysetId];
      above != null && !found;
      above = shared[above.parentId]
    ) {
      found = (await _library.practice.environmentsOf(
        above.id,
      )).any((environment) => environment.id == environmentId);
    }
    if (!found) {
      throw AgentRefused(
        'No environment $environmentId in $studysetId or above it.',
      );
    }
    final there = {
      for (final scenario in await _library.practice.scenariosOf(studysetId))
        if (scenario.environmentId == environmentId) scenario.id: scenario,
    };
    final written = <({PracticeScenario? scenario, ScenarioContent content})>[];
    for (final (i, json) in items.indexed) {
      final item = _Item(json, 'Scenario ${i + 1}', const {
        'title',
        'task',
        'setup',
        'check',
        'hints',
        'solution',
      });
      final scenario = item.existing(
        there,
        'scenario',
        environmentId,
        (s) => s.heads,
      );
      if (scenario == null) {
        item
          ..needs('title')
          ..needs('task')
          ..needs('check');
      }
      final before = scenario?.content;
      final content = ScenarioContent(
        title: item.title('title') ?? before!.title,
        task: item.rich('task') ?? before!.task,
        setup: item.code('setup') ?? before?.setup ?? '',
        check: item.code('check') ?? before!.check,
        hints: switch (item.texts('hints')) {
          final hints? => [
            for (final hint in hints) AgentLibrary.markdown(hint),
          ],
          null => before?.hints ?? const [],
        },
        solution: item.rich('solution') ?? before?.solution,
      );
      if (content.task.isBlank || content.check.trim().isEmpty) {
        item.refuse('it needs a task and a check.');
      }
      written.add((scenario: scenario, content: content));
    }
    final ids = <String>[];
    for (final (:scenario, :content) in written) {
      if (scenario == null) {
        final made = await _library.practice.createScenario(
          studysetId,
          environmentId,
          content,
        );
        ids.add(made.id);
      } else {
        await _library.practice.saveScenario(
          scenario.id,
          content,
          basedOn: scenario.heads,
        );
        ids.add(scenario.id);
      }
    }
    final now = {
      for (final scenario in await _library.practice.scenariosOf(studysetId))
        scenario.id: versionOf(scenario.heads),
    };
    return [for (final id in ids) _said(id, now)];
  }

  /// Refuses the studyset [id] unless the agent is an Editor of it.
  Future<void> refuseUnlessEditor(String id) async => await _writable(id);

  /// The studysets shared with the agent, [id] one it is an Editor of.
  Future<Map<String, Studyset>> _writable(String id) async {
    final shared = await _library.sharedById();
    _editable(_library.sharedOne(shared, id));
    return shared;
  }

  static void _editable(Studyset studyset) {
    if (studyset.viewOnly) {
      throw AgentRefused(
        'You are a Viewer of ${studyset.id} and write nothing there: suggest '
        'it instead.',
      );
    }
  }

  static Map<String, Object?> _said(String id, Map<String, String> versions) =>
      {'id': id, 'version': versions[id]};
}

/// [content] of a step of [kind] with the parts given, each in Markdown;
/// refused where it isn't a step of it.
StepContent stepWith(
  StepContent content,
  StepKind kind, {
  String? title,
  String? body,
  Map<String, Object?>? exercise,
  String? rightFeedback,
  String? wrongFeedback,
  List<Object?>? sources,
}) {
  final Exercise? parsed;
  try {
    parsed = exercise == null
        ? content.exercise
        : kind.isExercise
        ? exerciseFromJson(kind, exercise)
        : throw const AgentRefused('An info step has no exercise.');
  } on FormatException catch (error) {
    throw AgentRefused('Not a ${kind.name} exercise: ${error.message}');
  }
  if (kind.isExercise && parsed == null) {
    throw AgentRefused('A ${kind.name} step needs its exercise.');
  }
  return StepContent(
    title: title ?? content.title,
    body: body == null ? content.body : AgentLibrary.markdown(body),
    exercise: parsed,
    rightFeedback: rightFeedback == null
        ? content.rightFeedback
        : AgentLibrary.markdown(rightFeedback),
    wrongFeedback: wrongFeedback == null
        ? content.wrongFeedback
        : AgentLibrary.markdown(wrongFeedback),
    sources: sources == null ? content.sources : sourcesOf(sources),
    published: content.published,
  );
}

/// The sources [json] lists, as `read_studyset` reads them.
List<Source> sourcesOf(List<Object?> json) {
  try {
    return [for (final source in json) Source.fromJson(source)];
  } on Object catch (error) {
    throw AgentRefused(
      'Not a list of sources as read_studyset reads them: '
      '$error',
    );
  }
}

/// One item of a call as the model wrote it, its parts read by what they
/// should be; [_name] says which it is as one is refused.
class _Item(
  final Map<String, Object?> _json,
  final String _name,
  Set<String> parts,
) {
  this {
    final unknown = _json.keys.where(
      (key) => key != 'id' && key != 'version' && !parts.contains(key),
    );
    if (unknown.isNotEmpty) {
      refuse(
        'it has no ${unknown.map((key) => '"$key"').join(', ')}, only '
        '${parts.join(', ')}.',
      );
    }
  }

  Never refuse(String why) => throw AgentRefused('$_name: $why');

  /// Refuses a new item without [part].
  void needs(String part) {
    final value = _json[part];
    if (value == null || value is String && value.trim().isEmpty) {
      refuse('a new one needs its $part.');
    }
  }

  /// The item it changes, of those [there]; null for a new one. Refused where
  /// there is none, and where it isn't in the version it was read in.
  T? existing<T>(
    Map<String, T> there,
    String kind,
    String inside,
    Set<String> Function(T item)? heads, {
    String Function(T item)? version,
  }) {
    final id = text('id');
    final read = text('version');
    if (id == null) {
      return null;
    }
    final item = there[id];
    if (item == null) {
      refuse('No $kind $id in $inside.');
    }
    if (read == null) {
      refuse('a change needs the version it was read in.');
    }
    if (read != (version?.call(item) ?? versionOf(heads!(item)))) {
      refuse('the $kind $id changed since you read it: read it again.');
    }
    // two devices changed it at once, and what shows is only one's
    if ((heads?.call(item).length ?? 1) > 1) {
      refuse('the $kind $id has two versions, to be settled in the app.');
    }
    return item;
  }

  String? text(String part) => switch (_json[part]) {
    null => null,
    final String value => value,
    _ => refuse('"$part" is text.'),
  };

  String? title(String part) {
    final value = text(part);
    if (value != null &&
        (value.trim().isEmpty || value.length > AgentWriter._longestTitle)) {
      refuse('"$part" has 1 to ${AgentWriter._longestTitle} characters.');
    }
    return value;
  }

  /// One of [values].
  String? oneOf(String part, List<String> values) {
    final value = text(part);
    if (value != null && !values.contains(value)) {
      refuse('"$part" is one of ${values.join(', ')}.');
    }
    return value;
  }

  String? code(String part) {
    final value = text(part);
    if (value != null && value.length > AgentWriter._longestCode) {
      refuse('"$part" has ${AgentWriter._longestCode} characters at most.');
    }
    return value;
  }

  RichContent? rich(String part) => switch (text(part)) {
    null => null,
    final markdown => AgentLibrary.markdown(markdown),
  };

  int? number(String part) => switch (_json[part]) {
    null => null,
    final int value when value > 0 => value,
    _ => refuse('"$part" is a whole number above 0.'),
  };

  bool? yes(String part) => switch (_json[part]) {
    null => null,
    final bool value => value,
    _ => refuse('"$part" is true or false.'),
  };

  List<Object?>? list(String part) => switch (_json[part]) {
    null => null,
    final List<Object?> value => value,
    _ => refuse('"$part" is a list.'),
  };

  List<String>? texts(String part) => switch (list(part)) {
    null => null,
    final values when values.every((value) => value is String) =>
      values.cast<String>(),
    _ => refuse('"$part" is a list of text.'),
  };

  Map<String, Object?>? object(String part) => switch (_json[part]) {
    null => null,
    final Map<String, Object?> value => value,
    _ => refuse('"$part" is an object.'),
  };
}
