import 'package:halkyone_halkyon_server/src/dictionary/device_dictionaries.dart';
import 'package:halkyone_halkyon_server/src/dictionary/dictionary_loader.dart';
import 'package:serverpod/serverpod.dart';

/// Rereads the dictionary folder and loads the files that changed: the
/// dictionaries service replaces them weekly (`deploy/compose.halkyon.yaml`); the
/// server schedules it hourly when it starts (`server.dart`): an hour
/// with nothing changed costs it a hash of each file.
class DictionaryReloadFutureCall extends FutureCall {
  /// Loads the dictionary files that changed since they were loaded.
  Future<void> reloadDictionaries(Session session) async {
    await loadDictionaries(session, dictionaryFolder());
    // A dictionary loaded anew is exported anew for devices (ADR 0012).
    await DeviceDictionaries.of(session.serverpod).prepare(session);
  }
}
