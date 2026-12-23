import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';

import 'package:halkyone_halkyon_curator/src/sources/alphabets.dart';
import 'package:halkyone_halkyon_curator/src/sources/cedict.dart';
import 'package:halkyone_halkyon_curator/src/sources/jlpt.dart';
import 'package:halkyone_halkyon_curator/src/sources/jmdict_xml.dart';
import 'package:halkyone_halkyon_curator/src/sources/kanjidic.dart';
import 'package:halkyone_halkyon_curator/src/sources/krdict.dart';
import 'package:halkyone_halkyon_curator/src/sources/tatoeba.dart';
import 'package:halkyone_halkyon_curator/src/sources/tatoeba_readings.dart';
import 'package:halkyone_halkyon_curator/src/sources/unihan.dart';
import 'package:halkyone_halkyon_curator/src/sources/wiktionary.dart';
import 'package:halkyone_halkyon_curator/src/wordfreq.dart';

/// JMdict in English with Tatoeba's sentences, as EDRDG makes it every day.
final jmdictSource = Uri.parse(
  'https://www.edrdg.org/pub/Nihongo/JMdict_e_examp.gz',
);

/// KANJIDIC2, as EDRDG makes it every day.
final kanjidicSource = Uri.parse(
  'https://www.edrdg.org/kanjidic/kanjidic2.xml.gz',
);

/// The dictionary files an update writes, by name.
const updatedFiles = ['jmdict-en.jsonl.gz', 'kanjidic-en.jsonl.gz'];

/// How the curator converts the sources now. Raise it whenever a new
/// curator writes something else from the same download (a label, a field),
/// so that an instance converts again as soon as the new curator runs
/// rather than at its next update, up to a week later. 2: kanji labelled
/// by their radical. 3: furigana over JMdict's examples, from Tatoeba's
/// transcriptions.
const conversion = 3;

/// The file in the dictionaries' folder that says which [conversion] made
/// them. The server reads only dictionary files (`.jsonl`, `.jsonl.gz`).
const conversionFile = '.conversion';

/// Fetches [uri] into [file].
typedef Fetch = Future<void> Function(Uri uri, File file);

/// Fetches [uri] into [file] over HTTPS, saying who asks; throws for any
/// answer but 200.
Future<void> httpFetch(Uri uri, File file) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 30)
    ..userAgent = 'halkyone_halkyon_curator (dictionary update)';
  try {
    final response = await (await client.getUrl(uri)).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('$uri answered ${response.statusCode}.', uri: uri);
    }
    await response.pipe(file.openWrite());
  } finally {
    client.close();
  }
}

/// Brings the dictionary files in [into] up to date from EDRDG's files of
/// the day: JMdict with its sentences, furigana over them from Tatoeba's
/// transcriptions (`addTatoebaReadings`), and KANJIDIC2 with the kana, the
/// JLPT levels from the curator's [data] folder (`data/README.md`). Each
/// file is written beside its place first and then put there at once, so
/// the server never reads half of one; should anything fail, the files
/// there stay as they were. Once all are there, [conversionFile] says how
/// they were made. Returns the files written.
Future<List<File>> updateDictionaries({
  required Directory into,
  required Directory data,
  Fetch fetch = httpFetch,
}) async {
  final downloads = await Directory.systemTemp.createTemp('dictionaries');
  try {
    final jmdictXml = File('${downloads.path}/JMdict_e_examp.gz');
    final kanjidicXml = File('${downloads.path}/kanjidic2.xml.gz');
    await fetch(jmdictSource, jmdictXml);
    await fetch(kanjidicSource, kanjidicXml);

    Stream<String> text(File file) =>
        file.openRead().transform(gzip.decoder).transform(utf8.decoder);
    final jmdict = await _write(
      File('${downloads.path}/${updatedFiles[0]}'),
      jmdictXmlDictionary(
        text(jmdictXml),
        jlpt: await readJlptLevels(Directory('${data.path}/jlpt')),
        examples: true,
      ),
    );
    final jmdictRead = await addTatoebaReadings(
      jmdict,
      code: 'jpn',
      downloads: downloads,
      fetch: fetch,
    );
    final kanjidic = await _write(
      File('${downloads.path}/${updatedFiles[1]}'),
      Stream.fromIterable(
        kanjidicDictionary(
          await text(kanjidicXml).join(),
          jlpt: await readKanjiJlpt(File('${data.path}/kanji-jlpt.json')),
        ),
      ),
    );
    await into.create(recursive: true);
    final written = [
      await _putInPlace(jmdictRead, into, name: updatedFiles[0]),
      await _putInPlace(kanjidic, into),
    ];
    await File('${into.path}/$conversionFile').writeAsString('$conversion');
    return written;
  } finally {
    await downloads.delete(recursive: true);
  }
}

