import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionary_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionary_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/ipadic_pack.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/japanese_analyser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/device_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:path/path.dart' as p;

export 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/ipadic_pack.dart';

/// Japanese's dictionaries on this device (ADR 0012, decided 2026-10-15):
/// MeCab's IPADIC and the instance's JMdict, downloaded from the instance in
/// use once the person agrees (the Watch screen asks once per device;
/// Settings downloads and removes them), checked against their hashes, and
/// kept in [folder], IPADIC unpacked and JMdict built into a database. With
/// them, lines are cut into words and looked up here, and their text never
/// leaves the device. The instance is asked for newer files at most every
/// [checkEvery], and only what changed is downloaded again. They belong to
/// the device, as its settings do: the same for every person, kept across
/// instances.
class FileDeviceDictionaries(
  final DeviceDictionaryGateway _gateway,
  final JapaneseAnalyser _analyser, {
  required final Directory folder,
  DeviceDictionaryStatus initial = const DeviceDictionaryStatus(),
  final Duration checkEvery = const Duration(days: 30),
}) implements DeviceDictionaries {
  this {
    _status = initial;
  }

  /// Opens the dictionaries kept in [folder], reading what is installed at
  /// once (so the first screen knows), and clears what an interrupted
  /// download or a replaced installation left behind.
  factory open(
    DeviceDictionaryGateway gateway,
    JapaneseAnalyser analyser, {
    required Directory folder,
  }) {
    return FileDeviceDictionaries(
      gateway,
      analyser,
      folder: folder,
      initial: _readManifest(folder),
    ).._clearLeftovers();
  }

  /// The name of IPADIC among the files the instance offers.
  static const _ipadicName = 'mecab-ipadic';

  late DeviceDictionaryStatus _status;
  final _changes = StreamController<DeviceDictionaryStatus>.broadcast();
  Future<void>? _downloading;
  var _checkedThisRun = false;

  /// Where they stand now.
  @override
  DeviceDictionaryStatus get status => _status;

  /// Where they stand, each time that changes.
  @override
  Stream<DeviceDictionaryStatus> get changes => _changes.stream;

  /// Whether lines in [dictionary] are cut and looked up on the device: it
  /// is the instance's Japanese dictionary the device holds.
  @override
  bool covers(Dictionary dictionary) => switch (_status.installed) {
    final installed? =>
      dictionary.kind == DictionaryKind.words &&
          dictionary.language.split('-').first.toLowerCase() ==
              DeviceDictionaries.language &&
          dictionary.source == installed.source &&
          dictionary.glossLanguage == installed.glossLanguage,
    null => false,
  };

  /// The files the instance offers devices; none when it offers none, or
  /// can't be reached.
  @override
  Future<List<DeviceFile>> offered() async {
    try {
      return await _gateway.files(DeviceDictionaries.language);
    } on Object catch (error) {
      log('The instance offers no dictionaries', name: 'Device', error: error);
      return const [];
    }
  }

  /// Notes that the person answered the offer to download them, which is
  /// then made no more on this device; downloads them if they [agreed].
  @override
  Future<void> answer({required bool agreed}) async {
    _emit(_with(asked: true));
    _writeManifest();
    if (agreed) {
      await download();
    }
  }

  /// Downloads the dictionaries the instance offers, those the device holds
  /// already left as they are, and installs them; the one under way when
  /// one is. A failure leaves what was installed, and says so in [status].
  @override
  Future<void> download() =>
      _downloading ??= _download(quietly: false).whenComplete(() {
        _downloading = null;
      });

  /// Removes the dictionaries from the device: lines are then looked up
  /// through the instance again.
  @override
  Future<void> remove() async {
    await _downloading;
    _emit(_with(installed: null, failed: false));
    _writeManifest();
    _clearLeftovers();
  }

  /// [sentences], each cut into the words of [dictionary] on the device;
  /// null when the device doesn't hold it ([covers]). Asks the instance for
  /// newer dictionaries once [checkEvery] has passed.
  @override
  Future<List<List<SentencePart>>?> wordsOf(
    Dictionary dictionary,
    List<String> sentences,
  ) async {
    final installed = _status.installed;
    if (installed == null || !covers(dictionary)) {
      return null;
    }
    _checkIfDue(installed);
    return await _analyser.wordsOf(
      ipadic: p.join(folder.path, installed.ipadic),
      database: p.join(folder.path, installed.database),
      sentences: sentences,
    );
  }

  /// [text], a stretch of a line chosen by hand from [start], looked up as
  /// one word of [dictionary] on the device; null when the device doesn't
  /// hold it.
  @override
  Future<SentencePart?> wordOfStretch(
    Dictionary dictionary,
    String text, {
    int start = 0,
  }) async {
    final installed = _status.installed;
    if (installed == null || !covers(dictionary)) {
      return null;
    }
    return await _analyser.wordOfStretch(
      database: p.join(folder.path, installed.database),
      text: text,
      start: start,
    );
  }

  @override
  Future<void> dispose() => _changes.close();

  /// Asks the instance for newer dictionaries, once a run, when the last
  /// time is [checkEvery] ago; quietly, as nobody asked for it.
  void _checkIfDue(DeviceInstallation installed) {
    if (_checkedThisRun ||
        _downloading != null ||
        clock.now().difference(installed.checkedAt) < checkEvery) {
      return;
    }
    _checkedThisRun = true;
    _downloading = _download(quietly: true).whenComplete(() {
      _downloading = null;
    });
  }

  Future<void> _download({required bool quietly}) async {
    if (!quietly) {
      _emit(
        _with(
          progress: const DeviceDictionaryProgress(received: 0, total: 0),
          failed: false,
        ),
      );
    }
    final downloads = Directory(p.join(folder.path, 'downloads'));
    try {
      final offered = await _gateway.files(DeviceDictionaries.language);
      final ipadic = offered.where((file) => file.name == _ipadicName);
      final dictionary = offered.where((file) => file.name != _ipadicName);
      if (ipadic.length != 1 || dictionary.length != 1) {
        throw StateError('The instance offers no dictionaries for devices');
      }
      final installed = _status.installed;
      final files = [ipadic.single, dictionary.single];
      final wanted = [
        for (final file in files)
          if (installed?.files[file.name] != file.sha256) file,
      ];
      final now = clock.now().toUtc();
      if (installed != null && wanted.isEmpty) {
        _emit(_with(installed: installed.checked(now), progress: null));
        _writeManifest();
        return;
      }

      // Downloaded, each checked against its hash.
      final total = wanted.fold<int>(0, (sum, file) => sum + file.size);
      var received = 0;
      var shown = 0;
      downloads.createSync(recursive: true);
      final got = <String, File>{};
      for (final file in wanted) {
        got[file.name] = await _fetch(
          file,
          File(p.join(downloads.path, _named(file))),
          onBytes: (count) {
            received += count;
            // A step at a time, not on every chunk.
            if (!quietly && received - shown >= total ~/ 200) {
              shown = received;
              _emit(
                _with(
                  progress: DeviceDictionaryProgress(
                    received: received,
                    total: total,
                  ),
                ),
              );
            }
          },
        );
      }

      // Unpacked and built, on an isolate, as it takes seconds.
      if (!quietly) {
        _emit(
          _with(
            progress: DeviceDictionaryProgress(
              received: total,
              total: total,
              preparing: true,
            ),
          ),
        );
      }
      final ipadicFolder = switch (got[_ipadicName]) {
        null => installed!.ipadic,
        _ => 'ipadic-${ipadic.single.sha256.substring(0, 16)}',
      };
      final database = switch (got[dictionary.single.name]) {
        null => installed!.database,
        _ =>
          '${dictionary.single.name}-'
              '${dictionary.single.sha256.substring(0, 16)}.sqlite',
      };
      final pack = got[_ipadicName]?.path;
      final export = got[dictionary.single.name]?.path;
      final root = folder.path;
      final built = await _prepareOnIsolate(
        pack: pack,
        ipadic: p.join(root, ipadicFolder),
        export: export,
        database: p.join(root, database),
      );
      final next = DeviceInstallation(
        ipadic: ipadicFolder,
        database: database,
        source: built?.source ?? installed!.source,
        glossLanguage: built?.glossLanguage ?? installed!.glossLanguage,
        files: {for (final file in files) file.name: file.sha256},
        bytes:
            _sizeOf(Directory(p.join(root, ipadicFolder))) +
            File(p.join(root, database)).lengthSync(),
        installedAt: now,
        checkedAt: now,
      );
      _emit(_with(installed: next, progress: null, failed: false));
      _writeManifest();
    } on Object catch (error, st) {
      log(
        'Downloading the dictionaries failed',
        name: 'Device',
        error: error,
        stackTrace: st,
      );
      _emit(_with(progress: null, failed: !quietly || _status.failed));
    } finally {
      _clearLeftovers();
    }
  }

  /// Downloads [file] into [into], hashing it as it comes; a
  /// [FileSystemException] when what came isn't the file the instance
  /// named, which is then gone.
  Future<File> _fetch(
    DeviceFile file,
    File into, {
    required void Function(int count) onBytes,
  }) async {
    final part = File('${into.path}.part');
    final digest = _Digest();
    final hashing = sha256.startChunkedConversion(digest);
    final sink = part.openWrite();
    var size = 0;
    try {
      await for (final chunk in _gateway.download(file.url)) {
        sink.add(chunk);
        hashing.add(chunk);
        size += chunk.length;
        onBytes(chunk.length);
      }
    } finally {
      await sink.close();
    }
    hashing.close();
    if (size != file.size || '${digest.value}' != file.sha256) {
      part.deleteSync();
      throw FileSystemException('Not the file the instance named', into.path);
    }
    return part.renameSync(into.path);
  }

  /// A file's name as downloaded: its name and the start of its hash.
  static String _named(DeviceFile file) =>
      '${file.name}-${file.sha256.substring(0, 16)}';

  DeviceDictionaryStatus _with({
    Object? installed = _keep,
    bool? asked,
    Object? progress = _keep,
    bool? failed,
  }) => DeviceDictionaryStatus(
    installed: identical(installed, _keep)
        ? _status.installed
        : installed as DeviceInstallation?,
    asked: asked ?? _status.asked,
    progress: identical(progress, _keep)
        ? _status.progress
        : progress as DeviceDictionaryProgress?,
    failed: failed ?? _status.failed,
  );

  void _emit(DeviceDictionaryStatus state) {
    _status = state;
    if (!_changes.isClosed) {
      _changes.add(state);
    }
  }

  File get _manifest => File(p.join(folder.path, 'manifest.json'));

  /// Keeps what is installed and whether the person was asked, beside its
  /// place first, then renamed into it.
  void _writeManifest() {
    folder.createSync(recursive: true);
    File('${_manifest.path}.part')
      ..writeAsStringSync(
        jsonEncode({
          'format': 1,
          'asked': _status.asked,
          'installed': _status.installed?.toJson(),
        }),
        flush: true,
      )
      ..renameSync(_manifest.path);
  }

  /// What [folder]'s manifest keeps; nothing installed and nobody asked
  /// when there is none, or one this app can't read.
  static DeviceDictionaryStatus _readManifest(Directory folder) {
    try {
      final json = jsonDecode(
        File(p.join(folder.path, 'manifest.json')).readAsStringSync(),
      );
      if (json case {'format': 1, 'asked': final bool asked}) {
        final installed = DeviceInstallation.fromJson(json['installed']);
        final complete =
            installed != null &&
            Directory(p.join(folder.path, installed.ipadic)).existsSync() &&
            File(p.join(folder.path, installed.database)).existsSync();
        return DeviceDictionaryStatus(
          installed: complete ? installed : null,
          asked: asked,
        );
      }
    } on Object {
      // None yet, or unreadable: as if none.
    }
    return const DeviceDictionaryStatus();
  }

  /// Deletes everything in [folder] but the manifest and what is installed:
  /// downloads, what an interrupted one left, and what an update replaced.
  /// What can't go yet (a database still open on Windows) goes next time.
  void _clearLeftovers() {
    if (!folder.existsSync()) {
      return;
    }
    final installed = _status.installed;
    final kept = {
      'manifest.json',
      ?installed?.ipadic,
      ?installed?.database,
      if (_downloading != null && _status.progress != null) 'downloads',
    };
    for (final entry in folder.listSync()) {
      if (kept.contains(p.basename(entry.path))) {
        continue;
      }
      try {
        entry.deleteSync(recursive: true);
      } on FileSystemException catch (error) {
        log('Couldn’t delete ${entry.path}', name: 'Device', error: error);
      }
    }
  }
}

