import 'dart:typed_data';

import 'package:halkyone_enhydra_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';

/// The schema of the settings' payload this app writes and reads.
const settingsSchemaVersion = 1;

const _first = EnhydraSettings();

/// [settings] as their row's payload, before sealing: only what differs
/// from how Enhydra starts, by names.
ByteData encodeSettings(EnhydraSettings settings) => encodeJson(
  settingsSchemaVersion,
  {
    if (settings.bell != _first.bell) 'bell': settings.bell.name,
    if (settings.startBell != _first.startBell) 'startBell': settings.startBell,
    if (settings.intervalMinutes != _first.intervalMinutes)
      'intervalMinutes': settings.intervalMinutes,
    if (settings.keepScreenOn != _first.keepScreenOn)
      'keepScreenOn': settings.keepScreenOn,
    if (settings.timerMinutes != _first.timerMinutes)
      'timerMinutes': settings.timerMinutes,
    if (settings.favourites.isNotEmpty) 'favourites': settings.favourites,
    if (settings.showStreak != _first.showStreak)
      'showStreak': settings.showStreak,
    if (settings.dreamPrompt != _first.dreamPrompt)
      'dreamPrompt': settings.dreamPrompt,
    if (settings.libraryLanguages.isNotEmpty)
      'libraryLanguages': settings.libraryLanguages,
  },
);

/// The settings [payload] holds, opened; null for a newer schema or one it
/// can't read. A value this version doesn't know reads as at first.
EnhydraSettings? decodeSettings(ByteData payload) => decodeJson(
  payload,
  version: settingsSchemaVersion,
  name: 'Settings',
  read: (json) => EnhydraSettings(
    bell: Bell.values.asNameMap()[json['bell']] ?? _first.bell,
    startBell: _bool(json['startBell'], _first.startBell),
    intervalMinutes: switch (json['intervalMinutes']) {
      final int minutes
          when EnhydraSettings.intervalChoices.contains(minutes) =>
        minutes,
      _ => _first.intervalMinutes,
    },
    keepScreenOn: _bool(json['keepScreenOn'], _first.keepScreenOn),
    timerMinutes: switch (json['timerMinutes']) {
      final int minutes
          when minutes >= EnhydraSettings.minTimerMinutes &&
              minutes <= EnhydraSettings.maxTimerMinutes =>
        minutes,
      _ => _first.timerMinutes,
    },
    favourites: switch (json['favourites']) {
      final List<Object?> ids => [
        for (final id in ids)
          if (id is String) id,
      ],
      _ => const [],
    },
    showStreak: _bool(json['showStreak'], _first.showStreak),
    dreamPrompt: _bool(json['dreamPrompt'], _first.dreamPrompt),
    libraryLanguages: switch (json['libraryLanguages']) {
      final List<Object?> languages => [
        for (final language in languages)
          if (language is String) language,
      ],
      _ => const [],
    },
  ),
);

bool _bool(Object? json, bool first) => json is bool ? json : first;
