import 'package:halkyone_enhydra_server/src/generated/protocol.dart';
import 'package:halkyone_enhydra_server/src/library/enhydra_library.dart';
import 'package:serverpod/serverpod.dart';

/// The instance's library (ADR 0038, D16), for signed-in people alone: the
/// content is the operator's, under licences that may not allow offering it
/// to the public.
class LibraryEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// What the library offers, where its files are and an access to fetch
  /// them; empty where the instance has none.
  Future<LibraryCatalogue> catalogue(Session session) async =>
      EnhydraLibrary.of(session.serverpod).catalogue();
}
