import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:test/test.dart';

/// Requests and answers between the extension and Halkyon, sealed (Halkyon's
/// ADR 0082, D7).
void main() {
  final code = PairingCode.random();
  final other = PairingCode.random();
  const message = <String, Object?>{'ask': 'today', 'ü': '猫'};

  Future<SealedRequest> sealed() =>
      RequestSeal.seal(message, key: code.key, id: code.id);

  /// [bytes] with the one at [index] changed.
  Uint8List changed(Uint8List bytes, int index) =>
      Uint8List.fromList(bytes)..[index] ^= 1;

  test('a request opens with its key alone, naming its pairing in the open '
      'and saying when it was made', () async {
    final at = DateTime.utc(2026, 12, 20, 12);
    final request = await withClock(Clock.fixed(at), sealed);

    expect(RequestSeal.idOf(request.bytes), code.id);
    expect(
      utf8.decode(request.bytes, allowMalformed: true),
      isNot(contains('today')),
    );
    final opened = await RequestSeal.open(request.bytes, key: code.key);
    expect(opened?.message, message);
    expect(opened?.at, at);
    expect(opened?.nonce, request.nonce);
    expect(await RequestSeal.open(request.bytes, key: other.key), isNull);
  });

  test('a request changed anywhere, or cut short, opens no more', () async {
    final request = (await sealed()).bytes;
    for (final index in [0, 8, 32, request.length - 1]) {
      expect(
        await RequestSeal.open(changed(request, index), key: code.key),
        isNull,
        reason: 'byte $index',
      );
    }
    expect(RequestSeal.idOf(Uint8List(47)), isNull);
    expect(await RequestSeal.open(Uint8List(0), key: code.key), isNull);
    expect(await RequestSeal.open(Uint8List(48), key: code.key), isNull);
  });

  test('two requests asking the same are told apart', () async {
    expect((await sealed()).nonce, isNot((await sealed()).nonce));
  });

  test("an answer opens for its own request alone, and a request isn't "
      'taken for one', () async {
    final request = await sealed();
    final answer = await AnswerSeal.seal(
      message,
      key: code.key,
      request: request.nonce,
    );

    expect(
      await AnswerSeal.open(answer, key: code.key, request: request.nonce),
      message,
    );
    final later = await sealed();
    expect(
      await AnswerSeal.open(answer, key: code.key, request: later.nonce),
      isNull,
    );
    expect(
      await AnswerSeal.open(answer, key: other.key, request: request.nonce),
      isNull,
    );
    expect(
      await AnswerSeal.open(
        changed(answer, 30),
        key: code.key,
        request: request.nonce,
      ),
      isNull,
    );
    expect(
      await AnswerSeal.open(
        request.bytes.sublist(8),
        key: code.key,
        request: request.nonce,
      ),
      isNull,
    );
    expect(
      await AnswerSeal.open(
        Uint8List(0),
        key: code.key,
        request: request.nonce,
      ),
      isNull,
    );
  });
}
