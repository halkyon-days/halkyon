import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';

/// A studyset's row as the device's database stores it: the payload, and the
/// columns that change on their own (ADR 0004). Whether it is private (ADR
/// 0019): its payload is opened with its tree's key, and `locked` where
/// that key doesn't open on this device, its payload then blank;
/// `fullyPrivate` while nothing in its tree was left readable or unsealed;
/// `keysHere` where this device holds the account's keys.
/// Where a shared studyset is: its space, and whether the person only views
/// it there (a Viewer).
typedef StudysetSharing = ({String space, bool viewOnly});

typedef StudysetRow = ({
  String id,
  ByteData payload,
  String? parentId,
  String position,
  DateTime? archivedAt,
  DateTime? deletedAt,
  DateTime? starredAt,
  DateTime? updatedAt,
  bool isPrivate,
  bool fullyPrivate,
  bool locked,
  bool keysHere,
});

/// The boundary to the studysets in this person's local, synced database.
/// Tests replace it with a fake.
///
/// Every update writes only its own column and `updatedAt`, which says when
/// the change was made, so a change of another column on another device
/// survives the merge (ADR 0001, rule 1).
abstract interface class StudysetGateway() {
  /// All studysets on this device, oldest first.
  Future<List<StudysetRow>> all();

  /// The studysets in shared spaces (Halkyon's ADR 0044), by id: the space
  /// each is in, and whether the person only views it there.
  Future<Map<String, StudysetSharing>> sharing();

  /// Stores a new studyset, made at [updatedAt], inside [parentId] (or at
  /// the top level) at [position] among its siblings, and returns its id, a
  /// UUID v7 made on the device, or [id] where given (a top studyset placed
  /// in a shared space before it is written, Halkyon's ADR 0044, D24).
  /// Inside a private tree it is private too; at the top level it is
  /// private where this device holds the account's keys (ADR 0019).
  Future<String> insert(
    ByteData payload,
    DateTime updatedAt, {
    String? parentId,
    String position = 'a0',
    String? id,
  });

  /// Makes the top-level studyset [id] private, with everything inside it,
  /// sealed with a new key, or readable again (ADR 0019); how many of its
  /// rows couldn't be opened to do so, which stay as they were.
  Future<int> setPrivate(String id, {required bool private});

  /// Whether this device can make a studyset private: it holds the
  /// account's keys (ADR 0019, D8).
  bool get canMakePrivate;

  /// The edits in the private studyset [id] written readable without the
  /// account's signature, each with what it says; locked until taken in.
  Future<List<UnsignedEdit>> unsignedEditsOf(String id);

  /// Seals exactly the edits [listed] ([unsignedEditsOf]) as the person's,
  /// each only while it says what was listed.
  Future<int> adoptUnsignedEdits(String id, List<UnsignedEdit> listed);

  /// Whether the account has keys this device doesn't hold: it writes
  /// nothing here that would be private, new studysets among them (the
  /// reading of 22 Oct).
  bool get keysMissing;

  /// Replaces a studyset's payload, as of [updatedAt].
  Future<void> updatePayload(String id, ByteData payload, DateTime updatedAt);

  /// Sets or clears when a studyset was starred, as of [updatedAt].
  Future<void> updateStarredAt(
    String id,
    DateTime? starredAt,
    DateTime updatedAt,
  );

  /// Moves a studyset into [parentId] (or to the top level) at [position]
  /// among its new siblings, as of [updatedAt].
  Future<void> updateParent(
    String id,
    String? parentId,
    String position,
    DateTime updatedAt,
  );

  /// Moves a studyset to [position] among its siblings, as of [updatedAt].
  Future<void> updatePosition(String id, String position, DateTime updatedAt);

  /// Sets or clears when a studyset was archived, as of [updatedAt].
  Future<void> updateArchivedAt(
    String id,
    DateTime? archivedAt,
    DateTime updatedAt,
  );

  /// Sets or clears when a studyset was deleted, as of [updatedAt]: it
  /// waits in Recently deleted until then.
  Future<void> updateDeletedAt(
    String id,
    DateTime? deletedAt,
    DateTime updatedAt,
  );

  /// Deletes a studyset's row.
  Future<void> delete(String id);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
