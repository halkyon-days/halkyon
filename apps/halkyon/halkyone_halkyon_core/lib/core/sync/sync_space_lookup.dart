import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [SpaceLookup] on the person's database: the spaces the sync engine says
/// they are a member of, and the rows it holds.
class SyncSpaceLookup(
  final OfflineSyncDatabaseSession _db,

  /// The person, whose personal space has their account's ID.
  final String _person,
) implements SpaceLookup {
  @override
  Future<Map<String, Set<String>>> sharedStudysets() async {
    final person = protocol.UuidValue.withValidation(_person);
    return {
      for (final grant in await OfflineSyncSpaceMembership.memberGrants(
        _db,
        person,
      ))
        if (grant.uuidSpaceId != person)
          grant.uuidSpaceId.uuid: {
            for (final studyset in await protocol.Studyset.db.find(
              _db,
              where: (t) => t.spaceEquals(grant.uuidSpaceId),
            ))
              studyset.id!.uuid,
          },
    };
  }

  @override
  Future<Set<String>> readOnlySpaces() async => {
    for (final grant in await OfflineSyncSpaceMembership.memberGrants(
      _db,
      protocol.UuidValue.withValidation(_person),
    ))
      if (grant.role == OfflineSyncSpaceRole.readOnly) grant.uuidSpaceId.uuid,
  };

  @override
  Future<String?> studysetOfCard(String id) async =>
      (await protocol.Card.db.findById(_db, _uuid(id)))?.studysetId.uuid;

  @override
  Future<String?> studysetOfNote(String id) async =>
      (await protocol.Note.db.findById(_db, _uuid(id)))?.studysetId.uuid;

  @override
  Future<String?> studysetOfPath(String id) async =>
      (await protocol.LearningPath.db.findById(
        _db,
        _uuid(id),
      ))?.studysetId.uuid;

  @override
  Future<String?> pathOfStep(String id) async =>
      (await protocol.LearningPathStep.db.findById(
        _db,
        _uuid(id),
      ))?.pathId.uuid;

  protocol.UuidValue _uuid(String id) => protocol.UuidValue.withValidation(id);
}
