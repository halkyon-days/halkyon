import 'package:halkyone_app/src/sharing/data/space_owners.dart';

/// Keeps the spaces others own in memory, as a device would across starts.
class MemorySpaceOwnerStore() implements SpaceOwnerStore {
  /// What is kept.
  Set<String> kept = {};

  @override
  Future<Set<String>> read() async => {...kept};

  @override
  Future<void> write(Set<String> spaces) async => kept = {...spaces};
}