/// [lines] gzipped into [file].
Future<File> _write(File file, Stream<String> lines) async {
  await lines
      .transform(utf8.encoder)
      .transform(gzip.encoder)
      .pipe(file.openWrite());
  return file;
}

/// [file] moved into [folder] under its name (or [name]): copied beside
/// its place (`.part`, which the server doesn't read), then renamed over
/// it, which replaces it at once.
Future<File> _putInPlace(File file, Directory folder, {String? name}) async {
  name ??= file.uri.pathSegments.last;
  final part = await file.copy('${folder.path}/.$name.part');
  return await part.rename('${folder.path}/$name');
}

/// When the dictionary files in [folder] were last brought up to date: the
/// oldest of them; null when one is missing, or when another [conversion]
/// made them (or one from before the curator said).
DateTime? lastUpdated(Directory folder) {
  final made = File('${folder.path}/$conversionFile');
  if (!made.existsSync() || made.readAsStringSync().trim() != '$conversion') {
    return null;
  }
  DateTime? oldest;
  for (final name in updatedFiles) {
    final file = File('${folder.path}/$name');
    if (!file.existsSync()) {
      return null;
    }
    final modified = file.lastModifiedSync();
    if (oldest == null || modified.isBefore(oldest)) {
      oldest = modified;
    }
  }
  return oldest;
}

/// Wiktionary in English as Wiktextract reads it, every language in one
/// file, made anew about monthly (kaikki.org).
final wiktionarySource = Uri.parse(
  'https://kaikki.org/dictionary/raw-wiktextract-data.jsonl.gz',
);

/// How the curator converts Wiktionary now; raise it as [conversion].
/// 2: Korean's words from KRDict, Wiktionary keeping their forms and the
/// Hanja's readings beside them ([wiktionaryKoreanFile]).
const wiktionaryConversion = 2;

/// The file in the dictionaries' folder where a Wiktionary update keeps
/// what Korean's dictionaries take from it ([WiktionaryKorean], gzipped
/// JSON; the server reads only dictionary files).
const wiktionaryKoreanFile = '.wiktionary-ko.json.gz';

/// The file in the dictionaries' folder that says which dump, languages
/// and [wiktionaryConversion] made the Wiktionary files.
const wiktionaryStateFile = '.wiktionary';

/// A download as it begins: when the file was last changed, and its bytes.
typedef Download = ({DateTime modified, Stream<List<int>> bytes});

/// When the file at a URI was last changed, without downloading it.
typedef Modified = Future<DateTime> Function(Uri uri);

/// Starts downloading the file at a URI.
typedef Open = Future<Download> Function(Uri uri);

HttpClient _client() => HttpClient()
  ..connectionTimeout = const Duration(seconds: 30)
  ..userAgent = 'halkyone_halkyon_curator (dictionary update)';

/// When [uri] last changed, as its `Last-Modified` says; throws for any
/// answer but 200 or without the date.
Future<DateTime> httpModified(Uri uri) async {
  final client = _client();
  try {
    final response = await (await client.headUrl(uri)).close();
    await response.drain<void>();
    return _modifiedOf(uri, response);
  } finally {
    client.close();
  }
}

/// Downloads [uri] as a stream; throws for any answer but 200 or without
/// a date.
Future<Download> httpOpen(Uri uri) async {
  final client = _client();
  try {
    final response = await (await client.getUrl(uri)).close();
    return (modified: _modifiedOf(uri, response), bytes: response);
  } finally {
    // Closes once the download is read.
    client.close();
  }
}

