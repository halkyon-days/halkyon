import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_enhydra_server/src/generated/future_calls.dart';
import 'package:halkyone_enhydra_server/src/generated/protocol.dart';
import 'package:halkyone_enhydra_server/src/library/library_files.dart';
import 'package:halkyone_enhydra_server/src/library/library_manifest.dart';
import 'package:serverpod/serverpod.dart';

/// The folder of the operator's library, `MEDITATE_LIBRARY_DIR`; none where
/// it isn't set, and the instance offers no library.
Directory? libraryFolder([Map<String, String>? environment]) =>
    switch ((environment ?? Platform.environment)['MEDITATE_LIBRARY_DIR']) {
      final String path when path.isNotEmpty => Directory(path),
      _ => null,
    };

/// The library a [Serverpod] serves (ADR 0038, D16), held in memory: the
/// manifest is its whole truth, small, and read again whenever it changes,
/// so the database keeps nothing of it. Tests point it at folders of their
/// own.
final class EnhydraLibrary {
  EnhydraLibrary._(this._pod);

  factory EnhydraLibrary.of(Serverpod pod) =>
      _ofPod[pod] ??= EnhydraLibrary._(pod);

  static final _ofPod = Expando<EnhydraLibrary>('Enhydra library');

  final Serverpod _pod;

  /// The operator's folder; none for no library.
  Directory? folder = libraryFolder();

  /// The accesses to its files this server signs.
  final access = LibraryFileAccess();

  /// What it serves now.
  LibraryContents get contents => _contents;
  var _contents = LibraryContents.none;

  /// What the last reading found, so an unchanged folder costs nothing more
  /// and its problems are logged once.
  String? _seen;

  /// Reads the folder again, and serves what it holds now where that
  /// changed; returns whether it did. A manifest that doesn't read at all
  /// leaves the library served as it was (an operator's edit half done),
  /// one gone ends it. What was refused is logged once, as it changes.
  Future<bool> reload() async {
    final folder = this.folder;
    final read = folder == null ? LibraryContents.none : readLibrary(folder);
    final seen = '${read.broken}|${read.fingerprint}|${read.problems.join()}';
    if (seen == _seen) {
      return false;
    }
    _seen = seen;
    for (final problem in read.problems) {
      stderr.writeln('Library: $problem');
    }
    if (read.broken && !_contents.isEmpty) {
      stderr.writeln('Library: still serving the one read before.');
      return false;
    }
    _contents = read;
    if (folder != null) {
      stdout.writeln(
        'Library: ${read.items.length} items and ${read.courses.length} '
        'courses served from ${folder.path}.',
      );
    }
    return true;
  }

  /// The catalogue as a signed-in person's device gets it.
  LibraryCatalogue catalogue() {
    final contents = _contents;
    if (contents.isEmpty) {
      return LibraryCatalogue(items: [], courses: [], categories: []);
    }
    final (:token, :until) = access.issue(clock.now());
    final base = _baseUrl();
    return LibraryCatalogue(
      items: contents.items,
      courses: contents.courses,
      categories: contents.categories,
      filesUrl: base == null ? null : '$base/$libraryFilesPath',
      access: token,
      accessUntil: until,
    );
  }

  /// The web server's public address.
  String? _baseUrl() {
    final web = _pod.config.webServer;
    if (web == null) {
      return null;
    }
    final usual = web.publicScheme == 'https' ? 443 : 80;
    final port = web.publicPort == usual ? '' : ':${web.publicPort}';
    return '${web.publicScheme}://${web.publicHost}$port';
  }
}

/// Serves the library's files on [pod]'s web server, where it has one.
void addLibraryRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer.addRoute(_LibraryRoute(), '/$libraryFilesPath/*');
}

class _LibraryRoute extends Route {
  _LibraryRoute() : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) {
    final library = EnhydraLibrary.of(session.serverpod);
    return serveLibraryFile(
      request,
      contents: library.contents,
      access: library.access,
    );
  }
}

/// The identifier of the library's rereading.
const _libraryReload = 'reload-library';

/// Reads the library as the server starts, and schedules reading it again
/// every ten minutes (`LibraryReloadFutureCall`): an operator's change is
/// served soon, and a reading with nothing changed costs a hash of the
/// manifest. Nothing is scheduled where the instance has no library.
Future<void> startLibrary(Serverpod pod) async {
  final library = EnhydraLibrary.of(pod);
  await library.reload();
  await pod.futureCalls.cancel(_libraryReload);
  if (library.folder == null) {
    return;
  }
  await pod.futureCalls
      .callRecurring(identifier: _libraryReload)
      .cron('*/10 * * * *')
      .libraryReload
      .reloadLibrary();
}
