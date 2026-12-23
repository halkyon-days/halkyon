import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';

/// A [PublishGateway] in memory, on an instance whose account domain is
/// `halkyon.eu`, for the person `ada`: each publish a release
/// (unless [refusals] has one waiting), the name fixed from the first.
class FakePublishGateway({
  /// The studysets published, by id.
  final Map<String, Publication> publications = const {},
}) implements PublishGateway {
  /// The tag names sent with the last publish.
  Map<String, String>? lastTagNames;

  late final _publications = {...publications};

  /// Refusals to answer the next publishes with, the first first.
  final refusals = <PublishRefused>[];

  /// What each publish was asked: the studyset, name, notes and what it
  /// left out.
  final publishes =
      <
        ({
          String studysetId,
          String slug,
          String notes,
          List<String> leftOut,
          List<String> tags,
        })
      >[];

  /// What each change of a release's tags asked: the studyset, the
  /// version and the tags.
  final tagged = <(String, int, List<String>)>[];

  /// The material of each studyset's latest release, by id.
  final released = <String, Set<String>>{};

  /// The description for Explore each publish sent, in order.
  final descriptions = <RichContent?>[];

  /// When set, every request fails with it.
  Exception? fail;

  @override
  Future<Publication?> publication(String studysetId) async {
    if (fail case final error?) {
      throw error;
    }
    return _publications[studysetId];
  }

  @override
  Future<Set<String>> published() async {
    if (fail case final error?) {
      throw error;
    }
    return {
      for (final MapEntry(:key, :value) in _publications.entries)
        if (!value.withdrawn) key,
    };
  }

  @override
  Future<Publication> withdraw(String studysetId) async {
    if (fail case final error?) {
      throw error;
    }
    final before = _publications[studysetId]!;
    return _publications[studysetId] = Publication(
      publicId: before.publicId,
      slug: before.slug,
      location: before.location,
      releases: before.releases,
      withdrawn: true,
    );
  }

  @override
  Future<Set<String>> releasedMaterial(String studysetId) async {
    if (fail case final error?) {
      throw error;
    }
    return released[studysetId] ?? const {};
  }

  @override
  Future<Publication> publish(
    String studysetId, {
    required String slug,
    required String notes,
    required List<String> leftOut,
    RichContent? description,
    Map<String, String>? tagNames,
    List<String> releaseTags = const [],
  }) async {
    lastTagNames = tagNames;
    if (fail case final error?) {
      throw error;
    }
    publishes.add((
      studysetId: studysetId,
      slug: slug,
      notes: notes,
      leftOut: leftOut,
      tags: releaseTags,
    ));
    descriptions.add(description);
    if (refusals.isNotEmpty) {
      throw refusals.removeAt(0);
    }
    final before = _publications[studysetId];
    if (before != null && before.slug != slug) {
      throw PublishRefused(PublishProblem.slugFixed);
    }
    return _publications[studysetId] = Publication(
      publicId: before?.publicId ?? 'public-$studysetId',
      // A release brings a withdrawn studyset back.
      slug: slug,
      location: 'halkyon.eu/@ada/$slug',
      releases: [
        Release(
          version: (before?.latest?.version ?? 0) + 1,
          releasedAt: DateTime.utc(2026, 10, 9),
          license: 'CC-BY-SA-4.0',
          notes: notes,
          description: description,
          tags: releaseTags,
        ),
        ...?before?.releases,
      ],
    );
  }

  @override
  Future<Publication> tagRelease(
    String studysetId,
    int version,
    List<String> tags,
  ) async {
    if (fail case final error?) {
      throw error;
    }
    tagged.add((studysetId, version, tags));
    final before = _publications[studysetId]!;
    final keys = {for (final tag in tags) tag.toLowerCase()};
    return _publications[studysetId] = Publication(
      publicId: before.publicId,
      slug: before.slug,
      location: before.location,
      withdrawn: before.withdrawn,
      releases: [
        for (final release in before.releases)
          release.withTags(
            release.version == version
                ? tags
                : [
                    for (final tag in release.tags)
                      if (!keys.contains(tag.toLowerCase())) tag,
                  ],
          ),
      ],
    );
  }
}