DateTime _modifiedOf(Uri uri, HttpClientResponse response) {
  if (response.statusCode != HttpStatus.ok) {
    throw HttpException('$uri answered ${response.statusCode}.', uri: uri);
  }
  final modified = response.headers.value(HttpHeaders.lastModifiedHeader);
  if (modified == null) {
    throw HttpException('$uri says no date.', uri: uri);
  }
  return HttpDate.parse(modified);
}

/// The dictionary files [languages] (`de`, `el`, `en`) are learnt with from
/// Wiktionary: each language with English meanings, and English with
/// German ones, German being the app's other language.
({Set<String> languages, Set<String> translatedInto}) wiktionaryOutputs(
  Set<String> languages,
) => (
  languages: languages.difference({'en'}),
  translatedInto: languages.contains('en') ? {'de'} : const {},
);

/// Brings the Wiktionary files for [languages] in [into] up to date: only
/// when the dump changed since they were made, or the languages, or how
/// the curator converts it ([wiktionaryStateFile]). The dump is converted
/// as it downloads, never kept (some 3 GB); each file is written beside
/// its place and renamed over it. The word frequencies are in the
/// curator's [data] folder (`wordfreq/`). Each file takes Tatoeba's
/// sentences as examples before it is put in place. For [korean], it keeps
/// what Korean's dictionaries take from the dump ([wiktionaryKoreanFile]).
/// Returns the files written, none when they were up to date.
Future<List<File>> updateWiktionary({
  required Directory into,
  required Directory data,
  required Set<String> languages,
  bool korean = false,
  Modified modified = httpModified,
  Open open = httpOpen,
  Fetch fetch = httpFetch,
}) async {
  if (languages.isEmpty && !korean) {
    return const [];
  }
  final state = File('${into.path}/$wiktionaryStateFile');
  final dumped = await modified(wiktionarySource);
  final wanted = _wiktionaryState(dumped, languages, korean: korean);
  if (state.existsSync() && state.readAsStringSync() == wanted) {
    return const [];
  }
  final download = await open(wiktionarySource);
  final outputs = wiktionaryOutputs(languages);
  final frequencies = {
    for (final language in {...languages, 'en'})
      if (File('${data.path}/wordfreq/small_$language.msgpack.gz')
          case final file when file.existsSync())
        language: await WordFrequencies.read(file),
  };
  final work = await Directory.systemTemp.createTemp('wiktionary-update');
  final koreanFromDump = korean ? WiktionaryKorean() : null;
  try {
    final converted = await wiktionaryDictionaries(
      download.bytes
          .transform(gzip.decoder)
          .transform(utf8.decoder)
          .transform(const LineSplitter()),
      into: work,
      sourceVersion: download.modified.toIso8601String().substring(0, 10),
      languages: outputs.languages,
      translatedInto: outputs.translatedInto,
      frequencies: frequencies,
      korean: koreanFromDump,
    );
    await into.create(recursive: true);
    if (koreanFromDump != null) {
      final kept = File('${work.path}/$wiktionaryKoreanFile');
      await kept.writeAsBytes(
        gzip.encode(utf8.encode(koreanFromDump.toJson())),
      );
      await _putInPlace(kept, into);
    }
    final written = [
      for (final file in converted)
        await _putInPlace(
          await _withExamples(file, work: work, fetch: fetch),
          into,
          name: file.uri.pathSegments.last,
        ),
    ];
    await state.writeAsString(
      _wiktionaryState(download.modified, languages, korean: korean),
    );
    return written;
  } finally {
    await work.delete(recursive: true);
  }
}

/// [file] with Tatoeba's sentences as examples, or as it is should
/// Tatoeba fail: examples are worth having, never worth an update.
Future<File> _withExamples(
  File file, {
  required Directory work,
  required Fetch fetch,
}) async {
  try {
    return await addTatoebaExamples(file, downloads: work, fetch: fetch);
  } on Object catch (error) {
    stdout.writeln('Tatoeba left out of ${file.uri.pathSegments.last}: $error');
    return file;
  }
}

/// What [wiktionaryStateFile] says of files made from the dump of
/// [dumped] for [languages].
String _wiktionaryState(
  DateTime dumped,
  Set<String> languages, {
  required bool korean,
}) =>
    '${jsonEncode({
      'conversion': wiktionaryConversion,
      'dump': dumped.toUtc().toIso8601String(),
      'languages': [...languages]..sort(),
      'korean': korean,
    })}\n';

