import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_content/halkyone_content.dart' show FileCache;
import 'package:halkyone_core/halkyone_core.dart'
    show DocumentStorageException, SerialQueue, StoredDocument;
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';

/// Books read from the person's Jellyfin server (Halkyon's ADR 0048, D4,
/// D10): a book's file downloaded into the device's cache alone ([_cache],
/// by its SHA-256, which the system may clear; never uploaded, never
/// counted against the person's room), and per server and book the hash of
/// its file and the page reached, in [_kept] on the person's shelf.
class JellyfinBooks(
  final JellyfinRepository _jellyfin,
  final FileCache _cache,
  final StoredDocument _kept, {

  /// Whether the device is on a metered network now.
  final bool Function() metered = _never,
}) {
  /// How large a book may be before a metered network asks first (D10).
  static const askAbove = 20 * 1024 * 1024;

  static bool _never() => false;

  /// What [_kept] holds, read once.
  Map<String, _KeptBook>? _books;

  /// Writing [_kept] one change at a time.
  final _writes = SerialQueue();

  /// [book]'s file: from the cache where it is there, else downloaded and
  /// kept. On a metered network a book over [askAbove] (its size as the
  /// server says, else the download's) asks [askOnMobileData] first; null
  /// when the person declines. Throws a `JellyfinException` where the
  /// download fails.
  Future<Uint8List?> fileOf(
    JellyfinItem book, {
    required Future<bool> Function(int bytes) askOnMobileData,
    void Function(int received, int? total)? onProgress,
  }) async {
    if (await hashOf(book) case final hash?) {
      if (await _cache.read(hash) case final bytes?) {
        return bytes;
      }
    }
    final download = await _jellyfin.download(book.id);
    final total = book.size ?? download.length;
    if (metered() &&
        total != null &&
        total > askAbove &&
        !await askOnMobileData(total)) {
      // Nothing of it is read: the connection is let go.
      unawaited(download.bytes.listen(null).cancel());
      return null;
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in download.bytes) {
      builder.add(chunk);
      onProgress?.call(builder.length, total);
    }
    final bytes = builder.takeBytes();
    final hash = sha256.convert(bytes).toString();
    await _cache.write(hash, bytes);
    await _change(book, (kept) => kept.withHash(hash));
    return bytes;
  }

  /// The SHA-256 of [book]'s file, where this device downloaded it.
  Future<String?> hashOf(JellyfinItem book) async =>
      (await _read())[await _keyOf(book)]?.sha256;

  /// The page of [book] reached last on this device.
  Future<int?> pageOf(JellyfinItem book) async =>
      (await _read())[await _keyOf(book)]?.page;

  /// [book] was read up to [page].
  Future<void> reached(JellyfinItem book, int page) =>
      _change(book, (kept) => kept.readAt(page, clock.now().toUtc()));

  /// Those of [books] begun on this device, read beyond their first page,
  /// the last read first; one read before that was kept comes last.
  Future<List<JellyfinItem>> begun(List<JellyfinItem> books) async {
    final kept = await _read();
    final reads = <(JellyfinItem, DateTime)>[
      for (final book in books)
        if (kept[await _keyOf(book)]
            case _KeptBook(
              :final page?,
              :final read,
            )
            when page > 1)
          (book, read ?? DateTime.utc(0)),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return [for (final (book, _) in reads) book];
  }

  /// A book is kept by its server and its id there, so one server's book
  /// never stands for another's.
  Future<String> _keyOf(JellyfinItem book) async {
    await _jellyfin.open();
    return '${_jellyfin.account?.server.id ?? ''}/${book.id}';
  }

  Future<Map<String, _KeptBook>> _read() async {
    if (_books case final books?) {
      return books;
    }
    var books = <String, _KeptBook>{};
    try {
      if (await _kept.read() case final text?) {
        books = {
          for (final MapEntry(:key, :value)
              in (jsonDecode(text) as Map<String, Object?>).entries)
            if (value is Map<String, Object?>) key: _KeptBook.fromJson(value),
        };
      }
    } on DocumentStorageException catch (error) {
      log('Reading the books read failed', name: 'Jellyfin', error: error);
    } on FormatException catch (error) {
      log('The books read are unreadable', name: 'Jellyfin', error: error);
    }
    return _books ??= books;
  }

  Future<void> _change(
    JellyfinItem book,
    _KeptBook Function(_KeptBook kept) change,
  ) => _writes.run(() async {
    final books = await _read();
    final key = await _keyOf(book);
    books[key] = change(books[key] ?? const _KeptBook());
    await _kept.write(
      jsonEncode({
        for (final MapEntry(:key, :value) in books.entries) key: value.toJson(),
      }),
    );
  });
}

/// What the device keeps of a book: its file's hash once downloaded, the
/// page reached and when it was read last.
final class const _KeptBook({
  final String? sha256,
  final int? page,
  final DateTime? read,
}) {
  factory fromJson(Map<String, Object?> json) => _KeptBook(
    sha256: switch (json['sha256']) {
      final String hash when RegExp(r'^[0-9a-f]{64}$').hasMatch(hash) => hash,
      _ => null,
    },
    page: switch (json['page']) {
      final int page when page > 0 => page,
      _ => null,
    },
    read: switch (json['read']) {
      final String read => DateTime.tryParse(read)?.toUtc(),
      _ => null,
    },
  );

  _KeptBook withHash(String hash) =>
      _KeptBook(sha256: hash, page: page, read: read);

  _KeptBook readAt(int page, DateTime read) =>
      _KeptBook(sha256: sha256, page: page, read: read);

  Map<String, Object?> toJson() => {
    'sha256': ?sha256,
    'page': ?page,
    'read': ?read?.toIso8601String(),
  };
}
