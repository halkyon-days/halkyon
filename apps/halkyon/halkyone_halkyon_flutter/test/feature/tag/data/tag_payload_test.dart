import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

void main() {
  group('The tag payload', () {
    test('survives a round trip, Japanese included', () {
      const content = (name: '動詞', colorName: 'fern');

      expect(decodeTagPayload(encodeTagPayload(content)), content);
    });

    test('stores the name in its case, without spaces around it', () {
      final payload = encodeTagPayload((name: ' JLPT  N5 ', colorName: 'fern'));

      expect(decodePayload(payload, newestSchema: tagSchemaVersion), {
        'schemaVersion': 1,
        'name': 'JLPT N5',
        'color': 'fern',
      });
    });

    test('a tag made for Jellyfin is schema 2 and says so; any other stays '
        'schema 1, which older apps read', () {
      final jellyfin = encodeTagPayload((
        name: 'あかね噺 S1 E1',
        colorName: 'fern',
      ), fromJellyfin: true);
      final own = encodeTagPayload((name: 'あかね噺', colorName: 'fern'));

      expect(decodePayload(jellyfin, newestSchema: tagSchemaVersion), {
        'schemaVersion': 2,
        'name': 'あかね噺 S1 E1',
        'color': 'fern',
        'origin': 'jellyfin',
      });
      expect(tagPayloadFromJellyfin(jellyfin), isTrue);
      expect(decodeTagPayload(jellyfin).name, 'あかね噺 S1 E1');
      expect(
        decodePayload(own, newestSchema: tagSchemaVersion)['schemaVersion'],
        1,
      );
      expect(tagPayloadFromJellyfin(own), isFalse);
    });

    test('a tag made for Jellyfin keeps what it stands for, still in schema '
        '2 (decided 2026-10-16: older apps go on showing it, and one that '
        'rewrites it only drops this); one without stands for nothing', () {
      const episode = JellyfinTagId(
        ids: {'tmdb': '219109', 'jellyfin:server-1': 'series-1'},
        part: 'S1E1',
      );
      final payload = encodeTagPayload(
        (name: 'あかね噺 S1 E1', colorName: 'fern'),
        fromJellyfin: true,
        jellyfinId: episode,
      );

      expect(tagSchemaVersion, 2);
      expect(decodePayload(payload, newestSchema: tagSchemaVersion), {
        'schemaVersion': 2,
        'name': 'あかね噺 S1 E1',
        'color': 'fern',
        'origin': 'jellyfin',
        'jellyfin': {
          'ids': {'tmdb': '219109', 'jellyfin:server-1': 'series-1'},
          'part': 'S1E1',
        },
      });
      expect(tagPayloadJellyfinId(payload), episode);
      expect(
        tagPayloadJellyfinId(
          encodeTagPayload((
            name: 'あかね噺',
            colorName: 'fern',
          ), fromJellyfin: true),
        ),
        isNull,
      );
    });

    test('reads a name as another device wrote it, tidied', () {
      final payload = encodePayload(1, {
        'name': ' Verb  form',
        'color': 'fern',
      });

      expect(decodeTagPayload(payload).name, 'Verb form');
    });

    test('refuses a blank name, a newer schema and a blanked tag', () {
      for (final payload in [
        encodePayload(1, {'name': ' ', 'color': 'fern'}),
        encodePayload(3, {'name': 'verb', 'color': 'fern'}),
        redactedPayload,
      ]) {
        expect(() => decodeTagPayload(payload), throwsFormatException);
      }
    });
  });
}
