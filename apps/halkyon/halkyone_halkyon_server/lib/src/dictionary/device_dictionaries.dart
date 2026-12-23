import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_server/src/dictionary/dictionary_loader.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// What a device downloads to look Japanese up by itself (ADR 0012, decided
// 2026-10-15): MeCab's IPADIC, which the curator packs beside the dictionary
// files, and JMdict as this instance holds it, exported from its tables, so
// the device finds words by the same keys and keeps the same versions as the
// instance does. The device then cuts subtitles into words and looks them up
// without sending their text anywhere.

/// The web server's path the files are served at.
const deviceDictionaryPath = 'device-dictionaries';

/// The IPADIC pack's name in the dictionaries' folder (the curator's
/// `ipadicFile`).
const _ipadicPack = 'mecab-ipadic.tar.gz';

/// The dictionaries a device of each language downloads, by their source
/// and meaning language: Japanese's words, with English meanings.
const _exported = {
  'ja': [(source: 'jmdict', glossLanguage: 'en')],
};

/// The format of an export, its header's `format`.
const deviceExportFormat = 1;

/// A file ready to download: what it is, its name as served, and its hash
/// and size.
typedef _Ready = ({
  String name,
  String served,
  File file,
  String sha256,
  int size,
});

/// The files devices download from [Serverpod]'s instance: which are ready,
/// making the exports as they are first asked for (or as the dictionaries
/// load), and which file a name served is. Tests point it at folders of
/// their own.
final class DeviceDictionaries {
  DeviceDictionaries._(this._pod);

  factory DeviceDictionaries.of(Serverpod pod) =>
      _ofPod[pod] ??= DeviceDictionaries._(pod);

  static final _ofPod = Expando<DeviceDictionaries>('Device dictionaries');

  final Serverpod _pod;

  /// Where the curator's files are.
  Directory dictionaries = dictionaryFolder();

  /// Where the exports are kept, made anew after a restart.
  Directory exports = Directory(
    '${Directory.systemTemp.path}/halkyon-device-dictionaries',
  );

  /// Runs `work` in a session of its own, outliving the request that
  /// started it: the server's own sessions; tests give theirs.
  late Future<void> Function(Future<void> Function(Session session) work)
  inSession = _pod.withSession;

  final _ready = <String, _Ready>{};
  final _making = <String, Future<void>>{};

  /// The files a device studying [language] downloads, once every one of
  /// them is ready (one without the others is of no use); none while one is
  /// being made, which this starts. None where the instance has no web
  /// server to serve them from.
  Future<List<DeviceDictionaryFile>> filesFor(
    Session session,
    String language,
  ) async {
    final wanted = _exported[language.split('-').first.toLowerCase()];
    final base = _baseUrl();
    if (wanted == null || base == null) {
      return const [];
    }
    final ready = [
      await _ipadic(),
      for (final dictionary in wanted)
        await _export(
          session,
          source: dictionary.source,
          glossLanguage: dictionary.glossLanguage,
        ),
    ];
    if (ready.contains(null)) {
      return const [];
    }
    return [
      for (final file in ready.nonNulls)
        DeviceDictionaryFile(
          name: file.name,
          url: '$base/$deviceDictionaryPath/${file.served}',
          sha256: file.sha256,
          size: file.size,
        ),
    ];
  }

  /// Makes the exports of every dictionary devices download that isn't made
  /// yet, and waits for them: as the server starts and after a load, so the
  /// first device to ask needn't wait.
  Future<void> prepare(Session session) async {
    for (final dictionaries in _exported.values) {
      for (final dictionary in dictionaries) {
        await _export(
          session,
          source: dictionary.source,
          glossLanguage: dictionary.glossLanguage,
        );
      }
    }
    await Future.wait(_making.values);
  }

  /// The file served as [served], if it is one of those ready.
  File? servedFile(String served) => _ready[served]?.file;

