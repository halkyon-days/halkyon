import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_server/src/dictionary/device_dictionaries.dart';
import 'package:halkyone_halkyon_server/src/dictionary/dictionary_loader.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../test_tools/serverpod_test_tools.dart';

/// A dictionary file's header, as the curator writes it.
Map<String, Object?> _header() => {
  'format': 'halkyon-dictionary',
  'formatVersion': 1,
  'source': 'jmdict',
  'kind': 'words',
  'sourceVersion': '3.6.2 (2026-10-05)',
  'language': 'ja',
  'glossLanguage': 'en',
  'license': 'CC-BY-SA-4.0',
  'credits': [
    {
      'name': 'JMdict',
      'by': 'EDRDG',
      'license': 'CC-BY-SA-4.0',
      'url': 'https://www.edrdg.org/edrdg/licence.html',
    },
  ],
};

/// An entry, as the curator writes it.
Map<String, Object?> _entry(
  String id,
  String headword, {
  String? reading,
  List<String> labels = const [],
  required int rank,
  required List<String> keys,
}) => {
  'id': id,
  'headword': headword,
  'reading': ?reading,
  'labels': labels,
  'rank': rank,
  'keys': keys,
  'entry': {
    'senses': [
      {'glosses': keys.last.split(', ')},
    ],
  },
};

void main() {
  withServerpod(
    'Dictionaries for devices',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late Directory folder;
      late Directory exports;
      late DeviceDictionaries devices;

      setUp(() async {
        session = sessionBuilder.build();
        folder = Directory.systemTemp.createTempSync('dictionaries');
        exports = Directory.systemTemp.createTempSync('exports');
        devices = DeviceDictionaries.of(session.serverpod)
          ..dictionaries = folder
          ..exports = exports
          ..inSession = ((work) => work(session));
        final file = File('${folder.path}/jmdict-en.jsonl')
          ..writeAsStringSync(
            [
              jsonEncode(_header()),
              jsonEncode(
                _entry(
                  '1358280',
                  '食べる',
                  reading: 'たべる',
                  labels: ['common', 'jlpt:n5'],
                  rank: 100368,
                  keys: ['食べる', 'たべる', 'taberu', 'to eat', 'eat'],
                ),
              ),
              jsonEncode(
                _entry(
                  '1080510',
                  'テレビ',
                  labels: ['common', 'jlpt:n5'],
                  rank: 100410,
                  keys: ['テレビ', 'てれび', 'terebi', 'television', 'tv'],
                ),
              ),
            ].join('\n'),
          );
        await loadDictionaryFile(session, file);
      });

      tearDown(() async {
        await DictionaryEntry.db.deleteWhere(session, where: (t) => t.id > 0);
        await DictionaryKey.db.deleteWhere(session, where: (t) => t.id > 0);
        await DictionarySource.db.deleteWhere(session, where: (t) => t.id > 0);
        folder.deleteSync(recursive: true);
        exports.deleteSync(recursive: true);
      });

      final signedIn = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          const Uuid().v7(),
          {},
        ),
      );

      /// The curator's IPADIC pack, in the dictionaries' folder.
      File ipadic() =>
          File('${folder.path}/mecab-ipadic.tar.gz')
            ..writeAsBytesSync(gzip.encode(utf8.encode('IPADIC, packed')));

      test('lists, for Japanese, IPADIC and JMdict as this instance holds it, '
          'each with where to get it, its hash and size, once both are '
          'ready', () async {
        final pack = ipadic();
        expect(
          await endpoints.dictionary.deviceFiles(signedIn, 'ja'),
          isEmpty,
          reason: 'the export is still being made',
        );

        await devices.prepare(session);
        final files = await endpoints.dictionary.deviceFiles(signedIn, 'ja');

        expect(
          [for (final file in files) file.name],
          [
            'mecab-ipadic',
            'jmdict-en',
          ],
        );
        final [ipadicFile, jmdictFile] = files;
        expect(
          ipadicFile.sha256,
          sha256.convert(pack.readAsBytesSync()).toString(),
        );
        expect(ipadicFile.size, pack.lengthSync());
        expect(
          ipadicFile.url,
          endsWith(
            '/device-dictionaries/mecab-ipadic-'
            '${ipadicFile.sha256.substring(0, 16)}.tar.gz',
          ),
        );
        final served = devices.servedFile(jmdictFile.url.split('/').last)!;
        expect(
          jmdictFile.sha256,
          sha256.convert(served.readAsBytesSync()).toString(),
        );
      });

      test('the export holds every entry as the instance finds and versions '
          'it: its keys, labels, version and the entry as cards take it, '
          'after a header with the credits', () async {
        ipadic();
        await devices.prepare(session);
        final file = (await endpoints.dictionary.deviceFiles(
          signedIn,
          'ja',
        )).last;

        final lines = utf8
            .decode(
              gzip.decode(
                devices.servedFile(file.url.split('/').last)!.readAsBytesSync(),
              ),
            )
            .trim()
            .split('\n')
            .map((line) => jsonDecode(line) as Map<String, Object?>)
            .toList();
        final [header, ...entries] = lines;
        expect(header['format'], deviceExportFormat);
        expect(header['source'], 'jmdict');
        expect(header['language'], 'ja');
        expect(
          (header['credits']! as List).single,
          containsPair('name', 'JMdict'),
        );
        expect(entries, hasLength(2));
        final taberu = entries.singleWhere((entry) => entry['id'] == '1358280');
        expect(taberu['headword'], '食べる');
        expect(taberu['reading'], 'たべる');
        expect(taberu['labels'], ['common', 'jlpt:n5']);
        expect(taberu['keys'], containsAll(['食べる', 'たべる']));
        expect(taberu['version'], matches(RegExp(r'^[0-9a-f]{16}$')));
        final stored = await DictionaryEntry.db.findFirstRow(
          session,
          where: (t) => t.sourceId.equals('1358280'),
        );
        expect(taberu['version'], stored!.version);
        expect(taberu['entry'], stored.entry);
      });

      test('lists nothing for other languages, nor without IPADIC, as one '
          'file is no use without the other', () async {
        await devices.prepare(session);

        expect(await endpoints.dictionary.deviceFiles(signedIn, 'ja'), isEmpty);
        ipadic();
        expect(await endpoints.dictionary.deviceFiles(signedIn, 'de'), isEmpty);
        expect(
          await endpoints.dictionary.deviceFiles(signedIn, 'ja-JP'),
          hasLength(2),
        );
      });

      test('serves no file but those listed', () async {
        ipadic();
        await devices.prepare(session);
        await endpoints.dictionary.deviceFiles(signedIn, 'ja');

        for (final name in [
          'mecab-ipadic.tar.gz',
          'jmdict-en.jsonl',
          '..%2Fpasswords.yaml',
          '',
        ]) {
          expect(devices.servedFile(name), isNull, reason: name);
        }
      });

      test('refuses to list them to nobody signed in', () async {
        await expectLater(
          endpoints.dictionary.deviceFiles(
            sessionBuilder.copyWith(
              authentication: AuthenticationOverride.unauthenticated(),
            ),
            'ja',
          ),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });
    },
  );
}
