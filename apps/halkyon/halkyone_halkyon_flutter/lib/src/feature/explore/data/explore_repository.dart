import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/copy_updater.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// Explore (ADR 0005, rule 4): the studysets published on the instance,
/// and copies of them in the person's library. Listing needs the instance;
/// a copy, once made, is the person's own, offline like the rest.
class ExploreRepository(
  final ExploreGateway _gateway,
  final ReleaseCopier _copier,
  final CopyUpdater _updater,
  final StudysetRepository _studysets,
) {
  /// Releases fetched, by published studyset and version: a release never
  /// changes, so one fetched for an offer serves taking it.
  final _releases = <(String, int?), PublishedRelease>{};

  Future<PublishedRelease> _release(String publicId, int version) async =>
      _releases[(publicId, version)] ??= await _gateway.release(
        publicId,
        version: version,
      );

  /// A page of published studysets answering [filter], the newest release
  /// first, [offset] of them skipped; whether more may follow.
  Future<({List<ExploreStudyset> page, bool hasMore})> list(
    ExploreFilter filter, {
    int offset = 0,
  }) async {
    final page = await _gateway.list(filter, offset: offset);
    return (page: page, hasMore: page.length >= _gateway.pageSize);
  }

  /// The licences in use on Explore, each once, in order.
  Future<List<String>> licenses() => _gateway.licenses();

  /// The published studysets the person has a copy of, each with the
  /// copy's top studyset.
  Future<Map<String, String>> copies() async => {
    for (final studyset in await _studysets.all())
      if (studyset.content case StudysetContent(
        published: PublishedRef(:final publication),
        publishedAt: _?,
      ))
        publication: studyset.id,
  };

  /// The ids of the person's studysets in their library, those deleted
  /// left out: whether one Explore names as theirs is still there.
  Future<Set<String>> held() async => {
    for (final studyset in await _studysets.all()) studyset.id,
  };

  /// What the latest release of the published studyset the person's copy
  /// [rootId] (its top studyset) came from would bring it; null while the
  /// copy holds the latest, and for a studyset its author withdrew, whose
  /// copies get no updates.
  Future<CopyUpdate?> updateOf(String rootId) async {
    final origin = await _originOf(rootId);
    if (origin == null) {
      return null;
    }
    final latest = switch (await _gateway.entries([origin.publication])) {
      [final studyset] => studyset.version,
      _ => null,
    };
    if (latest == null || latest <= origin.version) {
      return null;
    }
    return await _updater.plan(
      rootId,
      await _release(origin.publication, origin.version),
      await _release(origin.publication, latest),
    );
  }

  /// Takes the release [version] into the person's copy [rootId], from the
  /// one it holds (see [CopyUpdater]); returns how many cards, notes and
  /// steps have a conflict to settle now.
  Future<int> takeUpdate(String rootId, int version) async {
    final origin = await _originOf(rootId);
    if (origin == null || version <= origin.version) {
      return 0;
    }
    return await _updater.take(
      rootId,
      await _release(origin.publication, origin.version),
      await _release(origin.publication, version),
      fileOf: (sha256) => _gateway.file(origin.publication, version, sha256),
    );
  }

  /// Where the copy [rootId] came from; null for a studyset of the
  /// person's own.
  Future<PublishedRef?> _originOf(String rootId) async {
    for (final studyset in await _studysets.all()) {
      if (studyset.id == rootId) {
        return switch (studyset.content) {
          StudysetContent(published: final origin?, publishedAt: _?)
              when !origin.withdrawn =>
            origin,
          _ => null,
        };
      }
    }
    return null;
  }

  /// Every release of the published studyset [publicId], the newest
  /// first; none from an instance before it could list them.
  Future<List<ExploreRelease>> releasesOf(String publicId) =>
      _gateway.releasesOf(publicId);

  /// Copies release [version] of [studyset], else its latest, into the
  /// person's library and
  /// returns the copy's top studyset; tells [onProgress] how much is done,
  /// from 0 to 1: fetching the release the first half, copying it the
  /// second. Throws [ReleaseUnreadable] for a release this app can't read
  /// all of, having written nothing; [InstanceUnreachable] or
  /// [InstanceFailed] for one the instance didn't give out.
  Future<String> addToLibrary(
    ExploreStudyset studyset, {
    int? version,
    void Function(double done)? onProgress,
  }) async {
    final release = await _gateway.release(
      studyset.publicId,
      version: version,
      onFetched: (fetched, total) =>
          onProgress?.call(total == 0 ? 0.5 : fetched / total / 2),
    );
    return await _copier.copy(
      release,
      location: studyset.location,
      fileOf: (sha256) =>
          _gateway.file(studyset.publicId, release.version, sha256),
      onProgress: (done) => onProgress?.call(0.5 + done / 2),
    );
  }
}
