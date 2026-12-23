import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';

/// [FeedbackEnvelopes] on the person's [Privacy], the [SpaceRouter] of
/// their database and their studysets.
class PrivacyFeedbackEnvelopes(
  final Privacy _privacy,
  final SpaceRouter _spaces,
  final StudysetRepository _studysets,
) implements FeedbackEnvelopes {
  @override
  Future<String?> spaceOf(String studysetId) async =>
      (await _spaces.studysetSpaces())[studysetId];

  @override
  Future<String?> keyToWriteIn(String studysetId) =>
      _privacy.keyToWriteIn(studysetId);

  @override
  String newId() => Privacy.newId().uuid;

  @override
  Envelope seal(
    ByteData plain, {
    required String? keyId,
    required String table,
    required String id,
    required String bound,
  }) => _privacy.seal(plain, keyId: keyId, table: table, id: id, bound: bound);

  @override
  ByteData? open(
    Envelope envelope, {
    required String table,
    required String id,
    required String bound,
  }) => switch (_privacy.open(envelope, table: table, id: id, bound: bound)) {
    Readable(:final payload) => payload,
    Locked() => null,
  };

  @override
  Future<String> titleOf(String studysetId) async {
    for (final studyset in await _studysets.all()) {
      if (studyset.id == studysetId) {
        return studyset.content.title;
      }
    }
    return '';
  }
}
