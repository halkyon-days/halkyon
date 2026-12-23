import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_payload.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:test/test.dart';

const _git = EnvironmentContent(
  title: 'Git on Ubuntu',
  cloudInit: 'packages: [git]',
);

ScenarioContent _scenario(String title, {String check = 'true'}) =>
    ScenarioContent(
      title: title,
      task: RichContent.plain('Make it right.'),
      setup: 'git init work',
      check: check,
      hints: [RichContent.plain('Look at the log.')],
    );

// Practice's environments and scenarios (ADR 0082): their payloads, their
// order, ADR 0003's conflicts, and what a deletion takes along.
void main() {
  late FakePracticeGateway gateway;
  late PracticeRepository practice;

  setUp(() {
    gateway = FakePracticeGateway();
    practice = PracticeRepository(gateway);
  });
  tearDown(() => practice.dispose());

  group('payloads', () {
    test('an environment and a scenario come back as they were written, a '
        'scenario without a solution too', () {
      expect(decodeEnvironmentPayload(encodeEnvironmentPayload(_git)), _git);
      final plain = _scenario('Merge');
      expect(decodeScenarioPayload(encodeScenarioPayload(plain)), plain);
      final solved = plain.withField(
        ScenarioField.solution,
        RichContent.plain('git merge --abort'),
      );
      expect(decodeScenarioPayload(encodeScenarioPayload(solved)), solved);
    });

    test('an environment keeps whether its scenarios get a fresh VM; written '
        'before that, they get none', () {
      final fresh = _git.withField(EnvironmentField.freshVm, true);
      expect(fresh, isNot(_git));
      expect(
        decodeEnvironmentPayload(encodeEnvironmentPayload(fresh)),
        fresh,
      );
      expect(fresh.normalized.freshVm, isTrue);
      expect(
        decodeEnvironmentPayload(
          encodePayload(environmentSchemaVersion, {
            'title': 'Go',
            'release': '24.04',
            'cpus': 2,
            'memoryMb': 2048,
            'diskGb': 10,
            'cloudInit': '',
          }),
        ),
        const EnvironmentContent(title: 'Go'),
      );
    });

    test("a newer app's schema is refused, not read in part", () {
      expect(
        () => decodeScenarioPayload(
          encodePayload(scenarioSchemaVersion + 1, {'title': 'x'}),
        ),
        throwsFormatException,
      );
    });

    test('an environment takes Ubuntu 24.04 and 2 CPUs, 2 GB and 10 GB by '
        'default', () {
      const plain = EnvironmentContent(title: 'Go');
      expect(
        (plain.release, plain.cpus, plain.memoryMb, plain.diskGb),
        ('24.04', 2, 2048, 10),
      );
    });
  });

  test('environments and scenarios list in the order they were made, each '
      "scenario its environment's, trimmed and without blank hints", () async {
    final env = await practice.createEnvironment('git', _git);
    await practice.createScenario(
      'git',
      env.id,
      _scenario('  A botched merge  ').withField(ScenarioField.hints, [
        RichContent.plain('Look at the log.'),
        RichContent.empty(),
      ]),
    );
    await practice.createScenario('git', env.id, _scenario('A lost commit'));

    expect(
      [
        for (final e in await practice.environmentsOf('git')) e.content.title,
      ],
      ['Git on Ubuntu'],
    );
    final scenarios = await practice.scenariosOf('git');
    expect(
      [for (final s in scenarios) s.content.title],
      [
        'A botched merge',
        'A lost commit',
      ],
    );
    expect({for (final s in scenarios) s.environmentId}, {env.id});
    expect(scenarios.first.content.hints, hasLength(1));
    expect(await practice.scenarioCountsByStudyset(), {'git': 2});
  });

  test('edits from the same revision conflict on the field both changed, '
      'until a save names both heads', () async {
    final made = await practice.createScenario(
      'git',
      'env',
      _scenario('Merge'),
    );
    await practice.saveScenario(
      made.id,
      _scenario('Merge', check: 'test -f done'),
      basedOn: {made.revisionId},
    );
    await practice.saveScenario(
      made.id,
      _scenario('Merge', check: 'git diff --quiet'),
      basedOn: {made.revisionId},
    );
    final both = (await practice.scenariosOf('git')).single;
    expect(both.conflicts.keys, [ScenarioField.check]);

    await practice.saveScenario(
      made.id,
      _scenario('Merge', check: 'git diff --quiet && test -f done'),
      basedOn: both.heads,
    );
    final settled = (await practice.scenariosOf('git')).single;
    expect(settled.hasConflict, isFalse);
    expect(settled.content.check, 'git diff --quiet && test -f done');
  });

  test('an environment deleted takes its scenarios along, in any topic, '
      'each blanked first, their reviews with them', () async {
    final env = await practice.createEnvironment('git', _git);
    final other = await practice.createEnvironment('git', _git);
    final here = await practice.createScenario('git', env.id, _scenario('a'));
    final below = await practice.createScenario(
      'branches',
      env.id,
      _scenario('b'),
    );
    final kept = await practice.createScenario(
      'git',
      other.id,
      _scenario('c'),
    );

    await practice.deleteEnvironment(env.id);

    expect(
      [for (final s in await practice.scenariosOf('git')) s.id],
      [
        kept.id,
      ],
    );
    expect(await practice.scenariosOf('branches'), isEmpty);
    expect(gateway.reviewsDeleted, unorderedEquals([here.id, below.id]));
    expect(gateway.deletions.indexOf('blank ${env.id}'), greaterThan(-1));
    expect(
      gateway.deletions.indexOf('delete ${here.id}'),
      lessThan(gateway.deletions.indexOf('delete ${env.id}')),
    );
  });

  test("a studyset's practice goes before it does, its environments' "
      'scenarios elsewhere too', () async {
    final env = await practice.createEnvironment('git', _git);
    await practice.createScenario('git', env.id, _scenario('a'));
    await practice.createScenario('branches', env.id, _scenario('b'));
    await practice.createScenario('go', 'other', _scenario('c'));

    await practice.deleteAllOf('git');

    expect(await practice.environmentsOf('git'), isEmpty);
    expect(await practice.scenariosOf('git'), isEmpty);
    expect(await practice.scenariosOf('branches'), isEmpty);
    expect(await practice.scenariosOf('go'), hasLength(1));
  });

  test("a studyset's scenarios are followed: written here or synced", () async {
    final seen = <List<String>>[];
    final following = practice
        .watchScenarios('git')
        .listen(
          (scenarios) => seen.add([for (final s in scenarios) s.content.title]),
        );
    addTearDown(following.cancel);
    await pumpEventQueue();
    final made = await practice.createScenario('git', 'env', _scenario('a'));
    await pumpEventQueue();
    gateway.receiveRemoteRevision(
      id: 'prev-9999',
      itemId: made.id,
      parents: {made.revisionId},
      payload: encodeScenarioPayload(_scenario('b')),
    );
    await pumpEventQueue();
    expect(seen, [
      <String>[],
      ['a'],
      ['b'],
    ]);
  });
}
