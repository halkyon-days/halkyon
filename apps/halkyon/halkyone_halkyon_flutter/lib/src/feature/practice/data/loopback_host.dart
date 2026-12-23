import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';

/// Whether editors can be paired here: on the desktop (ADR 0082, D9).
bool get practisesInEditors => switch (defaultTargetPlatform) {
  TargetPlatform.linux ||
  TargetPlatform.macOS ||
  TargetPlatform.windows => true,
  _ => false,
};

/// What answers a request's bytes; null for one that gets no answer.
typedef AnswerRequest = Future<Uint8List?> Function(Uint8List request);

/// Where an editor on this machine reaches the app (ADR 0082, D7).
abstract interface class LoopbackHost() {
  /// Listens, each request answered by [answer]: false where it can't.
  Future<bool> open(AnswerRequest answer);

  /// Listens no more.
  Future<void> close();
}

/// [LoopbackHost] over HTTP on 127.0.0.1 alone, on the first port free of
/// [_ports]. A request that isn't the extension's (another method or path,
/// a web page's) learns only that nothing is there.
class HttpLoopbackHost({final List<int> _ports = practiceLinkPorts})
    implements LoopbackHost {
  HttpServer? _server;

  /// The port it listens on; null while it doesn't.
  int? get port => _server?.port;

  @override
  Future<bool> open(AnswerRequest answer) async {
    await close();
    for (final port in _ports) {
      try {
        final server = await HttpServer.bind(
          InternetAddress.loopbackIPv4,
          port,
        );
        server.listen((request) => unawaited(_serve(request, answer)));
        _server = server;
        return true;
      } on SocketException {
        // taken, or not allowed: the next one
      }
    }
    return false;
  }

  @override
  Future<void> close() async {
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  static Future<void> _serve(HttpRequest request, AnswerRequest answer) async {
    final response = request.response;
    try {
      // a browser names the page asking, an editor none
      if (request.method != 'POST' ||
          request.uri.path != practiceLinkPath ||
          request.headers.value('origin') != null) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      final body = BytesBuilder(copy: false);
      await for (final chunk in request) {
        body.add(chunk);
        if (body.length > _largest) {
          response.statusCode = HttpStatus.requestEntityTooLarge;
          return;
        }
      }
      final answered = await answer(body.takeBytes());
      if (answered == null) {
        response.statusCode = HttpStatus.forbidden;
        return;
      }
      response.headers.contentType = ContentType.binary;
      response.add(answered);
    } on HttpException {
      // the editor went meanwhile
    } on SocketException {
      // likewise
    } finally {
      try {
        await response.close();
      } on Exception {
        // nobody left to answer
      }
    }
  }

  /// Bytes far more than any ask holds: a session's scenarios done, by id.
  static const _largest = 256 * 1024;
}
