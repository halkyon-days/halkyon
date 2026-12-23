import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show CoalescingRunner;
import 'package:halkyone_core/halkyone_core.dart' show generateUuidV7;
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/same_time_id.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_sealing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/model/attachment.dart';

/// A file the person picked, before it is attached.
typedef PickedAttachment = ({String name, String mimeType, Uint8List bytes});

/// The attachment [attachmentId]'s file is neither on this device nor to be
/// had now, so what needs it opened isn't done.
final class const AttachmentFileMissing(final String attachmentId)
    implements Exception {
  @override
  String toString() => 'AttachmentFileMissing($attachmentId)';
}

/// The files attached to the person's tasks and comments (Halkyon's ADR
/// 0043): a row each and the file itself, sealed as [AttachmentSealing] says
/// (with the person's key, the file for its row, so the instance sees
/// neither), kept on this device and on the server by the kept file's
/// hash.
///
/// A file added here is kept on this device, sealed and opened, and waits
/// to be uploaded; the uploads run whenever `uploadTriggers` fires (after
/// each sync, so the row is usually on the server before its file), one at
/// a time, and what fails waits for the next time. A file this device lacks
/// is downloaded when shown (D5), checked against its hashes and kept. On
/// mobile data, files wait while sync holds them back (ADR 0042).
class AttachmentRepository(
  final AttachmentGateway _gateway,
  final AttachmentSealing _sealing,
  final FileServerGateway _server,
  final FileCache _files, {
  Stream<void> uploadTriggers = const Stream.empty(),

  /// Whether files may go up and come down now (ADR 0042); always where not
  /// said.
  final bool Function() _filesAllowed = _always,

  /// Which shared space each row is in (ADR 0052, D15): a file attached to
  /// a task of a shared project goes in its space, its row and the file
  /// sealed with the space's key (D13); none: none is shared.
  final RowSpaces? spaces,
}) {
  this {
    _triggers = uploadTriggers.listen((_) => unawaited(uploadPending()));
  }

  /// The largest file attached: 100 MB, as the server takes (D3).
  static const maxBytes = 100 * 1024 * 1024;

  late final StreamSubscription<void> _triggers;
  StreamSubscription<void>? _remote;

  /// This device's changes, and those a sync brings while anyone listens.
  late final StreamController<void> _changes = StreamController.broadcast(
    onListen: () => _remote = _gateway.remoteChanges.listen(_changes.add),
    onCancel: () => _remote?.cancel(),
  );

  /// The downloads under way, by hash, so a file shown twice at once is
  /// downloaded once.
  final _downloads = <String, Future<Uint8List?>>{};

  /// Uploads what waits, one round at a time.
  late final _uploads = CoalescingRunner(
    _uploadAll,
    onError: (error, _) =>
        log('Uploading files failed', name: 'Attachments', error: error),
  );

  var _stopped = false;

  /// Fires when the attachments changed, here or on another device.
  Stream<void> get changes => _changes.stream;

  /// Every attachment, oldest first.
  Future<List<StoredAttachment>> all() async {
    await _sealing.refresh();
    final rows = await _gateway.rows()
      ..sort((a, b) => a.id.compareTo(b.id));
    return [
      for (final row in rows) StoredAttachment(row.id, row.sha256, _open(row)),
    ];
  }

  /// Attaches [file] to the task [taskId], or to its comment [commentId],
  /// and returns the attachment's ID: [id] and [addedAt] where given (an
  /// import's, ADR 0052, D17), else a new one and now. Throws an
  /// [ArgumentError] for an empty file or one over [maxBytes], and
  /// `KeysMissing` where this device can't seal on Serverpod's engine.
  Future<String> add(
    PickedAttachment file, {
    required String taskId,
    String? commentId,
    String? id,
    DateTime? addedAt,
  }) async {
    final bytes = file.bytes;
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw ArgumentError.value(bytes.length, 'bytes', 'is out of range');
    }
    final space = await spaces?.of('task', taskId);
    final rowId = id ?? generateUuidV7();
    final plain = sha256.convert(bytes).toString();
    final sealed = await _sealing.sealFile(bytes, id: rowId, space: space);
    final stored = sha256.convert(sealed).toString();
    await _files.write(plain, bytes);
    if (stored != plain) {
      await _files.write(stored, sealed);
    }
    if (space != null) {
      spaces!.place(rowId, space);
    }
    await _gateway.insert((
      id: rowId,
      sha256: stored,
      envelope: await _sealing.sealRow(
        encodeAttachment(
          AttachmentContent(
            taskId: taskId,
            commentId: commentId,
            name: file.name,
            mimeType: file.mimeType,
            byteSize: bytes.length,
            sha256: plain,
            addedAt: addedAt ?? clock.now(),
          ),
        ),
        id: rowId,
        space: space,
      ),
    ));
    await _files.markPending(stored);
    _changes.add(null);
    unawaited(uploadPending());
    return rowId;
  }

  /// Whether this device has [attachment]'s file, opened, so it shows
  /// without asking the server.
  Future<bool> isHere(StoredAttachment attachment) async =>
      switch (attachment.content) {
        final content? => await _files.read(content.sha256) != null,
        null => false,
      };

  /// Where this device keeps [attachment]'s file, opened, once it has it.
  String? pathOf(StoredAttachment attachment) => switch (attachment.content) {
    final content? => _files.pathOf(content.sha256),
    null => null,
  };

  /// [attachment]'s file, opened: as this device keeps it, else its sealed
  /// file (kept, or downloaded), checked against the row's hash, opened for
  /// its row and checked against the hash of what was sealed. Null when it
  /// can't be had now: it doesn't open, no connection, files held back on
  /// mobile data (but where the person [asked] for it), or not uploaded yet.
  Future<Uint8List?> fileOf(
    StoredAttachment attachment, {
    bool asked = false,
  }) async {
    final content = attachment.content;
    if (content == null || !isSha256(attachment.storedSha256)) {
      return null;
    }
    if (await _files.read(content.sha256) case final bytes?) {
      return bytes;
    }
    final stored = attachment.storedSha256;
    final sealed =
        await _files.read(stored) ??
        await (_downloads[stored] ??=
            _download(
              attachment.id,
              stored,
              asked: asked,
            ).whenComplete(() {
              // A block: the future removed is this one.
              _downloads.remove(stored);
            }));
    final opened = sealed == null
        ? null
        : _sealing.openFile(sealed, id: attachment.id);
    if (opened == null || sha256.convert(opened).toString() != content.sha256) {
      return null;
    }
    await _files.write(content.sha256, opened);
    return opened;
  }

  Future<Uint8List?> _download(
    String id,
    String hash, {
    required bool asked,
  }) async {
    if (!asked && !_filesAllowed()) {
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
      log('Downloading a file failed', name: 'Attachments', error: error);
      return null;
    }
  }

  /// Uploads the files that wait; what fails waits for the next time.
  Future<void> uploadPending() => _uploads.run();

  Future<void> _uploadAll() async {
    if (_stopped || !_filesAllowed()) {
      return;
    }
    final live = {for (final row in await _gateway.rows()) row.sha256};
    for (final hash in await _files.pendingUploads()) {
      try {
        if (!live.contains(hash) || await _upload(hash)) {
          // Uploaded, or no live row names it any more: owed no longer.
          await _files.clearPending(hash);
        }
      } on FileLimitReached catch (error) {
        // The others wouldn't fit either: the next round asks again.
        log('No room for more files', name: 'Attachments', error: error);
        return;
      } on Object catch (error) {
        // Without a connection the others fail too: next time.
        log('Uploading a file failed', name: 'Attachments', error: error);
        return;
      }
    }
  }

  /// Uploads the sealed file with [hash]; whether it no longer waits.
  Future<bool> _upload(String hash) async {
    final bytes = await _files.read(hash);
    if (bytes == null) {
      return true;
    }
    final description = await _server.startUpload(
      hash,
      bytes.length,
      encrypted: true,
    );
    if (description == null) {
      return true;
    }
    return await _server.upload(description, bytes) &&
        await _server.finishUpload(hash, encrypted: true);
  }

  /// How much room the person's files take on the server, and may take;
  /// null when that can't be asked now.
  Future<FileRoom?> room() async {
    try {
      return await _server.room();
    } on Exception catch (error) {
      log('Asking for the room failed', name: 'Attachments', error: error);
      return null;
    }
  }

  /// Deletes the attachments [ids]: their files go from the server once no
  /// row names them, and stop taking the person's room.
  Future<void> delete(Iterable<String> ids) async {
    final gone = ids.toSet();
    if (gone.isEmpty) {
      return;
    }
    final rows = await _gateway.rows();
    await _gateway.delete(gone);
    for (final row in rows) {
      if (gone.contains(row.id)) {
        // Its upload, if still waiting, is no longer owed.
        await _files.clearPending(row.sha256);
      }
    }
    _changes.add(null);
  }

  /// Copies the attachments of each task [taskIds] names, its comments'
  /// too, onto its copy and the comment's copy ([commentIds]): a task moved
  /// across spaces (ADR 0052, D18). Each file is sealed anew for its copy
  /// with the key of the copy's space, under a new ID at the time of its
  /// own; the attachments themselves go with their task. Throws
  /// [AttachmentFileMissing], nothing copied, where a file is neither on
  /// this device nor to be had now.
  Future<void> copyOnto(
    Map<String, String> taskIds,
    Map<String, String> commentIds,
  ) async {
    final copies = <(StoredAttachment, AttachmentContent, Uint8List)>[];
    for (final attachment in await all()) {
      final content = attachment.content;
      if (content == null || !taskIds.containsKey(content.taskId)) {
        continue;
      }
      final bytes = await fileOf(attachment, asked: true);
      if (bytes == null) {
        throw AttachmentFileMissing(attachment.id);
      }
      copies.add((attachment, content, bytes));
    }
    for (final (attachment, content, bytes) in copies) {
      await add(
        (name: content.name, mimeType: content.mimeType, bytes: bytes),
        taskId: taskIds[content.taskId]!,
        commentId: commentIds[content.commentId],
        id: sameTimeId(attachment.id),
        addedAt: content.addedAt,
      );
    }
  }

  /// Deletes the attachments of the tasks [taskIds], which are gone, with
  /// their comments'.
  Future<void> deleteOnTasks(Set<String> taskIds) async => await delete([
    for (final attachment in await all())
      if (taskIds.contains(attachment.content?.taskId)) attachment.id,
  ]);

  /// Deletes the attachments of the comments [commentIds], which are gone.
  Future<void> deleteOnComments(Set<String> commentIds) async => await delete([
    for (final attachment in await all())
      if (commentIds.contains(attachment.content?.commentId)) attachment.id,
  ]);

  /// Stops uploading and closes what it holds open; an upload under way
  /// finishes first.
  Future<void> dispose() async {
    await _triggers.cancel();
    _stopped = true;
    await _uploads.idle;
    await _changes.close();
  }

  AttachmentContent? _open(AttachmentRow row) =>
      switch (_sealing.openRow(row.envelope, id: row.id)) {
        final payload? => decodeAttachment(payload),
        null => null,
      };
}

bool _always() => true;