/// CC-CEDICT, as MDBG publishes it every day.
final cedictSource = Uri.parse(
  'https://www.mdbg.net/chinese/export/cedict/cedict_1_0_ts_utf-8_mdbg.txt.gz',
);

/// Brings CC-CEDICT's two files in [into] (simplified and traditional
/// characters) up to date from MDBG's file of the day, with the HSK levels
/// and word frequencies in the curator's [data] folder, and Tatoeba's
/// sentences as examples; each written beside its place and renamed over
/// it. Returns the files written.
Future<List<File>> updateCedict({
  required Directory into,
  required Directory data,
  Fetch fetch = httpFetch,
}) async {
  final downloads = await Directory.systemTemp.createTemp('cedict');
  try {
    final download = File('${downloads.path}/cedict.txt.gz');
    await fetch(cedictSource, download);
    final text = utf8.decode(gzip.decode(await download.readAsBytes()));
    final hsk = await readHskLevels(hskFile(data));
    final frequencies = File('${data.path}/wordfreq/small_zh.msgpack.gz');
    final words = frequencies.existsSync()
        ? await WordFrequencies.read(frequencies)
        : WordFrequencies.none;
    final written = [
      for (final traditional in [false, true])
        await _write(
          File('${downloads.path}/${cedictFileName(traditional: traditional)}'),
          Stream.fromIterable(
            cedictDictionary(
              text,
              traditional: traditional,
              hsk: hsk,
              frequencies: words,
            ),
          ),
        ),
    ];
    await into.create(recursive: true);
    return [
      for (final file in written)
        await _putInPlace(
          await _withExamples(file, work: downloads, fetch: fetch),
          into,
          name: file.uri.pathSegments.last,
        ),
    ];
  } finally {
    await downloads.delete(recursive: true);
  }
}

/// When CC-CEDICT's files in [folder] were last brought up to date: the
/// older of them; null when one is missing.
DateTime? cedictUpdated(Directory folder) {
  DateTime? oldest;
  for (final traditional in [false, true]) {
    final file = File(
      '${folder.path}/${cedictFileName(traditional: traditional)}',
    );
    if (!file.existsSync()) {
      return null;
    }
    final modified = file.lastModifiedSync();
    if (oldest == null || modified.isBefore(oldest)) {
      oldest = modified;
    }
  }
  return oldest;
}

/// Of the languages an instance keeps dictionaries of besides Japanese
/// ([languages], BCP 47 tags), those whose words Wiktionary gives; whether
/// Chinese is among them (CC-CEDICT's words, Unihan's characters, in both
/// scripts), Korean (KRDict's words, Unihan's Hanja, the Hangul letters)
/// and Greek (its alphabet besides Wiktionary's words).
({Set<String> wiktionary, bool chinese, bool korean, bool greek})
dictionarySources(Set<String> languages) {
  String primary(String tag) => tag.split('-').first.toLowerCase();
  return (
    wiktionary: {
      for (final language in languages)
        if (!{'zh', 'ko'}.contains(primary(language))) language,
    },
    chinese: languages.any((tag) => primary(tag) == 'zh'),
    korean: languages.any((tag) => primary(tag) == 'ko'),
    greek: languages.any((tag) => primary(tag) == 'el'),
  );
}

/// The dictionary files an update keeps in its folder for [languages]
/// besides Japanese; the curator's other files there are of languages no
/// longer kept, or of sources replaced (Korean's words from Wiktionary
/// before KRDict), and go ([removeUnwanted]).
Set<String> wantedFiles(Set<String> languages) {
  final (:wiktionary, :chinese, :korean, :greek) = dictionarySources(languages);
  final outputs = wiktionaryOutputs(wiktionary);
  return {
    ...updatedFiles,
    for (final language in outputs.languages)
      wiktionaryFileName(language, 'en'),
    for (final gloss in outputs.translatedInto) wiktionaryFileName('en', gloss),
    if (chinese) ...[
      cedictFileName(traditional: false),
      cedictFileName(traditional: true),
      unihanFileName(),
      unihanFileName(traditional: true),
    ],
    if (korean) ...[krdictFileName, unihanFileName(korean: true)],
    if (greek) greekAlphabetFileName,
  };
}

