import 'dart:io';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/file_device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/device_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:path/path.dart' as p;

import '../../support/device_export.dart';
import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';
import '../../support/ipadic_pack.dart';

/// [bytes] offered as the file [name] at [url].
DeviceFile offered(String name, String url, List<int> bytes) => DeviceFile(
  name: name,
  url: Uri.parse(url),
  sha256: '${sha256.convert(bytes)}',
  size: bytes.length,
);

void main() {
  late Directory folder;
  late List<int> pack;
  late List<int> export;
  late FakeDeviceDictionaryGateway gateway;
  late FakeJapaneseAnalyser analyser;

  final ipadicUrl = Uri.parse(
    'https://learn.example.org/device-dictionaries/i',
  );
  final exportUrl = Uri.parse(
    'https://learn.example.org/device-dictionaries/j',
  );

  setUp(() {
    folder = Directory.systemTemp.createTempSync('dictionaries');
    pack = ipadicPack();
    export = exportBytes([
      exportEntry('1358280', '食べる', reading: 'たべる'),
    ]);
    gateway = FakeDeviceDictionaryGateway(
      offered: [
        offered('mecab-ipadic', '$ipadicUrl', pack),
        offered('jmdict-en', '$exportUrl', export),
      ],
      bytes: {ipadicUrl: pack, exportUrl: export},
    );
    analyser = FakeJapaneseAnalyser(
      cut: (sentence) => [SentencePart(text: '[$sentence]', start: 0)],
    );
  });
  tearDown(() => folder.deleteSync(recursive: true));

  DeviceDictionaries open() =>
      FileDeviceDictionaries.open(gateway, analyser, folder: folder);

  /// The names in [folder], but the manifest.
  Set<String> held() => {
    for (final entry in folder.listSync())
      if (!entry.path.endsWith('manifest.json'))
        entry.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty),
  };

  test('lists what the instance offers devices; none when it offers none '
      'or can’t be reached', () async {
    expect(await open().offered(), gateway.offered);

    gateway.offered = const [];
    expect(await open().offered(), isEmpty);

    gateway
      ..offered = [offered('jmdict-en', '$exportUrl', export)]
      ..fail = const SocketException('offline');
    expect(await open().offered(), isEmpty);
  });

  test('downloads and installs them: IPADIC unpacked, the dictionary built, '
      'the downloads gone, all kept for the next start', () async {
    final dictionaries = open();

    await dictionaries.download();

    final installed = dictionaries.status.installed!;
    expect(installed.source, 'jmdict');
    expect(installed.glossLanguage, 'en');
    expect(installed.files, {
      'mecab-ipadic': '${sha256.convert(pack)}',
      'jmdict-en': '${sha256.convert(export)}',
    });
    expect(installed.bytes, greaterThan(0));
    expect(held(), {installed.ipadic, installed.database});
    expect(
      File('${folder.path}/${installed.ipadic}/sys.dic').readAsStringSync(),
      'sys.dic of IPADIC',
    );
    expect(dictionaries.covers(jmdict), isTrue);
    expect(dictionaries.covers(kanjidic), isFalse);
    expect(dictionaries.covers(ccCedictHans), isFalse);
    expect(open().status.installed, installed);
  });

  test(
    'shows how far a download has come, then that it prepares them',
    () async {
      final dictionaries = open();
      final states = <DeviceDictionaryStatus>[];
      dictionaries.changes.listen(states.add);

      await dictionaries.download();
      await pumpEventQueue();

      final progress = [for (final state in states) ?state.progress];
      expect(progress.first.received, 0);
      expect(
        progress.where((step) => step.received > 0 && !step.preparing),
        isNotEmpty,
      );
      expect(progress.last.preparing, isTrue);
      expect(progress.last.total, pack.length + export.length);
      expect(states.last.progress, isNull);
      expect(states.last.installed, isNotNull);
    },
  );

  test('refuses a file that isn’t the one the instance named, keeps nothing '
      'of it, and says so', () async {
    gateway.bytes[exportUrl] = [...export, 0];
    final dictionaries = open();

    await dictionaries.download();

    expect(dictionaries.status.installed, isNull);
    expect(dictionaries.status.failed, isTrue);
    expect(dictionaries.status.progress, isNull);
    expect(held(), isEmpty);
    expect(dictionaries.covers(jmdict), isFalse);
  });

  test('refuses an IPADIC missing a file MeCab reads, and unpacks nothing but '
      'what MeCab reads', () {
    final bad = ipadicPack(names: ['char.bin', 'dicrc', 'matrix.bin']);
    final into = Directory('${folder.path}/ipadic');
    File('${folder.path}/bad.tar.gz').writeAsBytesSync(bad);
    expect(
      () => unpackIpadic(File('${folder.path}/bad.tar.gz'), into),
      throwsFormatException,
    );
    expect(into.existsSync(), isFalse);

    File('${folder.path}/odd.tar.gz').writeAsBytesSync(
      ipadicPack(
        names: [
          'char.bin',
          'dicrc',
          'matrix.bin',
          'sys.dic',
          'unk.dic',
          'mecabrc',
          '../escaped',
          'extra.txt',
        ],
      ),
    );
    unpackIpadic(File('${folder.path}/odd.tar.gz'), into);
    expect(
      {for (final file in into.listSync()) file.uri.pathSegments.last},
      {'char.bin', 'dicrc', 'matrix.bin', 'sys.dic', 'unk.dic', 'mecabrc'},
    );
    expect(File('${folder.path}/escaped').existsSync(), isFalse);
  });

  test(
    'asks once per device: the answer is kept, and agreeing downloads',
    () async {
      final declined = open();
      expect(declined.status.asked, isFalse);

      await declined.answer(agreed: false);

      expect(declined.status.asked, isTrue);
      expect(gateway.downloaded, isEmpty);
      expect(open().status.asked, isTrue);

      final agreed = open();
      await agreed.answer(agreed: true);
      expect(agreed.status.installed, isNotNull);
    },
  );

  test('cuts lines with the files installed, and only lines of the '
      'dictionary the device holds', () async {
    final dictionaries = open();
    expect(await dictionaries.wordsOf(jmdict, ['今日は']), isNull);

    await dictionaries.download();
    final installed = dictionaries.status.installed!;

    expect(
      (await dictionaries.wordsOf(jmdict, ['今日は']))!.single.single.text,
      '[今日は]',
    );
    expect(analyser.read, [
      p.join(folder.path, installed.ipadic),
      p.join(folder.path, installed.database),
    ]);
    expect(await dictionaries.wordsOf(wiktionaryDe, ['Haus']), isNull);
    expect(await dictionaries.wordOfStretch(wiktionaryDe, 'Haus'), isNull);
  });

  test('asks the instance for newer ones once 30 days have passed, '
      'downloading only what changed', () async {
    final installedAt = DateTime.utc(2026, 10, 15);
    final dictionaries = open();
    await withClock(Clock.fixed(installedAt), dictionaries.download);
    final before = dictionaries.status.installed!;
    gateway.downloaded.clear();
    final askedBefore = gateway.asked;

    await withClock(
      Clock.fixed(installedAt.add(const Duration(days: 29))),
      () => dictionaries.wordsOf(jmdict, ['今日']),
    );
    expect(gateway.asked, askedBefore, reason: 'not due yet');

    final newer = exportBytes([
      exportEntry(
        '1358280',
        '食べる',
        reading: 'たべる',
        version: 'fedcba9876543210',
      ),
    ]);
    gateway
      ..offered = [
        offered('mecab-ipadic', '$ipadicUrl', pack),
        offered('jmdict-en', '$exportUrl', newer),
      ]
      ..bytes[exportUrl] = newer;
    final later = installedAt.add(const Duration(days: 31));
    await withClock(Clock.fixed(later), () async {
      final updated = dictionaries.changes.firstWhere(
        (state) => state.installed?.database != before.database,
      );
      await dictionaries.wordsOf(jmdict, ['今日']);
      await updated;
    });

    final after = dictionaries.status.installed!;
    expect(gateway.downloaded, [exportUrl], reason: 'IPADIC is the same');
    expect(after.ipadic, before.ipadic);
    expect(after.checkedAt, later);
    expect(held(), {after.ipadic, after.database});
  });

  test('removes them: lines then go through the instance again', () async {
    final dictionaries = open();
    await dictionaries.answer(agreed: true);

    await dictionaries.remove();

    expect(dictionaries.status.installed, isNull);
    expect(dictionaries.covers(jmdict), isFalse);
    expect(held(), isEmpty);
    expect(open().status, const DeviceDictionaryStatus(asked: true));
  });

  group('DictionaryRepository', () {
    test('cuts lines on the device where it holds the dictionary, never '
        'sending them to the instance', () async {
      final instance = FakeDictionaryGateway(words: [word('1', '今日')]);
      final dictionaries = open();
      await dictionaries.download();
      final repository = DictionaryRepository(instance, dictionaries);

      final [line] = await repository.wordsOf(jmdict, ['今日は']);
      final stretch = await repository.wordOfStretch(jmdict, '今日', start: 2);

      expect(line.single.text, '[今日は]');
      expect(stretch.start, 2);
      expect(instance.keysAsked, isEmpty);
      expect(analyser.asked, [
        ['今日は'],
      ]);
      await repository.wordsOf(jmdict, ['今日は']);
      expect(analyser.asked, hasLength(1), reason: 'cut once');
    });

    test('asks the instance where cutting on the device fails', () async {
      analyser = FakeJapaneseAnalyser(
        cut: (sentence) => throw StateError('No MeCab'),
      );
      final instance = FakeDictionaryGateway(words: [word('1', '今日')]);
      final dictionaries = open();
      await dictionaries.download();
      final repository = DictionaryRepository(instance, dictionaries);

      final [line] = await repository.wordsOf(jmdict, ['今日']);

      expect(line.single.entries.single.headword, '今日');
      expect(instance.keysAsked, isNotEmpty);
    });
  });
}
