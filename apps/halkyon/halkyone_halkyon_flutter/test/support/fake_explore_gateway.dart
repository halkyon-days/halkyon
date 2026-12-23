import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// An [ExploreGateway] in memory: [published] as the instance lists them,
/// newest first, two to a page; their [releases] (the latest of each
/// published studyset given out unless another is asked for) and the
/// [files] those name, by SHA-256; [listed] the releases each lists, by
/// public id (none unless given, as from an instance before it could).
class FakeExploreGateway({
  var List<ExploreStudyset> published = const [],
  final List<PublishedRelease> releases = const [],
  final Map<String, Uint8List> files = const {},
  final Map<String, List<ExploreRelease>> listed = const {},
}) implements ExploreGateway {
  @override
  Future<List<ExploreRelease>> releasesOf(String publicId) async {
    if (fail case final error?) {
      throw error;
    }
    return listed[publicId] ?? const [];
  }

  @override
  int get pageSize => 2;

  /// What each listing was asked for.
  final asked = <({ExploreFilter filter, int offset})>[];

  /// When set, every request fails with it.
  Exception? fail;

  /// When set, giving out a release fails with it, as from the instance.
  Exception? failRelease;

  /// When set, asking which licences are in use fails with it, as from an
  /// instance from before it could say.
  Exception? failLicenses;

  @override
  Future<List<ExploreStudyset>> list(
    ExploreFilter filter, {
    int offset = 0,
  }) async {
    if (fail case final error?) {
      throw error;
    }
    asked.add((filter: filter, offset: offset));
    final text = filter.text.trim().toLowerCase();
    bool speaks(String? language, String? asked) =>
        asked == null ||
        language == asked ||
        (language?.startsWith('$asked-') ?? false);
    return [
      for (final studyset in published)
        if ((text.isEmpty ||
                studyset.title.toLowerCase().contains(text) ||
                studyset.author.toLowerCase().contains(text)) &&
            speaks(studyset.frontLanguage, filter.frontLanguage) &&
            speaks(studyset.backLanguage, filter.backLanguage) &&
            (!filter.kinds.contains(ContentKind.cards) || studyset.cards > 0) &&
            (!filter.kinds.contains(ContentKind.notes) ||
                studyset.noteCount > 0) &&
            (!filter.kinds.contains(ContentKind.paths) || studyset.paths > 0) &&
            (!filter.kinds.contains(ContentKind.pdfs) || studyset.pdfs > 0) &&
            filter.uses.every((use) => use.allowedBy(studyset.license)) &&
            (filter.license == null || studyset.license == filter.license))
          studyset,
    ].skip(offset).take(pageSize).toList();
  }

  @override
  Future<List<String>> licenses() async {
    if (fail ?? failLicenses case final error?) {
      throw error;
    }
    return {for (final studyset in published) studyset.license}.toList()
      ..sort();
  }

  @override
  Future<List<ExploreStudyset>> entries(List<String> publicIds) async {
    if (fail case final error?) {
      throw error;
    }
    return [
      for (final studyset in published)
        if (publicIds.contains(studyset.publicId)) studyset,
    ];
  }

  @override
  Future<PublishedRelease> release(
    String publicId, {
    int? version,
    void Function(int fetched, int total)? onFetched,
  }) async {
    if (failRelease ?? fail case final error?) {
      throw error;
    }
    final of = [
      for (final release in releases)
        if (release.publicId == publicId) release,
    ]..sort((a, b) => b.version.compareTo(a.version));
    final release = version == null
        ? of.first
        : of.firstWhere((release) => release.version == version);
    // In one part.
    onFetched?.call(release.items.length, release.items.length);
    return release;
  }

  @override
  Future<Uint8List> file(String publicId, int version, String sha256) async {
    if (fail case final error?) {
      throw error;
    }
    return files[sha256]!;
  }

  /// The files of the latest releases on Explore, as the instance's index
  /// holds them.
  final onExplore = <PublishedFileOnExplore>[];

  /// The prefixes asked for, in order.
  final prefixesAsked = <String>[];

  @override
  Future<List<PublishedFileOnExplore>> filesWithPrefix(String prefix) async {
    if (fail case final error?) {
      throw error;
    }
    prefixesAsked.add(prefix);
    return [
      for (final file in onExplore)
        if (file.sha256.startsWith(prefix)) file,
    ];
  }
}
