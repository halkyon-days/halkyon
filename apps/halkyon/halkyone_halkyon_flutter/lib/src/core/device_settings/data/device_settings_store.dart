import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart'
    show DocumentStorageException, StoredDocument;
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// Where a device keeps its own settings.
abstract interface class DeviceSettingsStore() {
  /// The settings kept; the defaults when there are none or they can't be
  /// read.
  Future<DeviceSettings> read();

  /// Keeps [settings] in place of the ones kept before.
  Future<void> write(DeviceSettings settings);
}

/// Keeps them as JSON in [_document], on the device's shelf.
///
/// A shelf replaces a document in one step, so a crash halfway leaves the
/// settings as they were. What can't be
/// read, a damaged file or a value this version doesn't know, falls back to
/// what the device does.
class DocumentDeviceSettingsStore(final StoredDocument _document)
    implements DeviceSettingsStore {
  @override
  Future<DeviceSettings> read() async {
    final String? content;
    try {
      content = await _document.read();
    } on DocumentStorageException {
      return const DeviceSettings();
    }
    if (content == null) {
      return const DeviceSettings();
    }
    try {
      final json = jsonDecode(content);
      if (json is! Map<String, Object?>) {
        return const DeviceSettings();
      }
      return DeviceSettings(
        appearance:
            Appearance.values.asNameMap()[json['appearance']] ??
            Appearance.device,
        language: switch (json['language']) {
          final String tag => tag,
          _ => null,
        },
        citationStyle:
            CitationStyle.values.asNameMap()[json['citationStyle']] ??
            CitationStyle.apa,
        pomodoroWhileStudying: json['pomodoroWhileStudying'] != false,
        favouritesOnRail: json['favouritesOnRail'] != false,
        detailedBrowsers: {
          if (json['detailedBrowsers'] case final List<Object?> ids)
            for (final id in ids.whereType<String>()) id,
        },
        // A file from before ADR 0022 also holds `assistantTarget`,
        // `aiAssistant` and `customAssistantUrl`, which nothing reads.
        assistant: json['assistant'] == true,
        searchEngine: switch (json['searchEngine']) {
          final String name => name,
          _ => null,
        },
        customSearchUrl: switch (json['customSearchUrl']) {
          final String url => url,
          _ => null,
        },
        pdfSidebarShare: switch (json['pdfSidebarShare']) {
          final num share when share > 0 && share < 1 => share.toDouble(),
          _ => null,
        },
        askWith: switch (json['askWith']) {
          final String key => key,
          _ => null,
        },
        askEfforts: {
          if (json['askEfforts'] case final Map<String, Object?> efforts)
            for (final MapEntry(:key, :value) in efforts.entries)
              if (value case final String name) key: ?LlmEffort.named(name),
        },
        checkGrammar: json['checkGrammar'] != false,
        sidebarOpen: json['sidebarOpen'] == true,
        foldedSidebarSections: {
          if (json['sidebarFolded'] case final List<Object?> sections)
            ...sections.whereType<String>(),
        },
        assistantPaneWidth: switch (json['assistantPaneWidth']) {
          final num width when width > 0 => width.toDouble(),
          _ => null,
        },
        librarySubject: switch (json['librarySubject']) {
          final String id => id,
          _ => null,
        },
        librarySets: switch (json['librarySets']) {
          final String name => name,
          _ => null,
        },
        libraryKind: switch (json['libraryKind']) {
          final String name => name,
          _ => null,
        },
        foldedShelves: {
          if (json['foldedShelves'] case final List<Object?> shelves)
            for (final shelf in shelves.whereType<String>()) shelf,
        },
        hintReadings: json['hintReadings'] != false,
        readingTypeface:
            ReadingTypeface.values.asNameMap()[json['typeface']] ??
            ReadingTypeface.noto,
        widerSpacing: json['widerSpacing'] == true,
        quietWhileStudying: json['quietWhileStudying'] == true,
        hiddenBookSuggestions: {
          if (json['hiddenBookSuggestions'] case final List<Object?> ids)
            ...ids.whereType<String>(),
        },
      );
    } on FormatException catch (error) {
      log('The device settings are unreadable', name: 'Settings', error: error);
      return const DeviceSettings();
    }
  }

  @override
  Future<void> write(DeviceSettings settings) => _document.write(
    jsonEncode({
      'appearance': settings.appearance.name,
      'language': ?settings.language,
      'citationStyle': settings.citationStyle.name,
      'pomodoroWhileStudying': settings.pomodoroWhileStudying,
      'favouritesOnRail': settings.favouritesOnRail,
      'detailedBrowsers': [...settings.detailedBrowsers],
      'assistant': settings.assistant,
      'searchEngine': ?settings.searchEngine,
      'customSearchUrl': ?settings.customSearchUrl,
      'pdfSidebarShare': ?settings.pdfSidebarShare,
      'askWith': ?settings.askWith,
      'askEfforts': {
        for (final MapEntry(:key, :value) in settings.askEfforts.entries)
          key: value.key,
      },
      'checkGrammar': settings.checkGrammar,
      if (settings.sidebarOpen) 'sidebarOpen': true,
      if (settings.foldedSidebarSections.isNotEmpty)
        'sidebarFolded': [...settings.foldedSidebarSections],
      'assistantPaneWidth': ?settings.assistantPaneWidth,
      'librarySubject': ?settings.librarySubject,
      'librarySets': ?settings.librarySets,
      'libraryKind': ?settings.libraryKind,
      if (settings.foldedShelves.isNotEmpty)
        'foldedShelves': [...settings.foldedShelves],
      if (!settings.hintReadings) 'hintReadings': false,
      if (settings.readingTypeface != ReadingTypeface.noto)
        'typeface': settings.readingTypeface.name,
      if (settings.widerSpacing) 'widerSpacing': true,
      if (settings.quietWhileStudying) 'quietWhileStudying': true,
      if (settings.hiddenBookSuggestions.isNotEmpty)
        'hiddenBookSuggestions': [...settings.hiddenBookSuggestions],
    }),
  );
}
