import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// The instance couldn't be reached: no connection, or no answer in time.
final class const InstanceUnreachable() implements Exception;

/// The instance answered, with an error: it couldn't give out what was
/// asked.
final class const InstanceFailed() implements Exception;

/// The boundary to Explore on the instance, which says what failed as
/// [InstanceUnreachable] or [InstanceFailed]. Tests replace it with a
/// fake.
abstract interface class ExploreGateway() {
  /// How many studysets a page holds at most: a shorter one is the last.
  int get pageSize;

  /// A page of published studysets answering [filter], the newest release
  /// first, [offset] of them skipped.
  Future<List<ExploreStudyset>> list(ExploreFilter filter, {int offset = 0});

  /// The licences the latest releases of what Explore lists have, each
  /// once, in order (the developer's decision of 17 Nov 2026).
  Future<List<String>> licenses();

  /// The published studysets [publicIds] as listed now, those withdrawn
  /// left out.
  Future<List<ExploreStudyset>> entries(List<String> publicIds);

  /// Every release of the published studyset [publicId], the newest
  /// first; none from an instance before it could list them.
  Future<List<ExploreRelease>> releasesOf(String publicId);

  /// Release [version] of the published studyset [publicId], else its
  /// latest, telling [onFetched] how many of its files are here so far: a
  /// large release comes in parts.
  Future<PublishedRelease> release(
    String publicId, {
    int? version,
    void Function(int fetched, int total)? onFetched,
  });

  /// The file [sha256] of release [version] of [publicId].
  Future<Uint8List> file(String publicId, int version, String sha256);

  /// The files of the latest releases on Explore whose SHA-256 starts with
  /// [prefix], five lowercase hexadecimal characters (Halkyon's ADR 0048,
  /// D9).
  Future<List<PublishedFileOnExplore>> filesWithPrefix(String prefix);
}
