import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/data/device_settings_store.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/widget/device_settings_scope.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

void main() {
  late StoredDocument document;
  late DocumentDeviceSettingsStore store;

  setUp(() {
    document = MemoryDocumentShelf().document('device_settings.json');
    store = DocumentDeviceSettingsStore(document);
  });

  test("a device that never chose anything follows the device's theme and "
      'language', () async {
    expect(await store.read(), const DeviceSettings());
  });

  test('keeps what was chosen', () async {
    await store.write(
      const DeviceSettings(appearance: Appearance.dark, language: 'de'),
    );

    expect(
      await DocumentDeviceSettingsStore(document).read(),
      const DeviceSettings(appearance: Appearance.dark, language: 'de'),
    );
  });

  test('keeps the citation style, APA until another is chosen', () async {
    expect((await store.read()).citationStyle, CitationStyle.apa);

    await store.write(const DeviceSettings(citationStyle: CitationStyle.mla));

    expect(
      await DocumentDeviceSettingsStore(document).read(),
      const DeviceSettings(citationStyle: CitationStyle.mla),
    );
  });

  test('checks what is written as it is written until told not to (ADR '
      '0024)', () async {
    expect((await store.read()).checkGrammar, isTrue);

    await store.write(const DeviceSettings(checkGrammar: false));

    expect(
      (await DocumentDeviceSettingsStore(document).read()).checkGrammar,
      isFalse,
    );
  });

  test('keeps the sidebar closed until it is opened (decided 10 Nov 2026), '
      'and the look says so', () async {
    expect((await store.read()).sidebarOpen, isFalse);

    await store.write(const DeviceSettings(sidebarOpen: true));

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.sidebarOpen, isTrue);
    expect(read.withLanguage('de').sidebarOpen, isTrue);
  });

  test(
    "keeps the sidebar's folded sections and the assistant's pane's width "
    "(the developer's, 17 Nov 2026), none and the default until chosen",
    () async {
      expect((await store.read()).foldedSidebarSections, isEmpty);
      expect((await store.read()).assistantPaneWidth, isNull);

      await store.write(
        const DeviceSettings()
            .withSidebarSection('favourites', folded: true)
            .withAssistantPaneWidth(520),
      );

      final read = await DocumentDeviceSettingsStore(document).read();
      expect(read.foldedSidebarSections, {'favourites'});
      expect(read.assistantPaneWidth, 520);
      expect(
        read
            .withSidebarSection('favourites', folded: false)
            .foldedSidebarSections,
        isEmpty,
      );
    },
  );

  test('keeps the subject the library is narrowed to (ADR 0041, D8), all '
      'until one is chosen', () async {
    expect((await store.read()).librarySubject, isNull);

    await store.write(const DeviceSettings(librarySubject: 'languages'));

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.librarySubject, 'languages');
    expect(read.withLibrarySubject(null).librarySubject, isNull);
    expect(read.withLanguage('de').librarySubject, 'languages');
  });

  test("forgets the library's tab of 16 Nov 2026: its one list shows all "
      'sets until the person narrows it again (17 Nov 2026)', () async {
    await document.write('{"libraryTab": "yours"}');
    expect((await store.read()).librarySets, isNull);
  });

  test('keeps whose sets the library shows, none until chosen (the '
      "developer's, 16 and 17 Nov 2026)", () async {
    expect((await store.read()).librarySets, isNull);

    await store.write(const DeviceSettings(librarySets: 'saved'));

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.librarySets, 'saved');
    expect(read.withLanguage('de').librarySets, 'saved');
  });

  test('keeps what the library lists, none until chosen (the '
      "developer's, 19 Dec 2026)", () async {
    expect((await store.read()).libraryKind, isNull);

    await store.write(const DeviceSettings(libraryKind: 'courses'));

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.libraryKind, 'courses');
    expect(read.withLanguage('de').libraryKind, 'courses');
  });

  test("keeps the library's folded shelves (decided 17 Nov 2026), all "
      'open until one is folded', () async {
    expect((await store.read()).foldedShelves, isEmpty);

    await store.write(const DeviceSettings(foldedShelves: {'lastMonth'}));

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.foldedShelves, {'lastMonth'});
    expect(read.withShelf('older', folded: true).foldedShelves, {
      'lastMonth',
      'older',
    });
    expect(read.withShelf('lastMonth', folded: false).foldedShelves, isEmpty);
    expect(read.withLanguage('de').foldedShelves, {'lastMonth'});
  });

  test("shows readings over hints' sentences until told not to (decided "
      '10 Nov 2026)', () async {
    expect((await store.read()).hintReadings, isTrue);

    await store.write(const DeviceSettings(hintReadings: false));

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.hintReadings, isFalse);
    expect(read.withHintReadings(shown: true).hintReadings, isTrue);
    expect(read.withLanguage('de').hintReadings, isFalse);
  });

  test('lists the favourites on the closed rail until told not to, kept '
      "through other changes (the developer's, 19 Dec 2026)", () async {
    expect((await store.read()).favouritesOnRail, isTrue);

    await store.write(const DeviceSettings(favouritesOnRail: false));

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.favouritesOnRail, isFalse);
    expect(read.withLanguage('de').favouritesOnRail, isFalse);
    expect(read.withFavouritesOnRail(true).favouritesOnRail, isTrue);
  });

  test('shows the Pomodoro timer while studying until told not to', () async {
    expect((await store.read()).pomodoroWhileStudying, isTrue);

    await store.write(const DeviceSettings(pomodoroWhileStudying: false));

    expect(
      (await DocumentDeviceSettingsStore(
        document,
      ).read()).pomodoroWhileStudying,
      isFalse,
    );
  });

  test(
    "doesn't ask an assistant until turned on, then keeps it, and the rest",
    () async {
      expect((await store.read()).assistant, isFalse);

      await store.write(
        const DeviceSettings(assistant: true, pomodoroWhileStudying: false),
      );

      final read = await DocumentDeviceSettingsStore(document).read();
      expect(read.assistant, isTrue);
      expect(read.pomodoroWhileStudying, isFalse);
    },
  );

  test('keeps the search engine, its own address too', () async {
    expect((await store.read()).searchEngine, isNull);

    await store.write(
      const DeviceSettings(
        searchEngine: 'custom',
        customSearchUrl: 'https://search.example.org/?q=%s',
      ),
    );

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(read.searchEngine, 'custom');
    expect(read.customSearchUrl, 'https://search.example.org/?q=%s');
  });

  test('keeps who answered last in the field', () async {
    expect((await store.read()).askWith, isNull);

    await store.write(const DeviceSettings(askWith: 'own:o-1'));

    expect(
      (await DocumentDeviceSettingsStore(document).read()).askWith,
      'own:o-1',
    );
  });

  test('keeps the effort each assistant was last asked at, and reads none '
      'it knows not (D63)', () async {
    expect((await store.read()).askEfforts, isEmpty);

    await store.write(
      const DeviceSettings(
        askEfforts: {'assistant:opus': LlmEffort.high},
      ),
    );

    expect((await DocumentDeviceSettingsStore(document).read()).askEfforts, {
      'assistant:opus': LlmEffort.high,
    });

    await document.write(
      '{"askEfforts": {"assistant:opus": "deep", "assistant:haiku": "low", '
      '"assistant:sonnet": 3}}',
    );
    expect((await DocumentDeviceSettingsStore(document).read()).askEfforts, {
      'assistant:haiku': LlmEffort.low,
    });
  });

  test('reads a file from before the hand-off went (ADR 0022), and writes '
      'it anew without the assistant chosen', () async {
    await document.write(
      '{"assistant": true, "assistantTarget": "web", "aiAssistant": "custom", '
      '"customAssistantUrl": "https://chat.example.org/?q=%s", '
      '"searchEngine": "ecosia"}',
    );

    final read = await DocumentDeviceSettingsStore(document).read();
    expect(
      read,
      const DeviceSettings(assistant: true, searchEngine: 'ecosia'),
    );

    await store.write(read);
    expect(
      await document.read(),
      isNot(anyOf(contains('aiAssistant'), contains('assistantTarget'))),
    );
  });

  test('keeps a return to the device language', () async {
    await store.write(const DeviceSettings(language: 'en-US'));
    await store.write(const DeviceSettings(appearance: Appearance.light));

    expect(
      await store.read(),
      const DeviceSettings(appearance: Appearance.light),
    );
  });

  test("keeps the PDF sidebar's share of the room, a share only", () async {
    expect((await store.read()).pdfSidebarShare, isNull);

    await store.write(const DeviceSettings().withPdfSidebarShare(0.4));
    expect(
      (await DocumentDeviceSettingsStore(document).read()).pdfSidebarShare,
      0.4,
    );

    for (final share in ['1.5', '0', '"wide"']) {
      await document.write('{"pdfSidebarShare": $share}');
      expect((await store.read()).pdfSidebarShare, isNull, reason: share);
    }
  });

  test(
    'a damaged or unknown document falls back to what the device does',
    () async {
      for (final content in [
        'not json',
        '[1, 2]',
        '{"appearance": "sepia", "language": 3, "citationStyle": "harvard"}',
      ]) {
        await document.write(content);

        expect(await store.read(), const DeviceSettings(), reason: content);
      }
    },
  );

  test('keeps the reading typeface and wider spacing (ADR 0060); settings '
      'kept before them read as Noto Sans without', () async {
    const settings = DeviceSettings(
      readingTypeface: ReadingTypeface.atkinsonHyperlegible,
      widerSpacing: true,
    );
    await store.write(settings);
    expect(await DocumentDeviceSettingsStore(document).read(), settings);
    expect(
      settings.appLook.reading,
      const ReadingLook(
        typeface: ReadingTypeface.atkinsonHyperlegible,
        widerSpacing: true,
      ),
    );

    await document.write('{"appearance":"dark"}');
    expect(
      await store.read(),
      const DeviceSettings(appearance: Appearance.dark),
    );
  });

  test('keeps whether studying keeps the device quiet and the suggestions '
      "sent away, off and none unless kept (the developer's list of 17 Dec "
      '2026)', () async {
    const settings = DeviceSettings(
      quietWhileStudying: true,
      hiddenBookSuggestions: {'bio'},
    );
    await store.write(settings);
    expect(await DocumentDeviceSettingsStore(document).read(), settings);

    await document.write('{"appearance":"dark"}');
    expect((await store.read()).quietWhileStudying, isFalse);
    expect((await store.read()).hiddenBookSuggestions, isEmpty);
  });
}
