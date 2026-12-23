import 'dart:typed_data';

/// A course as the store keeps it: its space, which its sharing is of
/// (A5), and when the person made it a favourite and archived it, their own.
typedef CourseRow = ({
  String id,
  String space,
  ByteData payload,
  DateTime? starredAt,
  DateTime? archivedAt,
});

/// A course's step as the store keeps it: its course and position apart from
/// its payload, so a course's steps are found and ordered without opening
/// each, and the day the person marked it done, their own (A5).
typedef StepRow = ({
  String id,
  String courseId,
  String position,
  ByteData payload,
  DateTime? done,
});

/// A course shared with others (A5): its space, whether the person may only
/// follow it there, a Viewer, and whether it is theirs, its space's owner.
typedef CourseSharing = ({String space, bool viewOnly, bool owned});

/// The boundary to the person's courses (Halkyon's ADR 0079): each a space of
/// its own since A5, shared or the person's alone, synced between the
/// devices of its members. A course is one record and each of its steps one
/// more, so two devices changing different steps both keep their change; a
/// favourite, the archive and a step's done are each member's own. Tests
/// replace it with a fake.
abstract interface class CourseGateway() {
  /// The courses on this device, unordered.
  Future<List<CourseRow>> courses();

  /// Every course's steps on this device, unordered.
  Future<List<StepRow>> steps();

  /// The courses shared with someone besides the person, by their ids.
  Future<Map<String, CourseSharing>> sharing();

  /// Stores a new course in a space of its own and returns its id, a UUID v7
  /// made on the device.
  Future<String> insertCourse(ByteData payload);

  /// Replaces a course's payload.
  Future<void> updateCourse(String id, ByteData payload);

  /// Deletes a course with its space, and so its steps, for everyone in it.
  Future<void> deleteCourse(String id);

  /// Moves the person's own course [id] into the shared [space], made for it
  /// (ADR 0084, D15), and returns its new id: its steps, needs and the
  /// person's marks go with it, all or nothing.
  Future<String> moveInto(String id, String space);

  /// Stores a new step of [courseId] at [position] and returns its id.
  Future<String> insertStep(String courseId, String position, ByteData payload);

  /// Replaces a step's position and payload.
  Future<void> updateStep(
    String id, {
    required String position,
    required ByteData payload,
  });

  /// Deletes steps.
  Future<void> deleteSteps(Set<String> ids);

  /// Makes the course [id] one of the person's favourites at [at], or no
  /// longer one with null: theirs alone.
  Future<void> markStarred(String id, DateTime? at);

  /// Archives the course [id] at [at], or takes it out of the archive with
  /// null: the person's alone (A6).
  Future<void> markArchived(String id, DateTime? at);

  /// Marks the step [id] done on [day], local, or not done with null: the
  /// person's alone.
  Future<void> markDone(String id, DateTime? day);

  /// Fires when a sync brought changes: from the person's other devices, or
  /// from the other members of a shared course.
  Stream<void> get remoteChanges;
}
