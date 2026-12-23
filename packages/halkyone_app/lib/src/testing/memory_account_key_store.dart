import 'package:halkyone_app/src/password/data/account_key_store.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// [AccountKeyStore] in memory, by person.
class MemoryAccountKeyStore() implements AccountKeyStore {
  /// The keys kept, by person.
  final kept = <String, UnlockedAccountKeys>{};

  @override
  Future<void> keep(String person, UnlockedAccountKeys keys) async =>
      kept[person] = keys;

  @override
  Future<UnlockedAccountKeys?> read(String person) async => kept[person];

  @override
  Future<void> forgetAllBut(String? person) async =>
      kept.removeWhere((each, _) => each != person);
}
