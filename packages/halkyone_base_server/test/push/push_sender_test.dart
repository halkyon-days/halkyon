import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:test/test.dart';

/// The sender posts to the address checked, never to the name again
/// (Halkyon's ADR 0054, D10), checking the certificate for the URL's host,
/// following no redirect, and giving up in time.
void main() {
  late HttpServer server;
  late SecurityContext trusting;
  late String cert;
  late String key;
  final requests = <HttpRequest>[];
  final bodies = <List<int>>[];
  late Future<void> Function(HttpRequest request) answer;

  // A certificate for push.test made for this run alone, which the tests'
  // distributor serves on the loopback and the sender trusts there. Made
  // anew each run, as macOS refuses a TLS server's certificate valid for
  // more than 825 days or not marked for server authentication, even one a
  // test trusts itself: a committed one would stop working once it lapsed.
  setUpAll(() async {
    final folder = await Directory.systemTemp.createTemp('push_tls');
    addTearDown(() => folder.delete(recursive: true));
    cert = '${folder.path}/cert.pem';
    key = '${folder.path}/key.pem';
    final made = await Process.run('openssl', [
      'req', '-x509', '-nodes', '-days', '2', //
      '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1',
      '-keyout', key, '-out', cert, '-subj', '/CN=push.test',
      '-addext', 'subjectAltName=DNS:push.test',
      '-addext', 'extendedKeyUsage=serverAuth',
      '-addext', 'basicConstraints=critical,CA:FALSE',
    ]);
    if (made.exitCode != 0) {
      throw StateError('openssl made no certificate: ${made.stderr}');
    }
  });

  setUp(() async {
    final tls = SecurityContext()
      ..useCertificateChain(cert)
      ..usePrivateKey(key);
    trusting = SecurityContext()..setTrustedCertificates(cert);
    server = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, tls);
    requests.clear();
    bodies.clear();
    answer = (request) async {
      request.response.statusCode = 201;
      await request.response.close();
    };
    server.listen((request) async {
      requests.add(request);
      bodies.add(await request.fold<List<int>>([], (a, b) => a..addAll(b)));
      await answer(request);
    });
  });
  tearDown(() => server.close(force: true));

  HttpPushSender sender({Duration timeout = const Duration(seconds: 5)}) =>
      HttpPushSender(timeout: timeout, context: trusting);

  Uri at(String host) => Uri.parse('https://$host:${server.port}/up1?x=1');

  test('posts to the address checked, whatever the name resolves to, with '
      'its headers and body', () async {
    final status = await sender().post(
      at('push.test'),
      at: InternetAddress.loopbackIPv4,
      headers: {'TTL': '60', 'Content-Encoding': 'aes128gcm'},
      body: Uint8List.fromList([1, 2, 3]),
    );

    expect(status, 201);
    final [request] = requests;
    expect(request.method, 'POST');
    expect(request.uri.toString(), '/up1?x=1');
    expect(request.headers.value('host'), 'push.test:${server.port}');
    expect(request.headers.value('ttl'), '60');
    expect(request.headers.value('content-encoding'), 'aes128gcm');
    expect(bodies.single, [1, 2, 3]);
  });

  test("a certificate not for the URL's host is refused", () async {
    await expectLater(
      sender().post(
        at('other.test'),
        at: InternetAddress.loopbackIPv4,
        headers: const {},
        body: Uint8List(1),
      ),
      throwsA(isA<HandshakeException>()),
    );
    expect(requests, isEmpty);
  });

  test('a redirect is answered, not followed', () async {
    answer = (request) async {
      if (request.uri.path == '/up1') {
        request.response
          ..statusCode = 307
          ..headers.set('Location', '/elsewhere');
      }
      await request.response.close();
    };

    final status = await sender().post(
      at('push.test'),
      at: InternetAddress.loopbackIPv4,
      headers: const {},
      body: Uint8List(1),
    );

    expect(status, 307);
    expect([for (final r in requests) r.uri.path], ['/up1']);
  });

  test('gives up on a distributor that never answers', () async {
    final never = Completer<void>();
    answer = (request) => never.future;
    final watch = Stopwatch()..start();

    await expectLater(
      sender(timeout: const Duration(milliseconds: 300)).post(
        at('push.test'),
        at: InternetAddress.loopbackIPv4,
        headers: const {},
        body: Uint8List(1),
      ),
      throwsA(isA<TimeoutException>()),
    );

    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
    never.complete();
  });
}