/// Removes from [into] the dictionary files the curator writes that
/// [languages] no longer want ([wantedFiles]), so the server unloads them;
/// files of others (an operator's own) stay. A source another replaces
/// ([_replacedBy]: Korean's words from Wiktionary by KRDict's) stays until
/// its replacement is there, so the language never goes missing between.
/// Returns the files removed.
List<File> removeUnwanted(Directory into, Set<String> languages) {
  if (!into.existsSync()) {
    return const [];
  }
  final wanted = wantedFiles(languages);
  final removed = <File>[];
  for (final entity in into.listSync()) {
    final name = entity.uri.pathSegments.last;
    final replacement = _replacedBy[name];
    if (entity is File &&
        name.endsWith('.jsonl.gz') &&
        const [
          'wiktionary-',
          'cc-cedict-',
          'unihan-',
          'krdict-',
          'greek-alphabet-',
        ].any(name.startsWith) &&
        !wanted.contains(name) &&
        !(replacement != null &&
            wanted.contains(replacement) &&
            !File('${into.path}/$replacement').existsSync())) {
      entity.deleteSync();
      removed.add(entity);
    }
  }
  return removed;
}

/// The files of sources another replaced, and the replacement's.
const _replacedBy = {'wiktionary-ko-en.jsonl.gz': krdictFileName};

/// Tatoeba's weekly export of a language's sentences ([code], ISO 639-3).
Uri tatoebaSentencesOf(String code) => Uri.parse(
  'https://downloads.tatoeba.org/exports/per_language/$code/'
  '${code}_sentences.tsv.bz2',
);

/// Tatoeba's weekly export of the translations between two languages.
Uri tatoebaLinksOf(String from, String to) => Uri.parse(
  'https://downloads.tatoeba.org/exports/per_language/$from/'
  '$from-${to}_links.tsv.bz2',
);

/// Tatoeba's weekly export of the transcriptions of a language's sentences
/// ([code], ISO 639-3).
Uri tatoebaTranscriptionsOf(String code) => Uri.parse(
  'https://downloads.tatoeba.org/exports/per_language/$code/'
  '${code}_transcriptions.tsv.bz2',
);

/// The lines of Tatoeba's export at [uri], fetched into [downloads] and
/// unpacked there once.
Future<Stream<String>> _tatoebaLines(
  Uri uri, {
  required Directory downloads,
  required Fetch fetch,
}) async {
  final name = uri.pathSegments.last;
  final packed = File('${downloads.path}/$name');
  final unpacked = File('${downloads.path}/${name.replaceAll('.bz2', '')}');
  if (!unpacked.existsSync()) {
    await fetch(uri, packed);
    final input = InputFileStream(packed.path);
    final output = OutputFileStream(unpacked.path);
    try {
      BZip2Decoder().decodeStream(input, output);
    } finally {
      await input.close();
      await output.close();
    }
    await packed.delete();
  }
  return unpacked
      .openRead()
      .transform(utf8.decoder)
      .transform(const LineSplitter());
}

/// [dictionary], a dictionary file just written (gzipped), with readings
/// over its examples from Tatoeba's transcriptions of the sentences in
/// [code] (`withTatoebaReadings`: furigana over Japanese, pinyin over
/// Chinese), downloaded into [downloads]; returns the file it wrote beside
/// it, or [dictionary] as it was should Tatoeba fail: readings are worth
/// having, never worth an update.
Future<File> addTatoebaReadings(
  File dictionary, {
  required String code,
  required Directory downloads,
  Fetch fetch = httpFetch,
}) async {
  try {
    final transcriptions = await readTatoebaTranscriptions(
      await _tatoebaLines(
        tatoebaTranscriptionsOf(code),
        downloads: downloads,
        fetch: fetch,
      ),
    );
    return await _write(
      File('${dictionary.path}.readings.gz'),
      withTatoebaReadings(
        dictionary
            .openRead()
            .transform(gzip.decoder)
            .transform(utf8.decoder)
            .transform(const LineSplitter()),
        transcriptions,
      ),
    );
  } on Object catch (error) {
    stdout.writeln(
      'Readings left out of ${dictionary.uri.pathSegments.last}: $error',
    );
    return dictionary;
  }
}

