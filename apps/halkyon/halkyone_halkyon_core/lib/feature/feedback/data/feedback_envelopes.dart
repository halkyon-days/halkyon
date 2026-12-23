import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';

/// What feedback within a shared space asks of the person's data
/// (Halkyon's ADR 0044, D46): the shared space a studyset is in, the key
/// its rows are written with, a row's id made before it is sealed for it,
/// sealing and opening, and a studyset's title, which the instance never
/// knows. Tests replace it with a fake.
abstract interface class FeedbackEnvelopes() {
  /// The shared space [studysetId] is in; null for none.
  Future<String?> spaceOf(String studysetId);

  /// The key something written about [studysetId] is sealed with; null
  /// where it is readable.
  Future<String?> keyToWriteIn(String studysetId);

  /// A new row's id, made here.
  String newId();

  /// [plain] as the row [id] of [table] keeps it, sealed with [keyId] and
  /// [bound] to what it belongs to.
  Envelope seal(
    ByteData plain, {
    required String? keyId,
    required String table,
    required String id,
    required String bound,
  });

  /// [envelope] opened as [seal] sealed it; null where it doesn't open.
  ByteData? open(
    Envelope envelope, {
    required String table,
    required String id,
    required String bound,
  });

  /// The title of the studyset [studysetId] here; empty for none.
  Future<String> titleOf(String studysetId);
}
