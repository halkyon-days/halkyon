import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';

/// The boundary to publishing on the instance. Tests replace it with a
/// fake.
abstract interface class PublishGateway() {
  /// The studyset [studysetId] as published; null while it never was.
  Future<Publication?> publication(String studysetId);

  /// The person's studysets out on Explore (published, not withdrawn), by
  /// id.
  Future<Set<String>> published();

  /// The notes, PDFs and other files the latest release of the studyset
  /// [studysetId] holds, by id; none while it was never published.
  Future<Set<String>> releasedMaterial(String studysetId);

  /// Publishes the studyset [studysetId] as it is on the instance as its
  /// next release, without the notes, PDFs and other files in [leftOut];
  /// at the first, under the name [slug]. Throws [PublishRefused] when the
  /// instance refuses.
  Future<Publication> publish(
    String studysetId, {
    required String slug,
    required String notes,
    required List<String> leftOut,
    RichContent? description,
    Map<String, String>? tagNames,
    List<String> releaseTags = const [],
  });

  /// Gives release [version] of the published studyset [studysetId]
  /// exactly [tags], each leaving whichever release carried it. Throws
  /// [PublishRefused] when the instance refuses.
  Future<Publication> tagRelease(
    String studysetId,
    int version,
    List<String> tags,
  );

  /// Takes the published studyset [studysetId] off Explore.
  Future<Publication> withdraw(String studysetId);
}
