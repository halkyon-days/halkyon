import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_content/halkyone_content.dart'
    show FileCache, FileLimitReached, FileRoom, FileServerGateway, isSha256;
import 'package:halkyone_core/halkyone_core.dart'
    show CoalescingRunner, SerialQueue;
import 'package:halkyone_halkyon_core/core/asset/data/asset_gateway.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_sealing.dart';
import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';
import 'package:halkyone_halkyon_core/core/asset/model/stored_file.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/tree_files.dart';

/// Files that content names and no asset row of the person's holds, read
/// from where they came: a suggestion's, from its thread (Halkyon's ADR
/// 0065, D17).
abstract interface class ForeignFiles() {
  /// What is known of the file [id] without fetching it; null for one
  /// that isn't among these.
  ({String sha256, String mimeType, String fileName, int? byteSize})? describe(
    String id,
  );

  /// The file [id]'s bytes, fetched.
  Future<Uint8List> bytesOf(String id);
}

/// The files of the person's content (ADR 0004, rule 5): an asset row each,
/// synced like all content, and the file itself on this device and the
/// server, by its SHA-256.
///
/// A file added here is kept on this device and waits to be uploaded; the
/// uploads run whenever `uploadTriggers` fires (after each sync, so the row
/// is usually on the server before its file), one at a time, and what fails
/// waits for the next time. A file this device lacks is downloaded when asked
/// for, checked against its hash and kept.
///
/// A file of a private studyset (ADR 0019, D5) is sealed with its tree's key
/// for its row before it is hashed ([AssetSealing]): the row's hash and the
/// file uploaded (`encrypted`) are the sealed file's, and the instance never
/// sees it readable. This device keeps the sealed file under its hash, to
/// upload and check, and the opened one under the hash of what was sealed,
/// which only the row's sealed payload tells, for what reads files by path.
/// The same file in a private and a readable studyset, or in two private
/// trees, is a file per key.
class AssetRepository(
  final AssetGateway _rows,
  final FileServerGateway _server,
  final FileCache _files,
  final AssetSealing _sealing, {
  Stream<void> uploadTriggers = const Stream.empty(),

  /// Whether files may go up and come down now: not while sync holds them
  /// back on mobile data (Halkyon's ADR 0042); always where not said.
  final bool Function() _filesAllowed = _always,

  /// The largest PDF the instance keeps, as its basics say (`FILE_MAX_MB`,
  /// Halkyon's ADR 0048's amendment of 23 Nov 2026); [defaultMaxPdfBytes]
  /// where not said.
  final Future<int> Function() maxPdfBytes = _defaultMaxPdf,

  /// Files read from elsewhere before the person's own ([withForeign]).
  final ForeignFiles? _foreign,
}) implements TreeFiles {
  this {
    _triggers = uploadTriggers.listen((_) {
      // A sync may have brought rows: the index is read anew.
      _sealedIndex = null;
      unawaited(uploadPending());
    });
  }

  /// The sealed rows by their key and the hash of what they hold
  /// (`<keyId>|<sha256>`), read once until rows change, so adding many files
  /// doesn't open every row for each (the reading of 22 Oct).
  Map<String, AssetRow>? _sealedIndex;

  /// The largest file the server takes, of any kind but a PDF.
  static const maxBytes = 20 * 1024 * 1024;

  /// The largest PDF an instance takes unless it says otherwise (decided
  /// 2026-10-03; 100 MB since 2026-11-09), as one before `FILE_MAX_MB`
  /// does.
  static const defaultMaxPdfBytes = 100 * 1024 * 1024;

  static Future<int> _defaultMaxPdf() async => defaultMaxPdfBytes;

  /// The largest PDF an instance takes, as [ask] has it say (its basics'
  /// `max_file_bytes`), for [maxPdfBytes]: asked once it is first needed and
  /// kept; [defaultMaxPdfBytes] where it names none, and while it can't be
  /// asked, which the next call asks again.
  static Future<int> Function() instanceMaxPdfBytes(
    Future<int?> Function() ask,
  ) {
    int? known;
    return () async {
      if (known case final most?) {
        return most;
      }
      try {
        return known = await ask() ?? defaultMaxPdfBytes;
      } on Object {
        return defaultMaxPdfBytes;
      }
    };
  }

  /// A PDF's media type.
  static const pdfMediaType = 'application/pdf';

  /// The largest file of [mimeType] this instance takes: a PDF as large as
  /// it says, any other [maxBytes].
  Future<int> maxBytesOf(String mimeType) async =>
      mimeType == pdfMediaType ? await maxPdfBytes() : maxBytes;

  late final StreamSubscription<void> _triggers;

  /// Adding one file at a time, so a file added twice at once is one row.
  final _adding = SerialQueue();

  /// The downloads under way, by hash, so a file asked for twice at once is
  /// downloaded once.
  final _downloads = <String, Future<Uint8List?>>{};

  /// Uploads what waits, one round at a time: a call during a round runs
  /// one more after it.
  late final _uploads = CoalescingRunner(
    _uploadAll,
    onError: (error, _) =>
        log('Uploading files failed', name: 'Assets', error: error),
  );

  /// Whether it stopped: no round starts any more.
  var _stopped = false;

  /// Adds [bytes], a file named [fileName] of [mimeType] in the studyset
  /// [studysetId] (sealed with its tree's key where it is private; readable
  /// without a studyset), and returns the id of its asset row: the row of
  /// the same file under the same key if there is one, else a new one.
  /// Throws an [ArgumentError] for an empty file or one too large for its
  /// kind ([maxBytesOf]).
  Future<String> add(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String? studysetId,
  }) async => await _add(
    bytes,
    fileName: fileName,
    mimeType: mimeType,
    keyId: studysetId == null ? null : await _sealing.keyToWriteIn(studysetId),
    studysetId: studysetId,
  );

  /// Adds [bytes] as [add] does, for the item [itemId] of [kind]: sealed
  /// with the key of the tree it is in, where that is private; kept where
  /// the files of [studysetId], the studyset it is in, are, where given.
  Future<String> addToItem(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required ItemKind kind,
    required String itemId,
    String? studysetId,
  }) async => await _add(
    bytes,
    fileName: fileName,
    mimeType: mimeType,
    keyId: await _sealing.keyOfItem(kind, itemId),
    studysetId: studysetId,
  );

  /// The key the files of [studysetId]'s tree are sealed with; null while
  /// it is readable.
  Future<String?> keyOfStudyset(String studysetId) =>
      _sealing.keyOfStudyset(studysetId);

  /// The id of the asset row of the file with [sha256] where it would be
  /// added for the item [itemId] of [kind] (in [studysetId], where given);
  /// null while there is none.
  Future<String?> idInItem(
    String sha256, {
    required ItemKind kind,
    required String itemId,
    String? studysetId,
  }) async => await _idUnder(
    sha256,
    await _sealing.keyOfItem(kind, itemId),
    studysetId: studysetId,
  );

  /// Adds [bytes] for a suggestion the person writes within the shared
  /// studyset [studysetId], which they only view (Halkyon's ADR 0071,
  /// A43): among their own files, as they can't write the studyset's, under
  /// its key where it has one, until the suggestion takes it along.
  Future<String> addForSuggestion(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String studysetId,
  }) async => await _add(
    bytes,
    fileName: fileName,
    mimeType: mimeType,
    keyId: await _sealing.keyToWriteIn(studysetId),
  );

  /// Whether the row [id] is one of the files of [studysetId]: where its
  /// files are kept, so the studyset's members read it (where rows go by
  /// their key, wherever it is).
  Future<bool> isInStudyset(String id, String studysetId) async {
    final row = await _rows.byId(id);
    return row != null &&
        (await _rows.bySha256(row.sha256, studysetId: studysetId))?.id == id;
  }

  /// What [fetched], the file of the asset row [assetId] in the studyset
  /// [studysetId] fetched without the row (a draft's, Halkyon's ADR 0065,
  /// D15), holds: opened where the studyset is private (the file names its
  /// key), as it is where it is readable; null where it doesn't open here.
  Future<Uint8List?> openWithoutRow(
    Uint8List fetched, {
    required String assetId,
    required String studysetId,
  }) async => await _sealing.keyOfStudyset(studysetId) == null
      ? fetched
      : _sealing.openFile(fetched, assetId: assetId);

  @override
  Future<String> addWithKey(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String? keyId,
  }) => _add(bytes, fileName: fileName, mimeType: mimeType, keyId: keyId);

  /// Adds [bytes] sealed with [keyId], readable without, in the studyset
  /// [studysetId] where it is known, whose files a gateway may keep apart.
  Future<String> _add(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String? keyId,
    String? studysetId,
  }) async {
    if (bytes.isEmpty || bytes.length > await maxBytesOf(mimeType)) {
      throw ArgumentError.value(bytes.length, 'bytes', 'is out of range');
    }
    return await _adding.run(() async {
      final plain = sha256.convert(bytes).toString();
      await _files.write(plain, bytes);
      if (keyId == null) {
        if (await _rows.bySha256(plain, studysetId: studysetId) case final row?
            when row.keyId == null) {
          return row.id;
        }
        final id = await _rows.insert(
          id: _rows.newId(),
          sha256: plain,
          mimeType: mimeType,
          byteSize: bytes.length,
          payload: encodeAssetPayload(fileName: fileName),
          studysetId: studysetId,
        );
        // Every new row asks the server, even for a file uploaded before:
        // the server may have pruned it once no row referred to it.
        await _files.markPending(plain);
        return id;
      }
      if (await _sealedRowOf(plain, keyId) case final row?) {
        return row.id;
      }
      final id = _rows.newId();
      final sealed = _sealing.sealFile(bytes, keyId: keyId, assetId: id);
      final hash = sha256.convert(sealed).toString();
      await _files.write(hash, sealed);
      await _rows.insert(
        id: id,
        sha256: hash,
        mimeType: mimeType,
        byteSize: sealed.length,
        payload: encodeAssetPayload(fileName: fileName, plainSha256: plain),
        keyId: keyId,
      );
      // Read anew next time, with this row.
      _sealedIndex = null;
      await _files.markPending(hash);
      return id;
    });
  }

  /// Puts back on this device, from [files] by the SHA-256 of their
  /// content (an archive's `files/`), each a row names and this device
  /// lacks: a readable row's as itself, owing the file node its upload; a
  /// private one's opened, as this device keeps what it opened, so it
  /// serves it here alone (sealing it anew would make another file than
  /// the row's). Anything else is kept out: a file no row names, or one
  /// whose content isn't what its name says. Returns how many it put back
  /// (the developer's, 21 Nov 2026: files a device added and never
  /// uploaded, back from the archives they came from).
  Future<int> putBackMissing(FileSource files) => _adding.run(() async {
    final readable = <String>{};
    final private = <String>{};
    for (final row in await _rows.all()) {
      if (row.locked || !isSha256(row.sha256)) {
        continue;
      }
      if (row.keyId == null) {
        readable.add(row.sha256);
      } else if (_plainOf(row) case final plain?) {
        private.add(plain);
      }
    }
    var putBack = 0;
    for (final hash in files.hashes) {
      final named = readable.contains(hash) || private.contains(hash);
      // each read only where it is missing, one at a time
      if (!named || !isSha256(hash) || await _files.read(hash) != null) {
        continue;
      }
      final bytes = await files.read(hash);
      if (sha256.convert(bytes).toString() != hash) {
        continue;
      }
      await _files.write(hash, bytes);
      if (readable.contains(hash)) {
        await _files.markPending(hash);
      }
      putBack++;
    }
    return putBack;
  });

  /// What the file of the asset row [id] holds, to find it elsewhere and
  /// [putBackMissing] (a PDF on the person's Jellyfin, the developer's, 27
  /// Nov 2026): the SHA-256 of its content as it is before any sealing, the
  /// name it came with, and the row's size, which for a `sealed` file is
  /// the sealed one's, a little larger. Null for no such row, a locked one,
  /// or one whose payload doesn't say.
  Future<({String sha256, String fileName, int byteSize, bool sealed})?>
  missingFileOf(String id) async {
    final row = await _rows.byId(id);
    if (row == null || row.locked || !isSha256(row.sha256)) {
      return null;
    }
    final plain = row.keyId == null ? row.sha256 : _plainOf(row);
    if (plain == null) {
      return null;
    }
    final String fileName;
    try {
      fileName = decodeAssetPayload(row.payload);
    } on FormatException {
      return null;
    }
    return (
      sha256: plain,
      fileName: fileName,
      byteSize: row.byteSize,
      sealed: row.keyId != null,
    );
  }

  /// The row of the file whose content before sealing has [plain] as its
  /// hash, sealed with [keyId]; null while there is none.
  Future<AssetRow?> _sealedRowOf(String plain, String keyId) async {
    final index = _sealedIndex ??= {
      for (final row in await _rows.all())
        if (row.keyId case final rowKey? when !row.locked)
          if (_plainOf(row) case final rowPlain?) '$rowKey|$rowPlain': row,
    };
    return index['$keyId|$plain'];
  }

  /// The hash of what [row]'s sealed file holds; null for a readable row,
  /// or one whose payload doesn't say.
  static String? _plainOf(AssetRow row) {
    try {
      return switch (decodeAssetInfo(row.payload).plainSha256) {
        final plain? when isSha256(plain) => plain,
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  /// The ids of the person's asset rows holding each file of [plain] (each
  /// a SHA-256 of a file as it is before any sealing): readable rows by
  /// their hash, sealed ones by the hash their payload names, read on the
  /// device alone (Halkyon's ADR 0048, D6). A file held by none is left out.
  Future<Map<String, Set<String>>> idsHolding(Set<String> plain) async {
    final held = <String, Set<String>>{};
    if (plain.isEmpty) {
      return held;
    }
    for (final row in await _rows.all()) {
      if (row.locked) {
        continue;
      }
      final hash = row.keyId == null ? row.sha256 : _plainOf(row);
      if (hash != null && plain.contains(hash)) {
        (held[hash] ??= {}).add(row.id);
      }
    }
    return held;
  }

  /// The id of the asset row of the file with [sha256] (as it is before any
  /// sealing) where it would be added for the studyset [studysetId]: sealed
  /// with its tree's key, or readable; null while the person has none.
  Future<String?> idOf(String sha256, {required String? studysetId}) async {
    final keyId = studysetId == null
        ? null
        : await _sealing.keyOfStudyset(studysetId);
    return await _idUnder(sha256, keyId, studysetId: studysetId);
  }

  /// The id of the row of the file with [sha256] sealed with [keyId], or
  /// readable without one, where [studysetId]'s files are kept.
  Future<String?> _idUnder(
    String sha256,
    String? keyId, {
    String? studysetId,
  }) async {
    if (keyId != null) {
      return (await _sealedRowOf(sha256, keyId))?.id;
    }
    return switch (await _rows.bySha256(sha256, studysetId: studysetId)) {
      final row? when row.keyId == null => row.id,
      _ => null,
    };
  }

  @override
  Future<String?> keyIdOf(String id) async => (await _rows.byId(id))?.keyId;

  @override
  Future<bool> exists(String id) async => await _rows.byId(id) != null;

  /// The key of the tree the item [id] of [kind] is in; null while
  /// readable.
  Future<String?> keyOfItem(ItemKind kind, String id) =>
      _sealing.keyOfItem(kind, id);

  @override
  Future<({Uint8List bytes, String fileName, String mimeType})?> plainOf(
    String id,
  ) async => switch (await fileOf(id)) {
    final file? => (
      bytes: file.bytes,
      fileName: file.fileName,
      mimeType: file.mimeType,
    ),
    null => null,
  };

  /// The same files, and [foreign] ones read where they came from before
  /// the person's own: for content looked at as a suggestion, which never
  /// adds a file. Uploads nothing.
  AssetRepository withForeign(ForeignFiles foreign) => AssetRepository(
    _rows,
    _server,
    _files,
    _sealing,
    filesAllowed: _filesAllowed,
    maxPdfBytes: maxPdfBytes,
    foreign: foreign,
  );

  /// The file of the asset row [id]: from this device, else downloaded.
  /// Null when it can't be had now: no such row, no connection, or not
  /// uploaded yet.
  Future<StoredFile?> fileOf(String id) async {
    if (_foreign?.describe(id) case final file?) {
      return await _foreignFileOf(id, file);
    }
    final row = await _rows.byId(id);
    if (row == null || row.locked || !isSha256(row.sha256)) {
      return null;
    }
    if (row.keyId != null) {
      return await _sealedFileOf(row);
    }
    final bytes =
        await _files.read(row.sha256) ??
        await (_downloads[row.sha256] ??=
            _download(
              id,
              row.sha256,
            ).whenComplete(() {
              _downloads.remove(row.sha256);
            }));
    if (bytes == null) {
      return null;
    }
    String fileName;
    try {
      fileName = decodeAssetPayload(row.payload);
    } on FormatException {
      fileName = '';
    }
    return StoredFile(
      bytes: bytes,
      mimeType: row.mimeType,
      fileName: fileName,
      path: _files.pathOf(row.sha256),
    );
  }

  /// The foreign file [id], described as [file]: kept on this device by its
  /// hash once fetched and checked against it, as any file is. Null where
  /// it can't be fetched or doesn't match.
  Future<StoredFile?> _foreignFileOf(
    String id,
    ({String sha256, String mimeType, String fileName, int? byteSize}) file,
  ) async {
    if (!isSha256(file.sha256)) {
      return null;
    }
    var bytes = await _files.read(file.sha256);
    if (bytes == null) {
      try {
        bytes = await _foreign!.bytesOf(id);
      } on Object catch (error) {
        log(
          'A foreign file was not fetched: ${error.runtimeType}',
          name: 'Assets',
        );
        return null;
      }
      if (sha256.convert(bytes).toString() != file.sha256) {
        return null;
      }
      await _files.write(file.sha256, bytes);
    }
    return StoredFile(
      bytes: bytes,
      mimeType: file.mimeType,
      fileName: file.fileName,
      path: _files.pathOf(file.sha256),
    );
  }

  /// The file of the sealed [row], opened: as this device keeps it opened,
  /// else its sealed file (kept, or downloaded), checked against the row's
  /// hash, opened for the row, and checked against the hash of what was
  /// sealed.
  Future<StoredFile?> _sealedFileOf(AssetRow row) async {
    final plain = _plainOf(row);
    if (plain == null) {
      return null;
    }
    var bytes = await _files.read(plain);
    if (bytes == null) {
      final sealed =
          await _files.read(row.sha256) ??
          await (_downloads[row.sha256] ??= _download(row.id, row.sha256)
              .whenComplete(() {
                // A block, not an arrow: the future removed is this one,
                // and returned it would be waited for by itself.
                _downloads.remove(row.sha256);
              }));
      final opened = sealed == null
          ? null
          : _sealing.openFile(sealed, assetId: row.id);
      if (opened == null || sha256.convert(opened).toString() != plain) {
        return null;
      }
      await _files.write(plain, opened);
      bytes = opened;
    }
    return StoredFile(
      bytes: bytes,
      mimeType: row.mimeType,
      fileName: decodeAssetInfo(row.payload).fileName,
      path: _files.pathOf(plain),
    );
  }

  Future<Uint8List?> _download(String id, String hash) async {
    if (!_filesAllowed()) {
      // As without a connection: what this device lacks waits.
      return null;
    }
    try {
      final bytes = await _server.download(id);
      if (bytes == null || sha256.convert(bytes).toString() != hash) {
        return null;
      }
      await _files.write(hash, bytes);
      return bytes;
    } on Object catch (error) {
      log('Downloading a file failed', name: 'Assets', error: error);
      return null;
    }
  }

  /// Uploads the files that wait; what fails waits for the next time. One
  /// run at a time: a call during a run runs once more after it.
  Future<void> uploadPending() => _uploads.run();

  Future<void> _uploadAll() async {
    if (_stopped || !_filesAllowed()) {
      return;
    }
    for (final hash in await _files.pendingUploads()) {
      try {
        if (!await _upload(hash)) {
          continue;
        }
        await _files.clearPending(hash);
      } on FileLimitReached catch (error) {
        // The others wouldn't fit either: they stay on this device, and
        // the next round asks again, once room may have been made.
        log('No room for more files', name: 'Assets', error: error);
        return;
      } on Object catch (error) {
        // Without a connection the others fail too: next time.
        log('Uploading a file failed', name: 'Assets', error: error);
        return;
      }
    }
  }

  /// Uploads the file with [hash]; whether it no longer waits.
  Future<bool> _upload(String hash) async {
    final bytes = await _files.read(hash);
    if (bytes == null) {
      // Gone from this device: nothing to upload, ever.
      return true;
    }
    final row = await _rows.bySha256(hash);
    if (row == null) {
      // No live row names it any more, as one a private studyset's rewrite
      // replaced: never uploaded, least of all readable (the reading of 22
      // Oct).
      return true;
    }
    // A sealed file says so, as only a readable one is looked into.
    final encrypted = row.keyId != null;
    final description = await _server.startUpload(
      hash,
      bytes.length,
      encrypted: encrypted,
    );
    if (description == null) {
      return true;
    }
    return await _server.upload(description, bytes) &&
        await _server.finishUpload(hash, encrypted: encrypted);
  }

  /// How much room the person's files take on the server, and may take; null
  /// when that can't be asked now (no connection).
  Future<FileRoom?> room() async {
    try {
      return await _server.room();
    } on Exception catch (error) {
      log('Asking for the room of files failed', name: 'Assets', error: error);
      return null;
    }
  }

  /// The size of the file [id] in bytes, from its row; null without one.
  Future<int?> byteSizeOf(String id) async => switch (_foreign?.describe(id)) {
    final file? => file.byteSize,
    null => (await _rows.byId(id))?.byteSize,
  };

  /// Deletes the row of the file [id], blanked first: the file goes from the
  /// server once nothing refers to it, and stops taking the person's room.
  /// Only for files no content refers to any more.
  @override
  Future<void> delete(String id) async {
    final row = await _rows.byId(id);
    await _rows.delete(id);
    _sealedIndex = null;
    // Its upload, if still waiting, is no longer owed (the reading of 22
    // Oct), unless another row holds the same file.
    if (row != null && await _rows.bySha256(row.sha256) == null) {
      await _files.clearPending(row.sha256);
    }
  }

  /// Stops uploading; an upload under way finishes first.
  Future<void> dispose() async {
    await _triggers.cancel();
    _stopped = true;
    await _uploads.idle;
  }
}

bool _always() => true;
