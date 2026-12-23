import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/core/sealed/space_router.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [RowSpaceLookup] on the person's database (ADR 0052, D15): the space the
/// sync engine stores each row of the tables a shared project spans in,
/// and the shared spaces the engine says the person is a member of.
class SyncRowSpaceLookup(
  final OfflineSyncDatabaseSession _db,

  /// The person, whose own space has their account's ID.
  final String _person,
) implements RowSpaceLookup {
  @override
  Future<String?> storedIn(String table, String id) async {
    final uuid = protocol.UuidValue.withValidation(id);
    // Whether the row is kept in [space], or at all where null. Reads strip
    // the row's local space, so each shared space is asked in turn.
    final Future<bool> Function(protocol.UuidValue? space)? keptIn =
        switch (table) {
          'project' =>
            (space) async =>
                await protocol.Project.db.findFirstRow(
                  _db,
                  where: (t) => space == null
                      ? t.id.equals(uuid)
                      : t.id.equals(uuid) & t.spaceEquals(space),
                ) !=
                null,
          'section' =>
            (space) async =>
                await protocol.Section.db.findFirstRow(
                  _db,
                  where: (t) => space == null
                      ? t.id.equals(uuid)
                      : t.id.equals(uuid) & t.spaceEquals(space),
                ) !=
                null,
          'task' =>
            (space) async =>
                await protocol.Task.db.findFirstRow(
                  _db,
                  where: (t) => space == null
                      ? t.id.equals(uuid)
                      : t.id.equals(uuid) & t.spaceEquals(space),
                ) !=
                null,
          'task_comment' =>
            (space) async =>
                await protocol.TaskComment.db.findFirstRow(
                  _db,
                  where: (t) => space == null
                      ? t.id.equals(uuid)
                      : t.id.equals(uuid) & t.spaceEquals(space),
                ) !=
                null,
          'attachment' =>
            (space) async =>
                await protocol.Attachment.db.findFirstRow(
                  _db,
                  where: (t) => space == null
                      ? t.id.equals(uuid)
                      : t.id.equals(uuid) & t.spaceEquals(space),
                ) !=
                null,
          // The person's own tables: labels, filters, settings, keys.
          _ => null,
        };
    if (keptIn == null) {
      return _person;
    }
    if (!await keptIn(null)) {
      return null;
    }
    for (final space in await sharedSpaces()) {
      if (await keptIn(protocol.UuidValue.withValidation(space))) {
        return space;
      }
    }
    return _person;
  }

  @override
  Future<Map<String, String>> sharedProjects() async => {
    for (final space in await sharedSpaces())
      for (final project in await protocol.Project.db.find(
        _db,
        where: (t) => t.spaceEquals(protocol.UuidValue.withValidation(space)),
      ))
        project.id!.uuid: space,
  };

  /// The shared spaces the person is a member of, by the engine's grants;
  /// their own left out.
  @override
  Future<Set<String>> viewOnly() async => {
    for (final grant in await OfflineSyncSpaceMembership.memberGrants(
      _db,
      protocol.UuidValue.withValidation(_person),
    ))
      if (grant.role == OfflineSyncSpaceRole.readOnly) grant.uuidSpaceId.uuid,
  };

  Future<Set<String>> sharedSpaces() async {
    final person = protocol.UuidValue.withValidation(_person);
    return {
      for (final grant in await OfflineSyncSpaceMembership.memberGrants(
        _db,
        person,
      ))
        if (grant.uuidSpaceId != person) grant.uuidSpaceId.uuid,
    };
  }
}

/// The space a gateway writes the new [row] in (`SpaceWrites.placeOf`):
/// where its repository placed it, if it is a row of the tables a shared
/// project spans; else, and unplaced, the person's own (null).
protocol.UuidValue? placedSpaceOf(SpaceRouter spaces, Object row) =>
    switch (row) {
      protocol.Project(:final id?) ||
      protocol.Section(:final id?) ||
      protocol.Task(:final id?) ||
      protocol.TaskComment(:final id?) ||
      protocol.Attachment(:final id?) => switch (spaces.takePlaced(id.uuid)) {
        final space? => protocol.UuidValue.withValidation(space),
        null => null,
      },
      _ => null,
    };
