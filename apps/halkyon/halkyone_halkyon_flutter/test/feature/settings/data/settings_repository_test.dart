import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show OwnAssistant, OwnAssistantRefused;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_llm/halkyone_llm.dart' show LlmProtocol;

import '../../../support/fake_settings_gateway.dart';

void main() {
  late FakeSettingsGateway gateway;
  late SettingsRepository repository;

  setUp(() {
    gateway = FakeSettingsGateway();
    repository = SettingsRepository(gateway);
  });
  tearDown(() => repository.dispose());

  const verb = (id: 'tag-1', name: 'verb');
  const noun = (id: 'tag-2', name: 'noun');

  test('a person without settings has the defaults, and nothing is '
      'stored for reading them', () async {
    expect(await repository.read(), const PersonSettings());
    expect(gateway.writes, isEmpty);
  });

  test('stores a change in one row, made by the first change', () async {
    await repository.update((s) => s.withStudyTags('japanese', [verb]));
    await repository.update((s) => s.withStudyTags('german', [noun]));

    expect(
      await repository.read(),
      const PersonSettings(
        studyTags: {
          'japanese': [verb],
          'german': [noun],
        },
      ),
    );
    expect({for (final (id, _) in gateway.writes) id}, hasLength(1));
  });

  test('two rows from two devices fold into the one with the smaller id, '
      "with the other's settings added where it has none", () async {
    await repository.update((s) => s.withStudyTags('japanese', [verb]));
    gateway.receiveRemoteRow(
      'settings-000',
      encodeSettingsPayload(
        const PersonSettings(
          studyTags: {
            'japanese': [noun],
            'german': [noun],
          },
        ),
      ),
    );

    final settings = await repository.read();

    expect(
      settings,
      const PersonSettings(
        studyTags: {
          'japanese': [noun],
          'german': [noun],
        },
      ),
    );
    expect(gateway.deleted, ['settings-001']);
    // Blanked before deleted.
    expect(gateway.writes.last, ('settings-001', redactedPayload));
  });

  test('leaves settings of a newer app version alone, and keeps its own '
      'beside them', () async {
    gateway.receiveRemoteRow(
      'settings-000',
      encodePayload(settingsSchemaVersion + 1, {'studyTags': {}}),
    );

    await repository.update((s) => s.withStudyTags('japanese', [verb]));

    expect(
      (await repository.read()).studyTagsOf('japanese'),
      [verb],
    );
    expect(gateway.deleted, isEmpty);
    expect(gateway.writes.single.$1, isNot('settings-000'));
  });

  test('follows changes on this device and from others', () async {
    final watched = repository.watch();
    final expectation = expectLater(
      watched.map((s) => s.studyTags.keys.toList()),
      emitsInOrder([
        <String>[],
        ['japanese'],
        ['japanese', 'german'],
      ]),
    );
    await Future<void>.delayed(Duration.zero);

    await repository.update((s) => s.withStudyTags('japanese', [verb]));
    final id = gateway.writes.single.$1;
    gateway.receiveRemoteRow(
      id,
      encodeSettingsPayload(
        const PersonSettings(
          studyTags: {
            'japanese': [verb],
            'german': [noun],
          },
        ),
      ),
    );
    await expectation;
  });

  group("the person's own assistants (ADR 0021, point 10)", () {
    const own = OwnAssistant(
      id: 'own-1',
      name: 'My Claude',
      protocol: LlmProtocol.anthropic,
      model: 'claude-sonnet-5-5',
      apiKey: 'sk-ant-own',
    );

    test('are kept where the settings are sealed', () async {
      await repository.update((s) => s.withOwnAssistant(own));

      expect((await repository.read()).ownAssistants, [own]);
    });

    test("are refused where the settings wouldn't be sealed, and nothing "
        'is written; other settings still are', () async {
      gateway.sealing = false;

      await expectLater(
        repository.update((s) => s.withOwnAssistant(own)),
        throwsA(isA<OwnAssistantRefused>()),
      );
      expect(gateway.writes, isEmpty);

      await repository.update((s) => s.withStudyTags('japanese', [verb]));
      expect(gateway.writes, hasLength(1));
      expect((await repository.read()).ownAssistants, isEmpty);
    });
  });
}
