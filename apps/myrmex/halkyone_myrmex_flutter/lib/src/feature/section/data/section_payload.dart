import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';

/// The schema of a section's payload this app writes and reads.
const sectionSchemaVersion = 1;

/// [content] as its row's payload, before sealing.
ByteData encodeSection(SectionContent content) =>
    encodeJson(sectionSchemaVersion, {
      'name': content.name,
      'projectId': content.projectId,
      'description': ?writeNote(content.description),
      'position': content.position,
    });

/// The section [payload] holds, opened; null for one it can't read.
SectionContent? decodeSection(ByteData payload) => decodeJson(
  payload,
  version: sectionSchemaVersion,
  name: 'Section',
  read: (json) => SectionContent(
    name: json['name']! as String,
    projectId: json['projectId']! as String,
    description: readNote(json['description']),
    position: (json['position'] as num?)?.toDouble() ?? 0,
  ),
);