  /// The web server's public address.
  String? _baseUrl() {
    final web = _pod.config.webServer;
    if (web == null) {
      return null;
    }
    final usual = web.publicScheme == 'https' ? 443 : 80;
    final port = web.publicPort == usual ? '' : ':${web.publicPort}';
    return '${web.publicScheme}://${web.publicHost}$port';
  }

  /// The IPADIC pack, served under a name of its hash; null where the
  /// curator wrote none.
  Future<_Ready?> _ipadic() async {
    final file = File('${dictionaries.path}/$_ipadicPack');
    if (!file.existsSync()) {
      return null;
    }
    final stat = file.statSync();
    // Hashed again only once the curator replaced it.
    if (_ready.values.where((ready) => ready.name == 'mecab-ipadic').firstOrNull
        case final known?
        when known.size == stat.size &&
            known.file.statSync().modified == stat.modified) {
      return known;
    }
    final hash = await _sha256(file);
    _ready.removeWhere((_, ready) => ready.name == 'mecab-ipadic');
    final served = 'mecab-ipadic-${hash.substring(0, 16)}.tar.gz';
    return _ready[served] = (
      name: 'mecab-ipadic',
      served: served,
      file: file,
      sha256: hash,
      size: stat.size,
    );
  }

  /// The export of the dictionary of [source] with meanings in
  /// [glossLanguage] as it is loaded now; null while it is being made,
  /// which this starts, and where no such dictionary is loaded.
  Future<_Ready?> _export(
    Session session, {
    required String source,
    required String glossLanguage,
  }) async {
    // SELECT … FROM "dictionary_source"
    //   WHERE "source" = $1 AND "glossLanguage" = $2
    final loaded = await DictionarySource.db.findFirstRow(
      session,
      where: (t) =>
          t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
    );
    if (loaded == null) {
      return null;
    }
    final served =
        '$source-$glossLanguage-${loaded.fileHash.substring(0, 16)}.jsonl.gz';
    // Made again should its file have gone (the temporary folder cleared).
    if (_ready[served] case final ready? when ready.file.existsSync()) {
      return ready;
    }
    _ready.remove(served);
    final file = File('${exports.path}/$served');
    if (file.existsSync()) {
      return _ready[served] = (
        name: '$source-$glossLanguage',
        served: served,
        file: file,
        sha256: await _sha256(file),
        size: file.lengthSync(),
      );
    }
    _making[served] ??= _make(loaded, file, served);
    return null;
  }

  /// Writes the export of [loaded] into [file], served as [served], in a
  /// session of its own, then deletes the exports of the dictionary as it
  /// was loaded before. A failure is logged, and the export made again when
  /// next asked for.
  Future<void> _make(DictionarySource loaded, File file, String served) async {
    final name = '${loaded.source}-${loaded.glossLanguage}';
    try {
      await inSession((session) async {
        try {
          await writeDictionaryExport(session, loaded, file);
        } on Object catch (error, st) {
          session.log(
            'Exporting $name for devices failed',
            level: LogLevel.error,
            exception: error,
            stackTrace: st,
          );
          rethrow;
        }
      });
      for (final other in exports.listSync().whereType<File>()) {
        final otherName = other.uri.pathSegments.last;
        if (otherName.startsWith('$name-') && otherName != served) {
          _ready.remove(otherName);
          other.deleteSync();
        }
      }
    } on Object {
      // Logged above; made again when next asked for.
    } finally {
      // The future removed is this one: awaiting it would wait for itself.
      unawaited(_making.remove(served));
    }
  }

  /// [file]'s SHA-256, in hex, read a chunk at a time.
  static Future<String> _sha256(File file) async {
    final digest = _Digest();
    final hashing = sha256.startChunkedConversion(digest);
    await file.openRead().forEach(hashing.add);
    hashing.close();
    return '${digest.value}';
  }
}

/// Where a chunked hash leaves its digest.
final class _Digest implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest digest) => value = digest;

  @override
  void close() {}
}

