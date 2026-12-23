import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/loopback_host.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';

/// Where an editor reaches the app (ADR 0082, D7), over real sockets.
void main() {
  late HttpLoopbackHost host;
  late List<Uint8List> asked;

  setUp(() async {
    asked = [];
    // whichever port is free
    host = HttpLoopbackHost(ports: [0]);
    addTearDown(host.close);
    expect(
      await host.open((request) async {
        asked.add(request);
        return request.first == 0 ? null : Uint8List.fromList([7, 8]);
      }),
      isTrue,
    );
  });

  Future<({int status, List<int> body})> send(
    List<int> body, {
    String method = 'POST',
    String path = practiceLinkPath,
    String? origin,
  }) async {
    final client = HttpClient();
    try {
      final request = await client.open(method, '127.0.0.1', host.port!, path);
      if (origin != null) {
        request.headers.set('origin', origin);
      }
      request.add(body);
      final response = await request.close();
      return (
        status: response.statusCode,
        body: [for (final chunk in await response.toList()) ...chunk],
      );
    } finally {
      client.close(force: true);
    }
  }

  test('hands a request on and sends its answer', () async {
    final answer = await send([1, 2, 3]);
    expect(answer.status, HttpStatus.ok);
    expect(answer.body, [7, 8]);
    expect(asked.single, [1, 2, 3]);
  });

  test('one that gets no answer is forbidden, saying nothing', () async {
    final answer = await send([0]);
    expect(answer.status, HttpStatus.forbidden);
    expect(answer.body, isEmpty);
  });

  test("another path, another method and a web page's are never handed "
      'on', () async {
    for (final answer in [
      await send([1], path: '/'),
      await send([1], method: 'PUT'),
      await send([1], origin: 'https://example.org'),
    ]) {
      expect(answer.status, HttpStatus.notFound);
    }
    expect(asked, isEmpty);
  });

  test('one far too large is refused', () async {
    expect(
      (await send(Uint8List(300 * 1024))).status,
      HttpStatus.requestEntityTooLarge,
    );
    expect(asked, isEmpty);
  });

  test('a port taken, it takes the next; with none left it says so; closed, '
      'it is gone', () async {
    final taken = host.port!;
    final second = HttpLoopbackHost(ports: [taken, 0]);
    addTearDown(second.close);
    expect(await second.open((_) async => null), isTrue);
    expect(second.port, isNot(taken));

    final none = HttpLoopbackHost(ports: [taken]);
    expect(await none.open((_) async => null), isFalse);
    expect(none.port, isNull);

    await host.close();
    expect(await none.open((_) async => null), isTrue);
    await none.close();
  });
}
