import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:halkyone_content/src/privacy/content_cipher.dart';

/// A synced row's envelope (ADR 0002): its key's ID and nonce, null while
/// readable, and its payload.
typedef Envelope = ({String? keyId, ByteData? nonce, ByteData payload});

/// An [Envelope] with where it is stored and what it belongs to, as
/// `PayloadEnvelope.open` takes them: one of many opened at once.
typedef EnvelopeAt = ({
  Envelope envelope,
  String table,
  String id,
  String column,
  String bound,
});

/// What a row's payload is once opened (ADR 0019).
sealed class const Opened() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The payload as the codecs read it: readable, or opened with its key. A
/// blank one is a row being deleted (ADR 0002, rule 2), whatever its key.
/// [trusted] unless it is readable without the account's signature: a row
/// the instance could have made up, or one a device without the account's
/// keys wrote (ADR 0019, the reading of 22 Oct).
final class const Readable(
  final ByteData payload, {
  final bool trusted = true,
}) extends Opened {
  @override
  List<Object?> get props => [Uint8List.sublistView(payload), trusted];
}

/// A payload whose key isn't open on this device, or that doesn't open
/// with it (changed, or moved from another row): never read, never shown
/// half-read.
final class const Locked() extends Opened;

/// Seals and opens every synced payload (ADR 0019), the one place the
/// gateways go through: a payload is sealed for its table, row and column,
/// and for the row it belongs to where that decides its key (`bound`: a
/// revision's card, note or step, an answer's step, a path's or PDF's
/// studyset), so the instance can neither move it to another row nor point
/// it at another item unnoticed (the final reading of 22 Oct).
///
/// A readable payload a device holding the account's keys writes carries the
/// account's signature (64 bytes) in place of a nonce, over the same: a
/// device can tell it from one the instance made up or re-pointed, and
/// trusts the latter nowhere privacy holds (the reading of 22 Oct).
class PayloadEnvelope(
  final ContentCipher _cipher, {

  /// Whether this device can sign: it holds the account's keys.
  final bool Function()? canSign,
}) {
  /// What opened, by the row and what it belongs to, with the envelope it
  /// opened from (the developer's, 18 Nov 2026): a start opened every card's
  /// revisions twice, 7 s of a frozen screen for 8,000 cards. One per row,
  /// the last opened; only payloads sealed or signed, which cost a check.
  final _opened = <String, ({Envelope envelope, Opened opened})>{};

  /// [plain] as the row keeps it: sealed with the key [keyId], readable
  /// without one, and then signed where this device can; for its [table],
  /// row [id], [column] and the row it is [bound] to (empty for none). A
  /// blank payload stays blank. Throws a [StateError] for a key not open on
  /// this device.
  Envelope seal(
    ByteData plain, {
    required String? keyId,
    required String table,
    required String id,
    String column = 'payload',
    String bound = '',
  }) {
    if (plain.lengthInBytes == 0) {
      return (keyId: keyId, nonce: null, payload: plain);
    }
    if (keyId == null) {
      final signs = canSign?.call() ?? false;
      return (
        keyId: null,
        nonce: signs
            ? ByteData.sublistView(
                _cipher.sign(
                  _readableMessage(table, id, column, bound, plain),
                ),
              )
            : null,
        payload: plain,
      );
    }
    final sealed = _cipher.seal(
      Uint8List.sublistView(plain),
      keyId: keyId,
      context: _context(table, id, column, bound),
    );
    return (
      keyId: keyId,
      nonce: ByteData.sublistView(sealed.nonce),
      payload: ByteData.sublistView(sealed.payload),
    );
  }

  /// [envelope]'s payload opened: as it is while readable or blank, opened
  /// with its key, or [Locked]; one sealed or signed for another row, or
  /// [bound] to another, doesn't open or isn't trusted.
  Opened open(
    Envelope envelope, {
    required String table,
    required String id,
    String column = 'payload',
    String bound = '',
  }) {
    final (:keyId, :nonce, :payload) = envelope;
    if (payload.lengthInBytes == 0 || nonce == null) {
      return _openNow(envelope, table, id, column, bound);
    }
    // Kept for this row only where the envelope is the same to the byte:
    // one changed, moved or made up since is checked as it is.
    final row = '$table|$id|$column|$bound';
    if (_opened[row] case (envelope: final kept, :final opened)
        when _same(kept, envelope)) {
      return opened;
    }
    final opened = _openNow(envelope, table, id, column, bound);
    // Not what didn't open: its key may yet come.
    if (opened is Readable) {
      _opened[row] = (envelope: envelope, opened: opened);
    }
    return opened;
  }

  /// Each of [rows] opened as [open] opens it, in order: what isn't kept
  /// yet opened at once, off this isolate where there is another (the
  /// developer's, 18 Nov 2026: a library's rows opened one by one froze the
  /// screen for seconds).
  Future<List<Opened>> openAll(List<EnvelopeAt> rows) async {
    final opened = List<Opened?>.filled(rows.length, null);
    final toUnseal = <int>[];
    final toVerify = <int>[];
    for (final (index, row) in rows.indexed) {
      final (:keyId, :nonce, :payload) = row.envelope;
      if (payload.lengthInBytes == 0 || nonce == null) {
        opened[index] = _openNow(
          row.envelope,
          row.table,
          row.id,
          row.column,
          row.bound,
        );
      } else if (_opened[_rowOf(row)]
          case (
            envelope: final kept,
            opened: final keptOpened,
          )
          when _same(kept, row.envelope)) {
        opened[index] = keptOpened;
      } else {
        (keyId == null ? toVerify : toUnseal).add(index);
      }
    }
    if (toUnseal.isNotEmpty) {
      final plain = await _cipher.unsealAll([
        for (final index in toUnseal)
          (
            sealed: SealedPayload(
              keyId: rows[index].envelope.keyId!,
              nonce: Uint8List.sublistView(rows[index].envelope.nonce!),
              payload: Uint8List.sublistView(rows[index].envelope.payload),
            ),
            context: _context(
              rows[index].table,
              rows[index].id,
              rows[index].column,
              rows[index].bound,
            ),
          ),
      ]);
      for (final (at, index) in toUnseal.indexed) {
        opened[index] = switch (plain[at]) {
          final bytes? => _keep(
            rows[index],
            Readable(ByteData.sublistView(bytes)),
          ),
          null => const Locked(),
        };
      }
    }
    if (toVerify.isNotEmpty) {
      final genuine = await _cipher.verifyAll([
        for (final index in toVerify)
          (
            message: _readableMessage(
              rows[index].table,
              rows[index].id,
              rows[index].column,
              rows[index].bound,
              rows[index].envelope.payload,
            ),
            signature: Uint8List.sublistView(rows[index].envelope.nonce!),
          ),
      ]);
      for (final (at, index) in toVerify.indexed) {
        final payload = rows[index].envelope.payload;
        opened[index] = genuine[at]
            ? _keep(rows[index], Readable(payload))
            : Readable(payload, trusted: false);
      }
    }
    return [for (final each in opened) each!];
  }

  /// [opened], kept for [row]'s envelope.
  Opened _keep(EnvelopeAt row, Readable opened) {
    _opened[_rowOf(row)] = (envelope: row.envelope, opened: opened);
    return opened;
  }

  static String _rowOf(EnvelopeAt row) =>
      '${row.table}|${row.id}|${row.column}|${row.bound}';

  Opened _openNow(
    Envelope envelope,
    String table,
    String id,
    String column,
    String bound,
  ) {
    final (:keyId, :nonce, :payload) = envelope;
    if (payload.lengthInBytes == 0) {
      return Readable(payload);
    }
    if (keyId == null) {
      return Readable(
        payload,
        trusted:
            nonce != null &&
            _cipher.verify(
              _readableMessage(table, id, column, bound, payload),
              Uint8List.sublistView(nonce),
            ),
      );
    }
    if (nonce == null) {
      return const Locked();
    }
    final plain = _cipher.unseal(
      SealedPayload(
        keyId: keyId,
        nonce: Uint8List.sublistView(nonce),
        payload: Uint8List.sublistView(payload),
      ),
      context: _context(table, id, column, bound),
    );
    return plain == null
        ? const Locked()
        : Readable(ByteData.sublistView(plain));
  }

  /// Whether [a] and [b] are the same envelope, to the byte.
  static bool _same(Envelope a, Envelope b) =>
      a.keyId == b.keyId &&
      _bytes(a.nonce, b.nonce) &&
      _bytes(a.payload, b.payload);

  static bool _bytes(ByteData? a, ByteData? b) {
    if (a == null || b == null) {
      return a == b;
    }
    if (identical(a, b)) {
      return true;
    }
    final length = a.lengthInBytes;
    if (length != b.lengthInBytes) {
      return false;
    }
    final x = Uint8List.sublistView(a);
    final y = Uint8List.sublistView(b);
    for (var i = 0; i < length; i++) {
      if (x[i] != y[i]) {
        return false;
      }
    }
    return true;
  }

  /// What binds a payload to where it is stored and what it belongs to; its
  /// format's version first (2 since the final reading of 22 Oct, which
  /// added `bound`; nothing sealed before was released).
  static List<int> _context(
    String table,
    String id,
    String column,
    String bound,
  ) => utf8.encode('v2|$table|$id|$column|$bound');

  /// What a readable payload's signature is over: that it is readable, where
  /// it is stored, what it belongs to, and what it says.
  static List<int> _readableMessage(
    String table,
    String id,
    String column,
    String bound,
    ByteData payload,
  ) => [
    ...utf8.encode('readable|v2|$table|$id|$column|$bound|'),
    ...Uint8List.sublistView(payload),
  ];
}
