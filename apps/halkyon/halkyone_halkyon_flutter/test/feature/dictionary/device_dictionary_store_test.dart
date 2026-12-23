import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionary_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:path/path.dart' as p;

import '../../support/device_export.dart';

void main() {
  late Directory folder;
  late File export;
  late File database;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('device-dictionary');
    export = File('${folder.path}/jmdict-en.jsonl.gz');
    database = File('${folder.path}/jmdict-en.sqlite');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('builds a dictionary from the instance’s export and finds its words '
      'by their keys, in lower case, as the instance gives them', () async {
    writeExport(export, [
      exportEntry(
        '1358280',
        '食べる',
        reading: 'たべる',
        labels: ['common', 'jlpt:n5'],
        keys: ['食べる', 'たべる', 'Taberu'],
        glosses: ['to eat'],
        pos: ['v1', 'vt'],
      ),
      exportEntry('1080510', 'テレビ', keys: ['テレビ', 'てれび']),
    ]);

    final info = await buildDeviceDictionary(export, database);
    final store = DeviceDictionaryStore.open(database);
    addTearDown(store.close);

    expect(info.source, 'jmdict');
    expect(info.kind, DictionaryKind.words);
    expect(info.language, 'ja');
    expect(store.info, info);
    final found = store.withKeys(['たべる', 'TABERU', 'ない']);
    expect(found.keys, {'たべる', 'taberu'});
    final eat = found['たべる']!.single as DictionaryWord;
    expect(eat.ref, (source: 'jmdict', id: '1358280'));
    expect(eat.headword, '食べる');
    expect(eat.reading, 'たべる');
    expect(eat.labels, ['common', 'jlpt:n5']);
    expect(eat.version, '0123456789abcdef');
    expect(eat.senses.single.glosses, ['to eat']);
    expect(eat.senses.single.pos, ['v1', 'vt']);
    expect(found['taberu']!.single, same(eat), reason: 'made once');
  });

  test('gives each key its first eight entries, by rank, then id', () async {
    writeExport(export, [
      for (var i = 0; i < 12; i++)
        exportEntry(
          '${1000010 - i}',
          'か$i',
          rank: i < 2 ? 100 + i : 200000,
          keys: ['か'],
        ),
    ]);
    await buildDeviceDictionary(export, database);
    final store = DeviceDictionaryStore.open(database);
    addTearDown(store.close);

    expect(
      [
        for (final item in store.withKeys(['か'])['か']!) item.ref.id,
      ],
      [
        '1000010',
        '1000009',
        // The rest share a rank: by id.
        '1000000',
        '1000001',
        '1000002',
        '1000003',
        '1000004',
        '1000005',
      ],
    );
  });

  test('looks up no blank key, nor one with a bar', () async {
    writeExport(export, [
      exportEntry('1', 'ね', keys: ['ね', ' ', 'a|b']),
    ]);
    await buildDeviceDictionary(export, database);
    final store = DeviceDictionaryStore.open(database);
    addTearDown(store.close);

    expect(store.withKeys([' ', 'a|b', '']), isEmpty);
    expect(store.withKeys(['ね']).keys, ['ね']);
  });

  test('refuses an export of another format, or one that ends early, and '
      'leaves nothing behind', () async {
    writeExport(export, [
      exportEntry('1', 'ね'),
    ], header: exportHeader(format: 2));
    await expectLater(
      buildDeviceDictionary(export, database),
      throwsFormatException,
    );

    final whole = exportBytes([
      for (var i = 0; i < 200; i++) exportEntry('$i', 'ね$i'),
    ]);
    export.writeAsBytesSync(whole.sublist(0, whole.length ~/ 2));
    await expectLater(
      buildDeviceDictionary(export, database),
      throwsA(anything),
    );

    expect(folder.listSync().map((file) => p.basename(file.path)), [
      p.basename(export.path),
    ]);
  });

  test('opens nothing but a dictionary it built', () {
    File('${folder.path}/other.sqlite').writeAsStringSync('');

    expect(
      () => DeviceDictionaryStore.open(File('${folder.path}/other.sqlite')),
      throwsA(anything),
    );
  });
}
