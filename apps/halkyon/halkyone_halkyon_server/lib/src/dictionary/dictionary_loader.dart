import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_server/src/dictionary/dictionary_search.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// The dictionary file format the loader reads, and the newest version of
/// it (the curator's README describes it).
const dictionaryFormat = 'halkyon-dictionary';
const dictionaryFormatVersion = 1;

/// How many entries go into the database at once.
const _batch = 1000;

/// The folder of dictionary files: `DICTIONARIES_DIR`, else `dictionaries`
/// in the server's folder.
Directory dictionaryFolder() =>
    Directory(Platform.environment['DICTIONARIES_DIR'] ?? 'dictionaries');

/// The loads asked for, one after another: two at once would both replace
/// a changed source, the second failing on the first's rows (and logging
/// it) for nothing.
Future<void> _loads = Future.value();

/// Loads every dictionary file in [directory] (`*.jsonl`, or gzipped
/// `*.jsonl.gz`) that changed since it was loaded: the operator drops a
/// file the curator wrote into the server's `dictionaries` folder, and the
/// server loads it on its next start. A file that can't be read is logged
/// and left out, the others still load. No folder, nothing to load.
///
/// Two files of one source in one meaning language (an old version left
/// beside the new one) are refused: neither loads, as which is meant is
/// unclear, and loading both would replace the source twice at every start.
/// A dictionary loaded before whose file is gone is unloaded.
/// Nothing here throws: the server starts it in the background, where an
/// error would end the process. Loads run one at a time.
Future<void> loadDictionaries(Session session, Directory directory) =>
    _loads = _loads.then((_) => _loadFolder(session, directory));

Future<void> _loadFolder(Session session, Directory directory) async {
  void failed(String message, Object error, StackTrace st) => session.log(
    message,
    level: LogLevel.error,
    exception: error,
    stackTrace: st,
  );
  try {
    if (!directory.existsSync()) {
      return;
    }
    final files = [
      for (final entity in directory.listSync())
        if (entity is File &&
            (entity.path.endsWith('.jsonl') ||
                entity.path.endsWith('.jsonl.gz')))
          entity,
    ]..sort((a, b) => a.path.compareTo(b.path));

    final bySource = <String, List<File>>{};
    final held = <(String, String)>{};
    var unreadable = false;
    for (final file in files) {
      try {
        final header = await _header(await _lines(file).first);
        final source = header['source']! as String;
        final glossLanguage = header['glossLanguage']! as String;
        (bySource['$source ($glossLanguage)'] ??= []).add(file);
        held.add((source, glossLanguage));
      } on Object catch (error, st) {
        unreadable = true;
        failed('Reading the dictionary ${file.path} failed.', error, st);
      }
    }
    // A dictionary whose file is gone goes too (a language the instance no
    // longer keeps, a source the curator replaced: Korean's words from
    // Wiktionary before KRDict); only when every file could be read, as an
    // unreadable one may be the gone dictionary's, and never for a folder
    // with none, as a volume made anew or a mount gone wrong leaves it:
    // that would unload every dictionary. Failing, it leaves the files to
    // load all the same.
    if (!unreadable && files.isNotEmpty) {
      try {
        await _unloadGone(session, held);
      } on Object catch (error, st) {
        failed('Unloading dictionaries whose file is gone failed.', error, st);
      }
    }
    for (final MapEntry(key: source, value: files) in bySource.entries) {
      if (files.length > 1) {
        session.log(
          'Several dictionary files of $source: '
          '${[for (final file in files) file.uri.pathSegments.last].join(', ')}. '
          'None of them was loaded; keep one.',
          level: LogLevel.error,
        );
        continue;
      }
      try {
        await loadDictionaryFile(session, files.single);
      } on Object catch (error, st) {
        failed(
          'Loading the dictionary ${files.single.path} failed.',
          error,
          st,
        );
      }
    }
  } on Object catch (error, st) {
    failed('Loading the dictionaries in ${directory.path} failed.', error, st);
  }
}

