import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// [ExploreGateway] asking the instance through the Serverpod client.
class ServerpodExploreGateway(final protocol.Client _client)
    implements ExploreGateway {
  /// As the instance's Explore endpoint pages (`explorePageSize`).
  @override
  int get pageSize => 30;

  @override
  Future<List<ExploreStudyset>> list(
    ExploreFilter filter, {
    int offset = 0,
  }) => _asked(
    () async => [
      for (final entry in await _client.explore.list(
        protocol.ExploreQuery(
          text: filter.text,
          frontLanguage: filter.frontLanguage,
          backLanguage: filter.backLanguage,
          withCards: filter.kinds.contains(ContentKind.cards),
          withNotes: filter.kinds.contains(ContentKind.notes),
          withPaths: filter.kinds.contains(ContentKind.paths),
          withPdfs: filter.kinds.contains(ContentKind.pdfs),
          adaptable: filter.uses.contains(LicenseUse.adapt),
          commercial: filter.uses.contains(LicenseUse.commercial),
          license: filter.license,
          offset: offset,
        ),
      ))
        _studyset(entry),
    ],
  );

  @override
  Future<List<String>> licenses() => _asked(_client.explore.licenses);

  @override
  Future<List<ExploreStudyset>> entries(List<String> publicIds) => _asked(
    () async => [
      for (final entry in await _client.explore.entries([
        for (final id in publicIds) protocol.UuidValue.withValidation(id),
      ]))
        _studyset(entry),
    ],
  );

  /// As many files as the instance gives out in a part at most
  /// (`releasePartMost`).
  static const _partSize = 500;

  @override
  Future<PublishedRelease> release(
    String publicId, {
    int? version,
    void Function(int fetched, int total)? onFetched,
  }) => _asked(() async {
    final id = protocol.UuidValue.withValidation(publicId);
    final protocol.ReleasePart first;
    try {
      first = await _part(id, version, 0);
    } on protocol.ServerpodClientBadRequest {
      // An instance from before parts (v0.17) gives a release whole.
      return await _whole(publicId, version);
    }
    final items = <String, Map<String, Object?>>{};
    void take(protocol.ReleasePart part) {
      for (final item in part.items) {
        if (jsonDecode(item.json) case final Map<String, Object?> json) {
          items[item.path] = json;
        }
      }
    }

    take(first);
    var fetched = first.items.length;
    onFetched?.call(fetched, first.total);
    while (fetched < first.total) {
      // The version the first part named: a release published meanwhile
      // isn't mixed in.
      final part = await _part(id, first.version, fetched);
      if (part.items.isEmpty) {
        break;
      }
      take(part);
      fetched += part.items.length;
      onFetched?.call(fetched, first.total);
    }
    return PublishedRelease(
      publicId: publicId,
      version: first.version,
      items: items,
      files: first.files,
    );
  });

  @override
  Future<List<ExploreRelease>> releasesOf(String publicId) async {
    try {
      return await _asked(() async {
        final releases = await _client.explore.releases(
          protocol.UuidValue.withValidation(publicId),
        );
        return [
          for (final release in releases)
            ExploreRelease(
              version: release.version,
              releasedAt: release.releasedAt,
              notes: release.notes,
              tags: release.tags ?? const [],
            ),
        ];
      });
    } on InstanceFailed {
      // An instance before releases were listed has no such endpoint.
      return const [];
    }
  }

  /// The part of a release from [offset], asked for again, twice at most,
  /// when the connection drops: only that part starts over.
  Future<protocol.ReleasePart> _part(
    protocol.UuidValue id,
    int? version,
    int offset,
  ) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await _client.explore.releasePart(
          id,
          version: version,
          offset: offset,
          count: _partSize,
        );
      } on protocol.ServerpodClientNetworkException {
        if (attempt == 3) {
          rethrow;
        }
        await Future<void>.delayed(Duration(milliseconds: 500 * attempt));
      }
    }
  }

  /// Release [version] of [publicId] in one piece, as instances before
  /// parts give it out.
  Future<PublishedRelease> _whole(String publicId, int? version) async {
    final release = await _client.explore.release(
      protocol.UuidValue.withValidation(publicId),
      version: version,
    );
    return PublishedRelease(
      publicId: publicId,
      version: release.version,
      items: {
        for (final item in release.items)
          if (jsonDecode(item.json) case final Map<String, Object?> json)
            item.path: json,
      },
      files: release.files,
    );
  }

  @override
  Future<Uint8List> file(String publicId, int version, String sha256) => _asked(
    () async => Uint8List.sublistView(
      await _client.explore.file(
        protocol.UuidValue.withValidation(publicId),
        version,
        sha256,
      ),
    ),
  );

  @override
  Future<List<PublishedFileOnExplore>> filesWithPrefix(String prefix) => _asked(
    () async => [
      for (final match in await _client.explore.filesWithPrefix(prefix))
        PublishedFileOnExplore(
          sha256: match.sha256,
          publicId: match.publicId.uuid,
          title: match.title,
          version: match.version,
        ),
    ],
  );

  /// What [ask] answers; what failed as [InstanceUnreachable] or
  /// [InstanceFailed].
  static Future<T> _asked<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on protocol.ServerpodClientNetworkException {
      throw const InstanceUnreachable();
    } on protocol.ServerpodClientException {
      throw const InstanceFailed();
    } on protocol.SerializableException {
      // The instance's own refusal: a release gone, say.
      throw const InstanceFailed();
    }
  }

  ExploreStudyset _studyset(protocol.ExploreEntry entry) => ExploreStudyset(
    publicId: entry.publicId.uuid,
    location: entry.location,
    handle: entry.handle,
    displayName: entry.displayName,
    avatarUrl: entry.avatarUrl,
    version: entry.version,
    releasedAt: entry.releasedAt,
    notes: entry.notes,
    title: entry.title,
    secondaryTitle: entry.secondaryTitle,
    description: _description(entry.description),
    frontLanguage: entry.frontLanguage,
    backLanguage: entry.backLanguage,
    basedOn: entry.basedOn,
    colorName: entry.colorName,
    license: entry.license,
    licenseHolder: entry.licenseHolder,
    licenseYear: entry.licenseYear,
    studysets: entry.studysetCount,
    cards: entry.cardCount,
    noteCount: entry.noteCount,
    paths: entry.pathCount,
    pdfs: entry.pdfCount,
    learners: entry.learners,
    yours: entry.yourStudysetId?.uuid,
  );

  /// A description as the instance keeps it, its rich text's JSON; empty
  /// for none, or one this app can't read.
  RichContent _description(String? json) {
    if (json == null) {
      return RichContent.empty();
    }
    try {
      return switch (jsonDecode(json)) {
        final Map<String, Object?> description => RichContent.fromJson(
          description,
        ),
        _ => RichContent.empty(),
      };
    } on FormatException {
      return RichContent.empty();
    }
  }
}
