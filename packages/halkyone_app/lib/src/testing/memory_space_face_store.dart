import 'package:halkyone_app/src/sharing/data/space_faces.dart';

/// Keeps the spaces' members in memory, as a device would across starts.
class MemorySpaceFaceStore() implements SpaceFaceStore {
  /// What is kept.
  Map<String, List<SpaceFace>> kept = {};

  @override
  Future<Map<String, List<SpaceFace>>> read() async => {...kept};

  @override
  Future<void> write(Map<String, List<SpaceFace>> faces) async =>
      kept = {...faces};
}
