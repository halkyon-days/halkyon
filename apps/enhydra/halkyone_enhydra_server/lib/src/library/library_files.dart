import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_enhydra_server/src/library/library_manifest.dart';
import 'package:serverpod/serverpod.dart';

// The library's files on the web server (ADR 0038, D16): only to a device
// holding an access the server signed, which it hands with the catalogue to
// signed-in people alone. An access is a time and the server's signature of
// it, in the URL's query, so the platforms' players and a download fetch
// the files as they would any (no header of the session's, which players
// can't all send); it holds for [LibraryFileAccess.lifetime], and a new
// catalogue brings a new one. A file is asked for by its served name, which
// the manifest's reading gave it: no path of the request ever reaches the
// file system.

/// The web server's path the files are served at.
const libraryFilesPath = 'library';

/// The accesses this server signs, and checks: with a key of its own, made
/// as it starts, so a restart ends every access given before (the app asks
/// for the catalogue again).
final class LibraryFileAccess {
  LibraryFileAccess() : _key = Hmac(sha256, _randomKey());

  /// How long an access holds.
  static const lifetime = Duration(hours: 12);

  final Hmac _key;

  static List<int> _randomKey() {
    final random = Random.secure();
    return [for (var i = 0; i < 32; i++) random.nextInt(256)];
  }

  /// An access from [now] on, and until when it holds: from the hour begun,
  /// so it is the same for everyone given it within that hour, and names
  /// nobody (the privacy page's point).
  ({String token, DateTime until}) issue(DateTime now) {
    const hour = Duration.millisecondsPerHour;
    final until = DateTime.fromMillisecondsSinceEpoch(
      now.millisecondsSinceEpoch ~/ hour * hour,
      isUtc: true,
    ).add(lifetime);
    final seconds = until.millisecondsSinceEpoch ~/ 1000;
    return (token: '$seconds.${_sign('$seconds')}', until: until);
  }

  /// Whether [token] is an access this server signed, still holding at
  /// [now].
  bool allows(String? token, DateTime now) {
    final parts = token?.split('.');
    if (parts == null || parts.length != 2) {
      return false;
    }
    final seconds = int.tryParse(parts.first);
    if (seconds == null || !_same(_sign(parts.first), parts.last)) {
      return false;
    }
    return now.millisecondsSinceEpoch ~/ 1000 < seconds;
  }

  String _sign(String text) => base64Url
      .encode(_key.convert(utf8.encode(text)).bytes)
      .replaceAll('=', '');

  /// Compared in the same time whatever differs, so the signature can't be
  /// guessed a character at a time.
  static bool _same(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    var difference = 0;
    for (var i = 0; i < a.length; i++) {
      difference |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return difference == 0;
  }
}

/// Answers [request] for a file of [contents]: 401 without an access, 403
/// with one [access] didn't sign or that ended, 404 for a name the
/// manifest gave no file; else the file, by ranges where the request asks
/// (relic's `StaticHandler`: `Range`, `If-Range`, `ETag`).
Future<Result> serveLibraryFile(
  Request request, {
  required LibraryContents contents,
  required LibraryFileAccess access,
}) async {
  final token = request.url.queryParameters['access'];
  if (token == null) {
    return Response.unauthorized();
  }
  if (!access.allows(token, clock.now())) {
    return Response.forbidden();
  }
  final segments = request.url.pathSegments;
  final file = segments.length == 2 && segments.first == libraryFilesPath
      ? contents.files[segments.last]
      : null;
  if (file == null || !file.existsSync()) {
    return Response.notFound();
  }
  return await StaticHandler.file(
    file,
    // Each person's, never a shared cache's; its name changes with it.
    cacheControl: (_, _) =>
        CacheControlHeader(privateCache: true, maxAge: 86400),
  ).call(request);
}
