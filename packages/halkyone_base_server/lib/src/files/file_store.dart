import 'dart:io';
import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

/// A stored file: the space it was uploaded into and its SHA-256.
typedef StoredFileRef = ({UuidValue space, String sha256});

/// The file the synced row [rowId] names, where the caller of [session] may
/// read that row (it is live, and in a space they are a member of); null
/// otherwise, alike for every reason.
typedef FileOfRow = Future<StoredFileRef?> Function(
  Session session,
  UuidValue rowId,
);

/// Which of [hashes] (every one, where null) the live rows of [space] name.
typedef LiveHashes = Future<Set<String>> Function(
  Session session,
  UuidValue space,
  Set<String>? hashes,
);

/// Whether a file stored complete, [bytes], is kept: [encrypted] where the
/// caller said it is sealed, which the module checked by its header
/// already.
typedef AcceptsFile = bool Function(ByteData bytes, {required bool encrypted});

/// People's files, as a host keeps them (Halkyon's ADR 0043): in the
/// server's private storage, by the uploader's space and the file's
/// SHA-256, so a file added twice is stored once. The module knows no
/// synced table: the host says which of its rows name a file ([fileOfRow],
/// [liveHashes]) and what it keeps ([accepts]). A host without one offers
/// no files.
final class FileStore {
  const FileStore({
    required this.fileOfRow,
    required this.liveHashes,
    this.maxBytes = defaultMaxBytes,
    this.accepts = acceptsAny,
  });

  /// The largest file a host takes unless it says less: 100 MB (Learn's PDFs,
  /// since 2026-11-09; Todo's attachments, ADR 0043, D3).
  static const defaultMaxBytes = 100 * 1024 * 1024;

  /// The most an operator may let a file be (Halkyon's ADR 0048's
  /// amendment of 23 Nov 2026): 500 MB, while files live in PostgreSQL,
  /// one value at most 1 GB, and are held whole in memory as they come and
  /// go, on the server and on a phone sealing one; until ADR 0058 moves
  /// them out.
  static const ceilingBytes = 500 * 1024 * 1024;

  /// The largest file the operator lets the host keep, `FILE_MAX_MB` in
  /// [environment] (the server's own without): [defaultMaxBytes] where
  /// unset or empty. Throws a [StateError] above [ceilingBytes] and for
  /// what is no whole number of megabytes above 0, so a server set wrongly
  /// doesn't start.
  static int maxBytesFromEnvironment([Map<String, String>? environment]) {
    final value = (environment ?? Platform.environment)['FILE_MAX_MB'] ?? '';
    if (value.trim().isEmpty) {
      return defaultMaxBytes;
    }
    final megabytes = int.tryParse(value.trim());
    if (megabytes == null || megabytes <= 0) {
      throw StateError('FILE_MAX_MB: "$value" is no size in megabytes');
    }
    final bytes = megabytes * 1024 * 1024;
    if (bytes > ceilingBytes) {
      throw StateError(
        'FILE_MAX_MB: $megabytes MB is more than ${ceilingBytes ~/ 1024 ~/ 1024} '
        'MB, the most while files live in the database (ADR 0058)',
      );
    }
    return bytes;
  }

  /// What sealing adds to a file at most (ADR 0019): its key's ID, the
  /// nonce, the signature and the cipher's tag, with room to spare.
  static const encryptionOverhead = 4 * 1024;

  /// The file a row names, for downloads.
  final FileOfRow fileOfRow;

  /// The hashes a space's live rows name, for the room counted and the
  /// pruning.
  final LiveHashes liveHashes;

  /// The largest file taken, before sealing.
  final int maxBytes;

  /// Whether a file stored complete is kept.
  final AcceptsFile accepts;

  /// Every file the size and hash allow.
  static bool acceptsAny(ByteData bytes, {required bool encrypted}) => true;

  /// Sealed files alone (Todo's, whose every row is sealed).
  static bool acceptsSealedOnly(ByteData bytes, {required bool encrypted}) =>
      encrypted;
}

/// Where the file with [sha256] of the space [space] is stored.
String storedFilePath(UuidValue space, String sha256) =>
    '$storedFilePathPrefix${space.uuid}/$sha256';

/// The start of every stored file's path; a space's files are below
/// `<prefix><space>/`.
const storedFilePathPrefix = 'spaces/';

/// The storage of every person's files.
const fileStorage = 'private';