/// [dictionary], a dictionary file just written (gzipped), with Tatoeba's
/// sentences in its language that have a translation into its meaning
/// language as its entries' first examples (`withTatoebaExamples`), and
/// for Chinese pinyin over them (`addTatoebaReadings`),
/// downloaded into [downloads]; returns the file it wrote beside it. A
/// language Tatoeba has no code for here is left as it is.
Future<File> addTatoebaExamples(
  File dictionary, {
  required Directory downloads,
  Fetch fetch = httpFetch,
}) async {
  final header = jsonDecode(
    await dictionary
        .openRead()
        .transform(gzip.decoder)
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .first,
  ) as Map<String, Object?>;
  final from = tatoebaCode(header['language']! as String);
  final to = tatoebaCode(header['glossLanguage']! as String);
  if (from == null || to == null) {
    return dictionary;
  }
  Future<Stream<String>> download(Uri uri) =>
      _tatoebaLines(uri, downloads: downloads, fetch: fetch);

  final links = await readTatoebaLinks(
    await download(tatoebaLinksOf(from, to)),
  );
  final sentences = await readTatoebaSentences(
    await download(tatoebaSentencesOf(from)),
    wanted: links.containsKey,
  );
  final linked = {for (final ids in links.values) ...ids};
  final translations = await readTatoebaSentences(
    await download(tatoebaSentencesOf(to)),
    wanted: linked.contains,
  );
  final examples = await _write(
    File('${dictionary.path}.tatoeba.gz'),
    withTatoebaExamples(
      dictionary,
      sentences: sentences,
      translations: translations,
      links: links,
    ),
  );
  // Pinyin over Chinese; Tatoeba transcribes no other language of these
  // into readings.
  return from == 'cmn'
      ? await addTatoebaReadings(
          examples,
          code: from,
          downloads: downloads,
          fetch: fetch,
        )
      : examples;
}

/// KRDict's page of exports, which names the current one's download.
final krdictPage = Uri.parse(
  'https://krdict.korean.go.kr/download/downloadPopup',
);

/// The download of KRDict's export numbered [number].
Uri krdictDownloadOf(String number) =>
    Uri.parse('https://krdict.korean.go.kr/dicBatchDownload?seq=$number');

/// How the curator converts KRDict now; raise it as [conversion].
const krdictConversion = 1;

/// The file in the dictionaries' folder that says which export, which of
/// Wiktionary's Korean forms ([wiktionaryKoreanFile]) and which
/// [krdictConversion] made KRDict's file.
const krdictStateFile = '.krdict';

/// Brings KRDict's file in [into] up to date: only when its page offers
/// another export (about monthly, some 84 MB zipped, a gigabyte of JSON
/// read an entry at a time), Wiktionary's Korean forms changed, or how the
/// curator converts it; with the word frequencies in the curator's [data]
/// folder and Tatoeba's sentences as examples. Returns the files written,
/// none when it was up to date.
Future<List<File>> updateKrdict({
  required Directory into,
  required Directory data,
  Fetch fetch = httpFetch,
}) async {
  final work = await Directory.systemTemp.createTemp('krdict');
  try {
    final page = File('${work.path}/page.html');
    await fetch(krdictPage, page);
    final number = krdictJsonDownloadOf(await page.readAsString());
    if (number == null) {
      throw StateError("KRDict's page offers no export as JSON.");
    }
    final kept = File('${into.path}/$wiktionaryKoreanFile');
    final wanted =
        '${jsonEncode({'conversion': krdictConversion, 'export': number, 'wiktionary': kept.existsSync() ? kept.lastModifiedSync().toUtc().toIso8601String() : null})}\n';
    final state = File('${into.path}/$krdictStateFile');
    if (File('${into.path}/$krdictFileName').existsSync() &&
        state.existsSync() &&
        state.readAsStringSync() == wanted) {
      return const [];
    }
    final zip = File('${work.path}/krdict.zip');
    await fetch(krdictDownloadOf(number), zip);
    final (:version, :entries) = krdictExport(await zip.readAsBytes());
    final frequencies = File('${data.path}/wordfreq/small_ko.msgpack.gz');
    final written = await _write(
      File('${work.path}/$krdictFileName'),
      krdictDictionary(
        entries,
        sourceVersion: version,
        frequencies: frequencies.existsSync()
            ? await WordFrequencies.read(frequencies)
            : null,
        korean: kept.existsSync()
            ? WiktionaryKorean.fromJson(
                utf8.decode(gzip.decode(await kept.readAsBytes())),
              )
            : null,
      ),
    );
    await zip.delete();
    await into.create(recursive: true);
    final placed = await _putInPlace(
      await _withExamples(written, work: work, fetch: fetch),
      into,
      name: krdictFileName,
    );
    await state.writeAsString(wanted);
    return [placed];
  } finally {
    await work.delete(recursive: true);
  }
}

