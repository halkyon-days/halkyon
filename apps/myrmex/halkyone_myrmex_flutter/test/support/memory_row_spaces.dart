import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';

/// [RowSpaces] in memory: a row placed is in its space at once, as the
/// sync engine would store it.
class MemoryRowSpaces() implements RowSpaces {
  /// The shared space of each row placed, by its ID.
  final byId = <String, String>{};

  @override
  Future<String?> of(String table, String id) async => byId[id];

  @override
  void place(String id, String space) => byId[id] = space;

  /// Every row placed, whatever its table: a project's ID names one alone.
  @override
  Future<Map<String, String>> sharedProjects() async => {...byId};

  /// The spaces the person only views (D12).
  final viewing = <String>{};

  @override
  Future<Set<String>> viewOnly() async => {...viewing};
}
