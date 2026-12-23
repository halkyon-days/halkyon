import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_enhydra_server/src/library/library_files.dart';
import 'package:halkyone_enhydra_server/src/library/library_manifest.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  late Directory folder;
  late LibraryContents contents;
  late LibraryFileAccess access;
  late RelicServer server;
  late HttpClient http;
  late String served;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('library');
    File('${folder.path}/audio/rain.mp3')
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.generate(1000, (i) => i % 256));
    File('${folder.path}/secret.txt').writeAsStringSync('not served');
    File('${folder.path}/$libraryManifestName').writeAsStringSync('''
items:
  - id: rain
    title: Rain
    category: sound
    language: en
    licence: CC0 1.0
    credit: Sample Recordist
    audio:
      - file: audio/rain.mp3
        duration: 60
''');
    contents = readLibrary(folder);
    served = contents.items.single.audio.single.file;
    access = LibraryFileAccess();
    server =
        await (RelicApp()..get(
              '/library/**',
              (request) => serveLibraryFile(
                request,
                contents: contents,
                access: access,
              ),
            ))
            .serve(port: 0);
    http = HttpClient();
  });

  tearDown(() async {
    http.close(force: true);
    await server.close();
    folder.deleteSync(recursive: true);
  });

  /// Asks for [path] on the test server, with [headers].
  Future<HttpClientResponse> get(
    String path, {
    Map<String, String> headers = const {},
  }) async {
    final request = await http.getUrl(
      Uri.parse('http://localhost:${server.port}$path'),
    );
    headers.forEach(request.headers.set);
    return await request.close();
  }

  String token() => access.issue(clock.now()).token;

  test('serves a file to whoever holds an access the server signed, by '
      'ranges as players ask (ADR 0038, D16)', () async {
    final whole = await get('/library/$served?access=${token()}');
    expect(whole.statusCode, HttpStatus.ok);
    expect(whole.headers.value(HttpHeaders.acceptRangesHeader), 'bytes');
    expect(whole.headers.contentType?.mimeType, 'audio/mpeg');
    expect((await whole.toList()).expand((chunk) => chunk), hasLength(1000));

    final part = await get(
      '/library/$served?access=${token()}',
      headers: {HttpHeaders.rangeHeader: 'bytes=10-19'},
    );
    expect(part.statusCode, HttpStatus.partialContent);
    expect(
      part.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 10-19/1000',
    );
    expect((await part.toList()).expand((chunk) => chunk), [
      for (var i = 10; i < 20; i++) i,
    ]);
  });

  test('refuses a request without an access, with one not signed by this '
      'server, and with one expired', () async {
    final none = await get('/library/$served');
    expect(none.statusCode, HttpStatus.unauthorized);
    await none.drain<void>();

    final forged = LibraryFileAccess().issue(clock.now()).token;
    final foreign = await get('/library/$served?access=$forged');
    expect(foreign.statusCode, HttpStatus.forbidden);
    await foreign.drain<void>();

    final (:token, :until) = access.issue(clock.now());
    final altered = token.replaceFirst(
      RegExp(r'^\d+'),
      '${until.add(const Duration(days: 30)).millisecondsSinceEpoch ~/ 1000}',
    );
    final lengthened = await get('/library/$served?access=$altered');
    expect(lengthened.statusCode, HttpStatus.forbidden);
    await lengthened.drain<void>();

    final old = access
        .issue(clock.now().subtract(LibraryFileAccess.lifetime * 2))
        .token;
    final expired = await get('/library/$served?access=$old');
    expect(expired.statusCode, HttpStatus.forbidden);
    await expired.drain<void>();
  });

  test('an access names nobody: everyone given one within the same hour '
      'gets the same', () {
    final hour = DateTime.utc(2026, 11, 3, 14);
    final early = access.issue(hour.add(const Duration(minutes: 1)));
    final late = access.issue(hour.add(const Duration(minutes: 59)));
    expect(late.token, early.token);
    expect(early.until, hour.add(LibraryFileAccess.lifetime));
    expect(
      access.issue(hour.add(const Duration(minutes: 61))).token,
      isNot(early.token),
    );
  });

  test('serves only the files the manifest names, by their served names: '
      'a path of the folder, or one out of it, is no such name', () async {
    for (final path in [
      '/library/secret.txt',
      '/library/audio/rain.mp3',
      '/library/..%2Fsecret.txt',
      '/library/%2E%2E/%2E%2E/etc/passwd',
      '/library/${served.replaceFirst('.mp3', '.txt')}',
    ]) {
      final response = await get('$path?access=${token()}');
      expect(response.statusCode, HttpStatus.notFound, reason: path);
      expect(
        utf8.decode((await response.toList()).expand((c) => c).toList()),
        isNot(contains('not served')),
        reason: path,
      );
    }
  });
}
