import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// Which of a device's files the latest releases on Explore hold (Halkyon's
/// ADR 0048, D9): the instance is asked by the first five characters of
/// each hash alone, and the rest is matched here, so it never learns which
/// file the device has.
class PublishedFiles(final ExploreGateway _gateway) {
  /// The releases holding each of [hashes] (SHA-256 in lowercase hex), by
  /// hash; a hash none holds is left out. Throws [InstanceUnreachable] or
  /// [InstanceFailed] as the instance's gateway does.
  Future<Map<String, List<PublishedFileOnExplore>>> holding(
    Set<String> hashes,
  ) async {
    final found = <String, List<PublishedFileOnExplore>>{};
    for (final prefix in {for (final hash in hashes) hash.substring(0, 5)}) {
      for (final file in await _gateway.filesWithPrefix(prefix)) {
        if (hashes.contains(file.sha256)) {
          (found[file.sha256] ??= []).add(file);
        }
      }
    }
    return found;
  }
}
