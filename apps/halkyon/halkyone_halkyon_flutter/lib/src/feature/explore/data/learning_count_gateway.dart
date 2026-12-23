import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;

/// Whether the person is counted as learning what their copies come from,
/// as the instance keeps it, and the copies their device reports (ADR 0019,
/// D3). Tests replace it with a fake.
abstract interface class LearningCountGateway() {
  /// Whether the instance counts the person.
  Future<bool> counted();

  /// Counts the person from now on, or no longer.
  Future<void> setCounted({required bool counted});

  /// Replaces the copies reported before: each publication's studysets of
  /// the person's that are part of a copy of it.
  Future<void> reportCopies(Map<String, Set<String>> copies);
}

/// [LearningCountGateway] on the instance's `learningCount` endpoint.
class ServerpodLearningCountGateway(final protocol.Client _client)
    implements LearningCountGateway {
  @override
  Future<bool> counted() => _client.learningCount.counted();

  @override
  Future<void> setCounted({required bool counted}) =>
      _client.learningCount.setCounted(counted);

  @override
  Future<void> reportCopies(Map<String, Set<String>> copies) async {
    await _client.learningCount.reportCopies([
      for (final MapEntry(key: publication, value: studysets) in copies.entries)
        protocol.CopyReport(
          publicationId: publication,
          studysetIds: [
            for (final id in studysets) protocol.UuidValue.withValidation(id),
          ],
        ),
    ]);
  }
}
