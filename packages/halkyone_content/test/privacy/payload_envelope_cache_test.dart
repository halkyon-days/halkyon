import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:test/test.dart';

// A payload opened once is kept for the session (the developer's, 18 Nov
// 2026): a start opened every card's revisions twice, 7 s of the screen
// frozen for a library of 8,000 cards. Only what opened is kept, for the
// envelope exactly as it was, so nothing changed, moved or made up reads
// from it.

/// [SodiumContentCipher] counting what it is asked to open and check, one
/// by one or in batches.
class _Counting() extends SodiumContentCipher {
  int unseals = 0;
  int verifies = 0;
  final batches = <int>[];

  @override
  Future<List<Uint8List?>> unsealAll(
    List<({SealedPayload sealed, List<int> context})> items,
  ) {
    batches.add(items.length);
    return super.unsealAll(items);
  }

  @override
  Future<List<bool>> verifyAll(
    List<({List<int> message, List<int> signature})> items,
  ) {
    batches.add(items.length);
    return super.verifyAll(items);
  }

  @override
  Uint8List? unseal(SealedPayload sealed, {required List<int> context}) {
    unseals++;
    return super.unseal(sealed, context: context);
  }

  @override
  bool verify(List<int> message, List<int> signature, {Uint8List? by}) {
    verifies++;
    return super.verify(message, signature, by: by);
  }
}

void main() {
  late _Counting cipher;
  late PayloadEnvelope envelope;

  ByteData bytes(String text) =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));

  final plain = bytes('{"schemaVersion":1,"front":"猫"}');

  Opened open(Envelope sealed, {String id = 'r1', String bound = 'card:c1'}) =>
      envelope.open(sealed, table: 'card_revision', id: id, bound: bound);

  Envelope sealed({String id = 'r1', String bound = 'card:c1'}) =>
      envelope.seal(
        plain,
        keyId: 'person',
        table: 'card_revision',
        id: id,
        bound: bound,
      );

  /// [envelope] with its payload's last byte changed.
  Envelope tampered(Envelope envelope) {
    final payload = Uint8List.fromList(
      Uint8List.sublistView(envelope.payload),
    );
    payload[payload.length - 1] ^= 1;
    return (
      keyId: envelope.keyId,
      nonce: envelope.nonce,
      payload: ByteData.sublistView(payload),
    );
  }

  setUp(() async {
    cipher = _Counting();
    await cipher.unlock(await newAccountKeys());
    cipher.newKey('person');
    envelope = PayloadEnvelope(cipher, canSign: () => true);
  });

  tearDown(() => cipher.dispose());

  test('a sealed payload opens once, then reads as kept', () {
    final row = sealed();

    expect(open(row), Readable(plain));
    expect(open(row), Readable(plain));
    expect(cipher.unseals, 1);
  });

  test('a signed readable payload is checked once, then trusted as kept', () {
    final row = envelope.seal(
      plain,
      keyId: null,
      table: 'card_revision',
      id: 'r1',
      bound: 'card:c1',
    );

    expect(open(row), Readable(plain));
    expect(open(row), Readable(plain));
    expect(cipher.verifies, 1);
  });

  test('a payload changed since is opened anew, and refused', () {
    final row = sealed();
    expect(open(row), Readable(plain));

    expect(open(tampered(row)), const Locked());
    expect(cipher.unseals, 2);

    final readable = envelope.seal(
      plain,
      keyId: null,
      table: 'card_revision',
      id: 'r2',
      bound: 'card:c1',
    );
    expect(open(readable, id: 'r2'), Readable(plain));
    expect(
      open(tampered(readable), id: 'r2'),
      Readable(tampered(readable).payload, trusted: false),
    );
  });

  test('nor is one moved to another row, or pointed at another item', () {
    final row = sealed();
    expect(open(row), Readable(plain));

    expect(open(row, id: 'r2'), const Locked());
    expect(open(row, bound: 'card:c2'), const Locked());
  });

  test('what did not open is asked again, as its key may come', () {
    final row = sealed();
    final elsewhere = _Counting();
    addTearDown(elsewhere.dispose);
    final other = PayloadEnvelope(elsewhere);
    expect(
      other.open(row, table: 'card_revision', id: 'r1', bound: 'card:c1'),
      const Locked(),
    );
    expect(
      other.open(row, table: 'card_revision', id: 'r1', bound: 'card:c1'),
      const Locked(),
    );
    expect(elsewhere.unseals, 2);
  });

  test('a newer payload of the row takes the place of the one kept', () {
    final first = sealed();
    final second = sealed();
    expect(open(first), Readable(plain));
    expect(open(second), Readable(plain));
    expect(open(second), Readable(plain));

    expect(cipher.unseals, 2);
    expect(open(first), Readable(plain));
    expect(cipher.unseals, 3, reason: 'one kept per row');
  });

  group('many at once', () {
    Envelope readable(String id) => envelope.seal(
      plain,
      keyId: null,
      table: 'card_revision',
      id: id,
      bound: 'card:c1',
    );

    EnvelopeAt at(Envelope envelope, String id) => (
      envelope: envelope,
      table: 'card_revision',
      id: id,
      column: 'payload',
      bound: 'card:c1',
    );

    test('each opens as open opens it, in order', () async {
      final rows = [
        at(sealed(), 'r1'),
        at(readable('r2'), 'r2'),
        at(tampered(sealed(id: 'r3')), 'r3'),
        at(tampered(readable('r4')), 'r4'),
        at(sealed(id: 'r5'), 'r6'),
        at((keyId: null, nonce: null, payload: plain), 'r7'),
        at((keyId: 'person', nonce: null, payload: plain), 'r8'),
        at((keyId: null, nonce: null, payload: ByteData(0)), 'r9'),
      ];
      final alone = PayloadEnvelope(cipher);
      final expected = [
        for (final row in rows)
          alone.open(
            row.envelope,
            table: row.table,
            id: row.id,
            column: row.column,
            bound: row.bound,
          ),
      ];

      expect(await envelope.openAll(rows), expected);
      expect(expected, [
        Readable(plain),
        Readable(plain),
        const Locked(),
        Readable(tampered(readable('r4')).payload, trusted: false),
        const Locked(),
        Readable(plain, trusted: false),
        const Locked(),
        Readable(ByteData(0)),
      ]);
    });

    test('opens only what is not kept, in one batch for each kind, and '
        'keeps what opened', () async {
      final kept = sealed();
      expect(open(kept), Readable(plain));
      cipher.unseals = 0;

      await envelope.openAll([
        at(kept, 'r1'),
        at(sealed(id: 'r2'), 'r2'),
        at(sealed(id: 'r3'), 'r3'),
        at(readable('r4'), 'r4'),
      ]);

      expect(cipher.batches, [2, 1]);
      cipher.batches.clear();
      final again = await envelope.openAll([at(kept, 'r1')]);
      expect(again, [Readable(plain)]);
      expect(cipher.batches, isEmpty);
    });

    test('nothing to open asks nothing', () async {
      expect(await envelope.openAll(const []), isEmpty);
      expect(cipher.batches, isEmpty);
    });
  });
}
