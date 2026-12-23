/// An answer's row as the device's database stores it.
typedef AnswerRow = ({
  String id,
  String stepId,
  DateTime answeredAt,
  String outcome,
  String? answer,
});

/// An answer as the log holds it, without its row's id: what is written.
typedef LoggedAnswer = ({
  String stepId,
  DateTime answeredAt,
  String outcome,
  String? answer,
});

/// The boundary to the answer log of learning paths in this person's local,
/// synced database. Tests replace it with a fake.
abstract interface class PathAnswerGateway() {
  /// The answers to the steps [stepIds], unordered; every answer without.
  Future<List<AnswerRow>> answers({Set<String>? stepIds});

  /// Appends [answers]; the ids given are ignored, each row gets its own.
  Future<void> insert(List<LoggedAnswer> answers);

  /// Deletes the fresh starts of the steps [stepIds] made at [at], to undo
  /// them.
  Future<void> deleteResets(Set<String> stepIds, DateTime at);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
