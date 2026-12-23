import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show OwnAssistant, OwnAssistantRefused;
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/settings_own_assistants.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_llm/halkyone_llm.dart' show LlmProtocol;

import '../../../support/fake_settings_gateway.dart';

// The person's own assistants as Learn keeps them: in their settings,
// sealed with their key (ADR 0021, point 10).

const _claude = OwnAssistant(
  id: 'own-1',
  name: 'My Claude',
  protocol: LlmProtocol.anthropic,
  model: 'claude-sonnet-5-5',
  apiKey: 'sk-ant-own',
);

void main() {
  late FakeSettingsGateway gateway;
  late SettingsRepository settings;
  late SettingsOwnAssistants store;

  setUp(() {
    gateway = FakeSettingsGateway();
    settings = SettingsRepository(gateway);
    store = SettingsOwnAssistants(settings);
  });
  tearDown(() => settings.dispose());

  test('follows the assistants kept, saved, changed and removed', () async {
    final watched = expectLater(
      store.watch(),
      emitsInOrder([
        isEmpty,
        [_claude],
        [
          isA<OwnAssistant>().having((own) => own.model, 'model', 'opus'),
        ],
        isEmpty,
      ]),
    );
    await Future<void>.delayed(Duration.zero);

    await store.save(_claude);
    await store.save(
      const OwnAssistant(
        id: 'own-1',
        name: 'My Claude',
        protocol: LlmProtocol.anthropic,
        model: 'opus',
        apiKey: 'sk-ant-own',
      ),
    );
    await store.remove('own-1');
    await watched;
  });

  test("refuses a key where the settings wouldn't be sealed", () async {
    gateway.sealing = false;

    await expectLater(store.save(_claude), throwsA(isA<OwnAssistantRefused>()));
    expect(gateway.writes, isEmpty);
  });
}
