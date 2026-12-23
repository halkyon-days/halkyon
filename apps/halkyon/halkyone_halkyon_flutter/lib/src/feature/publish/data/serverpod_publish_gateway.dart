import 'dart:convert';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';

/// [PublishGateway] asking the instance through the Serverpod client.
class ServerpodPublishGateway(final protocol.Client _client)
    implements PublishGateway {
  @override
  Future<Publication?> publication(String studysetId) async =>
      switch (await _client.publish.publication(
        protocol.UuidValue.withValidation(studysetId),
      )) {
        final publication? => _publication(publication),
        null => null,
      };

  @override
  Future<Set<String>> published() async => {
    for (final id in await _client.publish.published()) id.uuid,
  };

  @override
  Future<Set<String>> releasedMaterial(String studysetId) async => {
    for (final id in await _client.publish.releasedMaterial(
      protocol.UuidValue.withValidation(studysetId),
    ))
      id.uuid,
  };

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
    try {
      return _publication(
        await _client.publish.publish(
          protocol.UuidValue.withValidation(studysetId),
          slug,
          notes,
          description: switch (description) {
            final description? => jsonEncode(description.toJson()),
            null => null,
          },
          tagNames: tagNames,
          leftOut: [
            for (final id in leftOut) protocol.UuidValue.withValidation(id),
          ],
          // Left out without tags, for an instance before them.
          releaseTags: releaseTags.isEmpty ? null : releaseTags,
        ),
      );
    } on protocol.PublishRefusedException catch (error) {
      throw _refused(error);
    }
  }

  @override
  Future<Publication> tagRelease(
    String studysetId,
    int version,
    List<String> tags,
  ) async {
    try {
      return _publication(
        await _client.publish.tagRelease(
          protocol.UuidValue.withValidation(studysetId),
          version,
          tags,
        ),
      );
    } on protocol.PublishRefusedException catch (error) {
      throw _refused(error);
    }
  }

  /// The instance's refusal [error] in this app's words.
  PublishRefused _refused(protocol.PublishRefusedException error) =>
      // A reason this app doesn't know reads as one it can't act on.
      PublishRefused(
        PublishProblem.values.asNameMap()[error.reason.name] ??
            PublishProblem.busy,
        items: [
          for (final item in error.items ?? const <protocol.UuidValue>[])
            item.uuid,
        ],
        license: error.license,
      );

  @override
  Future<Publication> withdraw(String studysetId) async => _publication(
    await _client.publish.withdraw(
      protocol.UuidValue.withValidation(studysetId),
    ),
  );

  Publication _publication(protocol.Publication publication) => Publication(
    publicId: publication.publicId.uuid,
    slug: publication.slug,
    location: publication.location,
    releases: [
      for (final release in publication.releases)
        Release(
          version: release.version,
          releasedAt: release.releasedAt,
          license: release.license,
          notes: release.notes,
          studysets: release.studysetCount,
          cards: release.cardCount,
          noteCount: release.noteCount,
          paths: release.pathCount,
          pdfs: release.pdfCount,
          description: _richText(release.description),
          tags: release.tags ?? const [],
        ),
    ],
    withdrawn: publication.withdrawn,
    learners: publication.learners,
  );
}

/// The rich text [json] holds, as the instance keeps it; null for none, or
/// for what this app can't read.
RichContent? _richText(String? json) {
  if (json == null) {
    return null;
  }
  try {
    return switch (jsonDecode(json)) {
      final Map<String, Object?> content => RichContent.fromJson(content),
      _ => null,
    };
  } on Object {
    return null;
  }
}