/// The Unihan database, as unicode.org publishes it with every version of
/// Unicode.
final unihanSource = Uri.parse(
  'https://www.unicode.org/Public/UCD/latest/ucd/Unihan.zip',
);

/// Brings the dictionary files of characters in [into] up to date: Chinese
/// characters in both scripts for [chinese] (Unihan, ranked by CC-CEDICT's
/// words, which also tell the traditional ones in use; HSK levels from the
/// curator's [data] folder), Korean Hanja with the Hangul letters for
/// [korean] (with the Hanja's native readings a Wiktionary update kept),
/// and the Greek alphabet for [greek]; each written beside its place and
/// renamed over it. Returns the files written.
Future<List<File>> updateCharacters({
  required Directory into,
  required Directory data,
  bool chinese = false,
  bool korean = false,
  bool greek = false,
  Fetch fetch = httpFetch,
}) async {
  if (!chinese && !korean && !greek) {
    return const [];
  }
  final work = await Directory.systemTemp.createTemp('characters');
  try {
    final made = <File>[];
    if (chinese || korean) {
      final zip = File('${work.path}/Unihan.zip');
      await fetch(unihanSource, zip);
      String? cedict;
      if (chinese) {
        final download = File('${work.path}/cedict.txt.gz');
        await fetch(cedictSource, download);
        cedict = utf8.decode(gzip.decode(await download.readAsBytes()));
      }
      final kept = File('${into.path}/$wiktionaryKoreanFile');
      made.addAll(
        await unihanDictionaries(
          await zip.readAsBytes(),
          into: work,
          languages: {if (chinese) 'zh', if (korean) 'ko'},
          data: data,
          cedict: cedict,
          eumhun: korean && kept.existsSync()
              ? WiktionaryKorean.fromJson(
                  utf8.decode(gzip.decode(await kept.readAsBytes())),
                ).hanja
              : const {},
        ),
      );
    }
    if (greek) {
      made.add(
        await _write(
          File('${work.path}/$greekAlphabetFileName'),
          Stream.fromIterable(greekAlphabet()),
        ),
      );
    }
    await into.create(recursive: true);
    return [for (final file in made) await _putInPlace(file, into)];
  } finally {
    await work.delete(recursive: true);
  }
}

/// When the dictionary files of characters in [folder] for [chinese],
/// [korean] and [greek] were last brought up to date: the oldest of them;
/// null when one is missing, or when the Hanja's readings a Wiktionary
/// update kept are newer than the Hanja's file.
DateTime? charactersUpdated(
  Directory folder, {
  bool chinese = false,
  bool korean = false,
  bool greek = false,
}) {
  final names = [
    if (chinese) ...[unihanFileName(), unihanFileName(traditional: true)],
    if (korean) unihanFileName(korean: true),
    if (greek) greekAlphabetFileName,
  ];
  DateTime? oldest;
  for (final name in names) {
    final file = File('${folder.path}/$name');
    if (!file.existsSync()) {
      return null;
    }
    final modified = file.lastModifiedSync();
    if (oldest == null || modified.isBefore(oldest)) {
      oldest = modified;
    }
  }
  final kept = File('${folder.path}/$wiktionaryKoreanFile');
  if (korean &&
      kept.existsSync() &&
      kept.lastModifiedSync().isAfter(
        File('${folder.path}/${unihanFileName(korean: true)}')
            .lastModifiedSync(),
      )) {
    return null;
  }
  return oldest;
}
