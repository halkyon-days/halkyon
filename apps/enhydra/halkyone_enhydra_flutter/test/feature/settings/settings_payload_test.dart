import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';

/// The settings' payload (ADR 0038, D7, D11): only what differs from how
/// Enhydra starts, read back as it was written.
void main() {
  Map<String, Object?> json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  ByteData payload(Map<String, Object?> json) => ByteData.sublistView(
    Uint8List.fromList(utf8.encode(jsonEncode(json))),
  );

  test('the settings at first are their schema alone', () {
    expect(json(encodeSettings(const EnhydraSettings())), {
      'schemaVersion': settingsSchemaVersion,
    });
  });

  test('every setting changed comes back as it was', () {
    const changed = EnhydraSettings(
      bell: Bell.woodBlock,
      startBell: false,
      intervalMinutes: 5,
      keepScreenOn: false,
      timerMinutes: 25,
      favourites: ['body-scan', 'breath-counting'],
      showStreak: false,
      dreamPrompt: false,
    );
    expect(decodeSettings(encodeSettings(changed)), changed);
  });

  test('a value this version does not know reads as at first', () {
    expect(
      decodeSettings(
        payload({
          'schemaVersion': 1,
          'bell': 'gong',
          'intervalMinutes': 7,
          'timerMinutes': 500,
          'favourites': ['body-scan', 3],
        }),
      ),
      const EnhydraSettings(favourites: ['body-scan']),
    );
  });

  test('a newer schema is not read half', () {
    expect(
      decodeSettings(payload({'schemaVersion': settingsSchemaVersion + 1})),
      isNull,
    );
  });

  test('a practice is a favourite once, and taken off again', () {
    final once = const EnhydraSettings().toggleFavourite('body-scan');
    expect(once.favourites, ['body-scan']);
    expect(once.isFavourite('body-scan'), isTrue);
    expect(once.toggleFavourite('body-scan').favourites, isEmpty);
  });

  test("the library's spoken languages are kept; a list of something else "
      'reads as none', () {
    const settings = EnhydraSettings(libraryLanguages: ['de', 'en']);
    expect(
      decodeSettings(encodeSettings(settings))?.libraryLanguages,
      settings.libraryLanguages,
    );
    expect(
      json(encodeSettings(const EnhydraSettings())),
      isNot(contains('libraryLanguages')),
    );
  });
}