/// What `FileDeviceDictionaries._with` keeps as it is.
const _keep = Object();

/// Runs [_prepare] on an isolate of its own; made here, apart from the
/// manager, so that the closure sent along captures nothing but these.
Future<DeviceDictionaryInfo?> _prepareOnIsolate({
  required String? pack,
  required String ipadic,
  required String? export,
  required String database,
}) => Isolate.run(
  () => _prepare(
    pack: pack,
    ipadic: ipadic,
    export: export,
    database: database,
  ),
);

/// Unpacks the IPADIC [pack] into [ipadic] where it is new, and builds the
/// dictionary [export] into [database] where that is. Returns what the
/// export says of its dictionary; null when none was built.
Future<DeviceDictionaryInfo?> _prepare({
  required String? pack,
  required String ipadic,
  required String? export,
  required String database,
}) async {
  if (pack != null) {
    unpackIpadic(File(pack), Directory(ipadic));
  }
  return export == null
      ? null
      : await buildDeviceDictionary(File(export), File(database));
}

/// How many bytes the files in [folder] take.
int _sizeOf(Directory folder) => folder
    .listSync(recursive: true)
    .whereType<File>()
    .fold(0, (sum, file) => sum + file.lengthSync());

/// Where a chunked hash leaves its digest.
final class _Digest() implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest digest) => value = digest;

  @override
  void close() {}
}
