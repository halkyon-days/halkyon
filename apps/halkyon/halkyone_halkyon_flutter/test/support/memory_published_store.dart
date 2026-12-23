import 'package:halkyone_halkyon_flutter/src/feature/publish/data/published_store.dart';

/// Remembers the published studysets in memory.
class MemoryPublishedStore([Set<String> initial = const {}])
    implements PublishedStore {
  var _ids = initial;

  /// What is remembered now.
  Set<String> get kept => _ids;

  @override
  Future<Set<String>> read() async => _ids;

  @override
  Future<void> write(Set<String> ids) async => _ids = ids;
}