/// Unloads every dictionary but those [held] (by source and meaning
/// language): its entries, keys and source, in one transaction each.
Future<void> _unloadGone(Session session, Set<(String, String)> held) async {
  for (final loaded in await DictionarySource.db.find(session)) {
    if (held.contains((loaded.source, loaded.glossLanguage))) {
      continue;
    }
    await session.db.transaction((transaction) async {
      await DictionaryEntry.db.deleteWhere(
        session,
        where: (t) =>
            t.source.equals(loaded.source) &
            t.glossLanguage.equals(loaded.glossLanguage),
        transaction: transaction,
        noReturn: true,
      );
      await DictionaryKey.db.deleteWhere(
        session,
        where: (t) =>
            t.source.equals(loaded.source) &
            t.glossLanguage.equals(loaded.glossLanguage),
        transaction: transaction,
        noReturn: true,
      );
      await DictionarySearchKey.db.deleteWhere(
        session,
        where: (t) =>
            t.source.equals(loaded.source) &
            t.glossLanguage.equals(loaded.glossLanguage),
        transaction: transaction,
        noReturn: true,
      );
      await DictionarySource.db.deleteRow(
        session,
        loaded,
        transaction: transaction,
      );
    });
    session.log(
      'Unloaded the dictionary ${loaded.source} (${loaded.glossLanguage}): '
      'its file ${loaded.fileName} is gone.',
    );
  }
}

/// Loads the dictionary [file] unless it is loaded as it is: its source's
/// entries in its meaning language are replaced by the file's, all at once,
/// so a search meanwhile finds the old ones. Returns whether it loaded.
Future<bool> loadDictionaryFile(Session session, File file) async {
  final hash = (await sha256.bind(file.openRead()).first).toString();
  final lines = _lines(file);
  final header = await _header(await lines.first);
  final source = header['source']! as String;
  final glossLanguage = header['glossLanguage']! as String;
  final loaded = await DictionarySource.db.findFirstRow(
    session,
    where: (t) =>
        t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
  );
  // A dictionary loaded before its keys, or its search keys, had rows of
  // their own loads again.
  if (loaded?.fileHash == hash &&
      await DictionaryKey.db.findFirstRow(
            session,
            where: (t) =>
                t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
          ) !=
          null &&
      await hasSearchKeys(session, source, glossLanguage)) {
    return false;
  }

  final watch = Stopwatch()..start();
  final language = header['language']! as String;
  final name = file.uri.pathSegments.last;
  var count = 0;
  await session.db.transaction((transaction) async {
    // Neither the old rows nor the new ones are read back: a whole source
    // is hundreds of thousands of them.
    await DictionaryEntry.db.deleteWhere(
      session,
      where: (t) =>
          t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
      transaction: transaction,
      noReturn: true,
    );
    await DictionaryKey.db.deleteWhere(
      session,
      where: (t) =>
          t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
      transaction: transaction,
      noReturn: true,
    );
    await DictionarySearchKey.db.deleteWhere(
      session,
      where: (t) =>
          t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
      transaction: transaction,
      noReturn: true,
    );
    final batch = <DictionaryEntry>[];
    final keys = <DictionaryKey>[];
    final searchKeys = <DictionarySearchKey>[];
    Future<void> flush() async {
      await DictionaryEntry.db.insert(
        session,
        batch,
        transaction: transaction,
        noReturn: true,
      );
      await DictionaryKey.db.insert(
        session,
        keys,
        transaction: transaction,
        noReturn: true,
      );
      await DictionarySearchKey.db.insert(
        session,
        searchKeys,
        transaction: transaction,
        noReturn: true,
      );
      count += batch.length;
      batch.clear();
      keys.clear();
      searchKeys.clear();
    }

    await for (final line in _lines(file).skip(1)) {
      if (line.trim().isEmpty) {
        continue;
      }
      final json = jsonDecode(line) as Map<String, Object?>;
      final headword = json['headword']! as String;
      final reading = json['reading'] as String?;
      final entry = jsonEncode(json['entry']);
      final sourceId = json['id']! as String;
      final rank = json['rank']! as int;
      final entryKeys = (json['keys']! as List).cast<String>();
      final looseKeys = (json['looseKeys'] as List? ?? const []).cast<String>();
      // What finds the entry in running text: its own forms where the file
      // names them (a German word's, never its English meanings, which
      // would match English words in German text), else every key.
      final textKeys = (json['textKeys'] as List?)?.cast<String>() ?? entryKeys;
      keys.addAll([
        for (final key in {
          for (final key in textKeys)
            if (!key.contains(RegExp(r'\s')) && !key.contains('|'))
              key.toLowerCase(),
        })
          DictionaryKey(
            source: source,
            glossLanguage: glossLanguage,
            key: key,
            sourceId: sourceId,
            rank: rank,
          ),
      ]);
      // What a search finds it by: every key, as its barred keys hold it.
      searchKeys.addAll([
        for (final (key, loose) in {
          for (final key in entryKeys) (key.replaceAll('|', ' '), false),
          for (final key in looseKeys) (key.replaceAll('|', ' '), true),
        })
          if (key.isNotEmpty)
            DictionarySearchKey(
              source: source,
              glossLanguage: glossLanguage,
              key: key,
              loose: loose,
              start1: keyStart(key, 1),
              start2: keyStart(key, 2),
              start3: keyStart(key, 3),
              sourceId: sourceId,
              rank: rank,
            ),
      ]);
      batch.add(
        DictionaryEntry(
          source: source,
          sourceId: sourceId,
          language: language,
          glossLanguage: glossLanguage,
          headword: headword,
          reading: reading,
          rank: rank,
          labels: barred((json['labels']! as List).cast<String>()),
          searchKeys: barred(entryKeys),
          looseKeys: barred(looseKeys),
          entry: entry,
          version: entryVersion(headword, reading, entry),
        ),
      );
      if (batch.length == _batch) {
        await flush();
      }
    }
    await flush();

    final row = DictionarySource(
      id: loaded?.id,
      source: source,
      sourceVersion: header['sourceVersion']! as String,
      // Files written before kinds were all of words.
      kind: header['kind'] as String? ?? 'words',
      language: language,
      glossLanguage: glossLanguage,
      license: header['license']! as String,
      credits: [
        for (final credit
            in (header['credits']! as List).cast<Map<String, Object?>>())
          DictionaryCredit.fromJson(credit),
      ],
      entryCount: count,
      fileName: name,
      fileHash: hash,
      loadedAt: clock.now().toUtc(),
    );
    if (loaded == null) {
      await DictionarySource.db.insertRow(
        session,
        row,
        transaction: transaction,
      );
    } else {
      await DictionarySource.db.updateRow(
        session,
        row,
        transaction: transaction,
      );
    }
  });
  // Fresh statistics, or Postgres plans withKeys' lookups as if the keys
  // were few and reads all of them (0.6 s for JMdict rather than 20 ms).
  await session.db.unsafeExecute(
    'ANALYZE "dictionary_entry", "dictionary_key", "dictionary_search_key"',
  );
  session.log(
    'Loaded the dictionary $name: $count entries of $source '
    '(${header['sourceVersion']}) in ${watch.elapsed.inSeconds} s.',
  );
  return true;
}