/// Writes the dictionary [loaded] as this instance holds it into [file], as
/// gzipped JSON lines: first a header (`format`, the source, its languages,
/// version, licence and credits, how many entries), then each entry in the
/// dictionary's order with what a device needs to find and show it as the
/// instance would (`DictionaryEndpoint.withKeys`): its id, headword,
/// reading, rank, labels, the entry as cards take it, its version and its
/// keys. Written beside its place first, then renamed into it.
Future<void> writeDictionaryExport(
  Session session,
  DictionarySource loaded,
  File file,
) async {
  await file.parent.create(recursive: true);
  final part = File('${file.path}.part');
  final lines = StreamController<String>();
  final written = lines.stream
      .map((line) => '$line\n')
      .transform(utf8.encoder)
      .transform(gzip.encoder)
      .pipe(part.openWrite());
  lines.add(
    jsonEncode({
      'format': deviceExportFormat,
      'source': loaded.source,
      'kind': loaded.kind,
      'language': loaded.language,
      'glossLanguage': loaded.glossLanguage,
      'sourceVersion': loaded.sourceVersion,
      'license': loaded.license,
      'credits': [for (final credit in loaded.credits) credit.toJson()],
      'entryCount': loaded.entryCount,
    }),
  );
  const page = 2000;
  var after = 0;
  while (true) {
    // SELECT … FROM "dictionary_entry" WHERE the dictionary is this one
    //   AND "id" > $after ORDER BY "id" LIMIT 2000
    final entries = await DictionaryEntry.db.find(
      session,
      where: (t) =>
          t.source.equals(loaded.source) &
          t.glossLanguage.equals(loaded.glossLanguage) &
          (t.id > after),
      orderBy: (t) => t.id,
      limit: page,
    );
    if (entries.isEmpty) {
      break;
    }
    // SELECT "key", "sourceId" FROM "dictionary_key" WHERE the dictionary
    //   is this one AND "sourceId" IN (…)
    final keys = <String, List<String>>{};
    for (final key in await DictionaryKey.db.find(
      session,
      where: (t) =>
          t.source.equals(loaded.source) &
          t.glossLanguage.equals(loaded.glossLanguage) &
          t.sourceId.inSet({for (final entry in entries) entry.sourceId}),
    )) {
      (keys[key.sourceId] ??= []).add(key.key);
    }
    for (final entry in entries) {
      lines.add(
        jsonEncode({
          'id': entry.sourceId,
          'headword': entry.headword,
          'reading': ?entry.reading,
          'rank': entry.rank,
          'labels': [
            for (final label in entry.labels.split('|'))
              if (label.isNotEmpty) label,
          ],
          'entry': entry.entry,
          'version': entry.version,
          'keys': keys[entry.sourceId] ?? const <String>[],
        }),
      );
    }
    after = entries.last.id!;
  }
  await lines.close();
  await written;
  await part.rename(file.path);
}

/// Serves the files devices download on [pod]'s web server, at
/// `/device-dictionaries/<name>`: only those [DeviceDictionaries] has ready
/// under that name, never any other file. Caddy forwards the path to it
/// (`deploy/Caddyfile`).
void addDeviceDictionaryRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer.addRoute(_DeviceDictionaryRoute(), '/$deviceDictionaryPath/*');
}

class _DeviceDictionaryRoute extends Route {
  _DeviceDictionaryRoute() : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final name = request.url.pathSegments.last;
    final file = DeviceDictionaries.of(session.serverpod).servedFile(name);
    if (file == null || !file.existsSync()) {
      return Response.notFound();
    }
    return Response.ok(
      body: Body.fromDataStream(
        file.openRead().map(Uint8List.fromList),
        contentLength: file.lengthSync(),
        mimeType: MimeType.parse('application/gzip'),
      ),
      headers: Headers.fromMap({
        // Its name holds its hash: what is served under it never changes.
        HttpHeaders.cacheControlHeader: ['public, max-age=31536000, immutable'],
      }),
    );
  }
}
