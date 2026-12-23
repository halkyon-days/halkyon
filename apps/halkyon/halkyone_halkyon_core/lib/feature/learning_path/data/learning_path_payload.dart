import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';

// A learning path's content as its synced row stores it (see
// core/content/payload). Schema 1: the title, the secondary title (left out
// when none) and the description. Schema 2 added where a copy's path came from
// (`published`, see published_ref.dart), left out for a path of its own.

/// The schema this app writes.
const learningPathSchemaVersion = 2;

/// Encodes a path's content into its payload.
ByteData encodeLearningPathPayload(LearningPathContent content) =>
    encodePayload(learningPathSchemaVersion, {
      'title': content.title,
      'secondaryTitle': ?content.secondaryTitle,
      'description': content.description.toJson(),
      if (content.published case final published?)
        'published': publishedRefToJson(published),
    });

/// Decodes a path's payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
LearningPathContent decodeLearningPathPayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: learningPathSchemaVersion);
  if (json case {
    'title': final String title,
    'description': final Map<String, Object?> description,
  }) {
    return LearningPathContent(
      title: title,
      secondaryTitle: switch (json['secondaryTitle']) {
        null => null,
        final String secondary => secondary,
        _ => throw const FormatException('A malformed secondary title.'),
      },
      description: RichContent.fromJson(description),
      published: publishedRefFromJson(json['published']),
    );
  }
  throw const FormatException('Not a learning path payload.');
}
