import 'package:halkyone_enhydra_server/src/library/enhydra_library.dart';
import 'package:serverpod/serverpod.dart';

/// Reads the operator's library again (ADR 0038, D16), every ten minutes
/// once the server started (`startLibrary`): what changed is served, a
/// manifest that doesn't read leaves the library as it was.
class LibraryReloadFutureCall extends FutureCall {
  /// Reads the library's folder again.
  Future<void> reloadLibrary(Session session) async {
    await EnhydraLibrary.of(session.serverpod).reload();
  }
}