/// Whether the dictionary of [source] in [glossLanguage] has its search
/// keys: one loaded before they had rows of their own has none until it
/// loads again, and is searched as before meanwhile.
Future<bool> hasSearchKeys(
  Session session,
  String source,
  String glossLanguage,
) async =>
    await DictionarySearchKey.db.findFirstRow(
      session,
      where: (t) =>
          t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
    ) !=
    null;

/// A digest of what a card takes of an entry: its [headword], [reading]
/// and [entry] (JSON). Sixteen hexadecimal digits of their SHA-256: enough
/// to tell a corrected entry from the one a card was made from.
String entryVersion(String headword, String? reading, String entry) => sha256
    .convert(utf8.encode([headword, reading ?? '', entry].join('\u0000')))
    .toString()
    .substring(0, 16);

/// The lines of [file], unzipped when its name ends in `.gz`.
Stream<String> _lines(File file) {
  final bytes = file.openRead();
  return (file.path.endsWith('.gz') ? bytes.transform(gzip.decoder) : bytes)
      .transform(utf8.decoder)
      .transform(const LineSplitter());
}

/// The file's first line, if it is a header the loader understands.
Future<Map<String, Object?>> _header(String line) async {
  final header = jsonDecode(line);
  if (header is! Map<String, Object?> || header['format'] != dictionaryFormat) {
    throw const FormatException('Not a dictionary file.');
  }
  final version = header['formatVersion'];
  if (version is! int || version > dictionaryFormatVersion) {
    throw FormatException(
      'Dictionary format $version; this server reads up to '
      '$dictionaryFormatVersion.',
    );
  }
  return header;
}
