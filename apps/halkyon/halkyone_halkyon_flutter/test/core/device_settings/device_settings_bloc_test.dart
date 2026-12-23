import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

import '../../support/memory_device_settings_store.dart';

void main() {
  Future<DeviceSettings> next(
    DeviceSettingsBloc bloc,
    DeviceSettings expected,
  ) => bloc.state == expected
      ? Future.value(expected)
      : bloc.stream.firstWhere((state) => state == expected);

  test('starts with the settings the device has', () {
    final bloc = DeviceSettingsBloc(
      MemoryDeviceSettingsStore(),
      const DeviceSettings(appearance: Appearance.dark),
    );
    addTearDown(bloc.close);

    expect(bloc.state, const DeviceSettings(appearance: Appearance.dark));
  });

  test('an appearance chosen applies at once and is kept', () async {
    final store = MemoryDeviceSettingsStore();
    final bloc = DeviceSettingsBloc(store, const DeviceSettings())
      ..add(const DeviceSettingsEventAppearanceChosen(Appearance.light));
    addTearDown(bloc.close);

    await next(bloc, const DeviceSettings(appearance: Appearance.light));
    await pumpEventQueue();
    expect(store.writes, [const DeviceSettings(appearance: Appearance.light)]);
  });

  test('a language chosen keeps the appearance, and the device language can '
      'be chosen again', () async {
    final store = MemoryDeviceSettingsStore();
    final bloc =
        DeviceSettingsBloc(
            store,
            const DeviceSettings(appearance: Appearance.dark),
          )
          ..add(const DeviceSettingsEventLanguageChosen('de'))
          ..add(const DeviceSettingsEventLanguageChosen(null));
    addTearDown(bloc.close);

    await next(
      bloc,
      const DeviceSettings(appearance: Appearance.dark, language: 'de'),
    );
    await next(bloc, const DeviceSettings(appearance: Appearance.dark));
    await pumpEventQueue();
    expect(
      store.writes.last,
      const DeviceSettings(appearance: Appearance.dark),
    );
  });

  test('a citation style chosen keeps the rest and is kept', () async {
    final store = MemoryDeviceSettingsStore();
    const before = DeviceSettings(appearance: Appearance.dark, language: 'de');
    final bloc = DeviceSettingsBloc(
      store,
      before,
    )..add(const DeviceSettingsEventCitationStyleChosen(CitationStyle.chicago));
    addTearDown(bloc.close);

    const after = DeviceSettings(
      appearance: Appearance.dark,
      language: 'de',
      citationStyle: CitationStyle.chicago,
    );
    await next(bloc, after);
    await pumpEventQueue();
    expect(store.writes, [after]);
  });

  test('the Pomodoro timer can be hidden while studying', () async {
    final store = MemoryDeviceSettingsStore();
    final bloc = DeviceSettingsBloc(store, const DeviceSettings())
      ..add(const DeviceSettingsEventPomodoroWhileStudyingChosen(false));
    addTearDown(bloc.close);

    const after = DeviceSettings(pomodoroWhileStudying: false);
    await next(bloc, after);
    await pumpEventQueue();
    expect(store.writes, [after]);
  });

  test(
    'searching from the app, turned on, keeps the rest and is kept',
    () async {
      final store = MemoryDeviceSettingsStore();
      final bloc = DeviceSettingsBloc(
        store,
        const DeviceSettings(appearance: Appearance.dark),
      )..add(const DeviceSettingsEventAssistantChosen(true));
      addTearDown(bloc.close);

      const after = DeviceSettings(
        appearance: Appearance.dark,
        assistant: true,
      );
      await next(bloc, after);
      await pumpEventQueue();
      expect(store.writes, [after]);
    },
  );

  test('a copy for another choice keeps searching from the app', () {
    const before = DeviceSettings(assistant: true);

    expect(before.withAppearance(Appearance.light).assistant, isTrue);
    expect(before.withLanguage('de').assistant, isTrue);
    expect(before.withPomodoroWhileStudying(false).assistant, isTrue);
    expect(before.withBrowserView('a', detailed: true).assistant, isTrue);
  });

  test('who answered last, kept with the rest', () {
    const before = DeviceSettings(assistant: true, searchEngine: 'ecosia');

    final asked = before.withAskWith('assistant:claude');

    expect(asked.askWith, 'assistant:claude');
    expect(asked.searchEngine, 'ecosia');
    expect(asked.withLanguage('de').askWith, 'assistant:claude');
  });

  test('the effort an assistant is asked at, kept per assistant with the '
      'rest (D63)', () async {
    final store = MemoryDeviceSettingsStore();
    final bloc =
        DeviceSettingsBloc(
          store,
          const DeviceSettings(askWith: 'assistant:opus'),
        )..add(
          const DeviceSettingsEventEffortChosen(
            'assistant:opus',
            LlmEffort.high,
          ),
        );
    addTearDown(bloc.close);

    const chosen = DeviceSettings(
      askWith: 'assistant:opus',
      askEfforts: {'assistant:opus': LlmEffort.high},
    );
    await next(bloc, chosen);
    bloc.add(
      const DeviceSettingsEventEffortChosen('assistant:haiku', LlmEffort.low),
    );
    await next(
      bloc,
      const DeviceSettings(
        askWith: 'assistant:opus',
        askEfforts: {
          'assistant:opus': LlmEffort.high,
          'assistant:haiku': LlmEffort.low,
        },
      ),
    );
    await pumpEventQueue();
    expect(store.writes.first, chosen);
    expect(store.writes.last.withLanguage('de').askEfforts, hasLength(2));
  });

  test('the search engine chosen, and back to the default, keep the rest', () {
    const before = DeviceSettings(assistant: true, language: 'de');

    final custom = before.withSearchEngine(
      'custom',
      customUrl: 'https://a.example/?q=%s',
    );
    final back = custom.withSearchEngine(null);

    expect(custom.searchEngine, 'custom');
    expect(custom.assistant, isTrue);
    expect(custom.language, 'de');
    expect(back.searchEngine, isNull);
    expect(back.customSearchUrl, isNull);
    expect(back.withLanguage(null).language, isNull);
    expect(back.withLanguage(null).assistant, isTrue);
  });

  test('a reading typeface and wider spacing chosen apply at once and are '
      'kept (ADR 0060)', () async {
    final store = MemoryDeviceSettingsStore();
    final bloc = DeviceSettingsBloc(store, const DeviceSettings())
      ..add(
        const DeviceSettingsEventReadingTypefaceChosen(
          ReadingTypeface.openDyslexic,
        ),
      )
      ..add(const DeviceSettingsEventWiderSpacingChosen(on: true));
    addTearDown(bloc.close);

    const expected = DeviceSettings(
      readingTypeface: ReadingTypeface.openDyslexic,
      widerSpacing: true,
    );
    await next(bloc, expected);
    await pumpEventQueue();
    expect(store.writes.last, expected);
  });
}
