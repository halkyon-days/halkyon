import 'dart:typed_data';

/// A path's row as the device's database stores it.
typedef PathRow = ({
  String id,
  String studysetId,
  String position,
  ByteData payload,
});

/// A step's row as the device's database stores it.
typedef StepRow = ({String id, String pathId, String position, String kind});

/// A new step's row, with its first revision's payload.
typedef NewStepRow = ({String position, String kind, ByteData payload});

/// A step revision's row as the device's database stores it.
typedef StepRevisionRow = ({
  String id,
  String stepId,
  Set<String> parents,
  ByteData payload,
});

/// The boundary to the learning paths and their steps in this person's local,
/// synced database. Tests replace it with a fake.
abstract interface class LearningPathGateway() {
  /// The paths of the studyset [studysetId], unordered; every path's without.
  Future<List<PathRow>> paths({String? studysetId});

  /// Stores a new path, as [id] where given (an archive's, decided 5 Dec
  /// 2026), else with a new one; returns its id.
  Future<String> insertPath({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  });

  /// Replaces the path [id]'s payload; the only column that changes.
  Future<void> updatePathPayload(String id, ByteData payload);

  /// Moves the path [id] to [position]; the only column that changes.
  Future<void> updatePathPosition(String id, String position);

  /// Deletes the path [id] and its tags; its steps go first, through
  /// [deleteStep].
  Future<void> deletePath(String id);

  /// The steps of the paths [pathIds], unordered.
  Future<List<StepRow>> steps(Set<String> pathIds);

  /// The revisions of the steps [stepIds], unordered.
  Future<List<StepRevisionRow>> revisions(Set<String> stepIds);

  /// Stores a new step with its first revision; returns both ids.
  Future<({String stepId, String revisionId})> insertStep({
    required String pathId,
    required String position,
    required String kind,
    required ByteData payload,
  });

  /// Stores new steps of [pathId] with their first revisions, at once, each
  /// as its id in [ids] where given, else a new one; returns their ids in
  /// the same order.
  Future<List<String>> insertSteps(
    String pathId,
    List<NewStepRow> steps, {
    List<String>? ids,
  });

  /// Appends a revision to the step [stepId] that replaces [parents];
  /// returns its id.
  Future<String> insertRevision({
    required String stepId,
    required Set<String> parents,
    required ByteData payload,
  });

  /// Moves the step [id] to [position]; the only column that changes.
  Future<void> updateStepPosition(String id, String position);

  /// Blanks the payload of every revision of the step [stepId], and of the
  /// path [pathId] when given.
  Future<void> blank({String? stepId, String? pathId});

  /// Deletes the step [id], its revisions and its answers.
  Future<void> deleteStep(String id);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
