import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/serverpod_explore_gateway.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const publicId = '01a0fc5b-0168-775a-aca8-9a36cdb471a4';

/// Release 2 of [publicId]: [count] JSON files, `cards/0000.json` on.
List<protocol.ReleaseItem> items(int count) => [
  for (var index = 0; index < count; index++)
    protocol.ReleaseItem(
      path: 'cards/${index.toString().padLeft(4, '0')}.json',
      json: jsonEncode({'id': 'card-$index'}),
    ),
];

void main() {
  /// What the instance was asked, by method and arguments, in order.
  late List<(String, Map<String, Object?>)> asked;

  ServerpodExploreGateway gateway(
    Future<http.Response> Function(String method, Map<String, Object?> args)
    answer,
  ) {
    asked = [];
    final client = protocol.Client(
      'https://learn.example.org/',
      httpClientOverride: MockClient((request) {
        final method = request.url.pathSegments.last;
        final args = jsonDecode(request.body) as Map<String, Object?>;
        asked.add((method, args));
        return answer(method, args);
      }),
    );
    addTearDown(client.close);
    return ServerpodExploreGateway(client);
  }

  http.Response ok(Object answer) =>
      http.Response(protocol.SerializationManager.encode(answer), 200);

  /// The parts of a release of [total] files, [size] to a part.
  http.Response partOf(Map<String, Object?> args, int total, int size) {
    final offset = args['offset']! as int;
    return ok(
      protocol.ReleasePart(
        publicId: protocol.UuidValue.withValidation(publicId),
        version: 2,
        total: total,
        items: items(total).skip(offset).take(size).toList(),
        files: ['a' * 64],
      ),
    );
  }

  test('a release comes in parts, each from where the last ended and of '
      'the version the first named, saying how far it has come', () async {
    final fetched = <(int, int)>[];
    final release = await gateway(
      (method, args) async => partOf(args, 1200, 500),
    ).release(publicId, onFetched: (done, total) => fetched.add((done, total)));

    expect(release.version, 2);
    expect(release.items, hasLength(1200));
    expect(release.items['cards/1199.json'], {'id': 'card-1199'});
    expect(release.files, ['a' * 64]);
    expect([for (final (_, args) in asked) args['offset']], [0, 500, 1000]);
    expect([for (final (_, args) in asked) args['version']], [null, 2, 2]);
    expect(fetched, [(500, 1200), (1000, 1200), (1200, 1200)]);
  });

  test('a part whose connection drops is asked for again, alone', () async {
    var drops = 1;
    final release = await gateway((method, args) async {
      if (args['offset'] == 500 && drops-- > 0) {
        throw const SocketException('Connection reset by peer');
      }
      return partOf(args, 900, 500);
    }).release(publicId);

    expect(release.items, hasLength(900));
    expect([for (final (_, args) in asked) args['offset']], [0, 500, 500]);
  });

  test('an instance from before parts gives the release whole', () async {
    final release = await gateway(
      (method, args) async => switch (method) {
        'releasePart' => http.Response('Method not found in endpoint', 400),
        _ => ok(
          protocol.ReleaseContent(
            publicId: protocol.UuidValue.withValidation(publicId),
            version: 1,
            items: items(3),
            files: const [],
          ),
        ),
      },
    ).release(publicId);

    expect(release.version, 1);
    expect(release.items, hasLength(3));
    expect(
      [for (final (method, _) in asked) method],
      [
        'releasePart',
        'release',
      ],
    );
  });

  test('says whether the instance could not be reached or answered with an '
      'error', () async {
    await expectLater(
      gateway(
        (method, args) async => throw const SocketException('No route'),
      ).release(publicId),
      throwsA(isA<InstanceUnreachable>()),
    );
    await expectLater(
      gateway(
        (method, args) async => http.Response('Internal server error', 500),
      ).release(publicId),
      throwsA(isA<InstanceFailed>()),
    );
  });
}
