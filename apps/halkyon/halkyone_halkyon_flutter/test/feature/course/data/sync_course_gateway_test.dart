import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:halkyone_halkyon_core/core/sync/sync_space_lookup.dart';
import 'package:halkyone_halkyon_core/feature/course/data/sync_course_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// Courses on Serverpod (ADR 0079, A5; ADR 0084, D15): made in the person's
/// own space, sealed with their own key; shared, moved into a space of its
/// own and sealed with that space's; a favourite and a step's done always
/// the person's own. On the real gateway, over a local database without a
/// server.
void main() {
  final person = const protocol.Uuid().v7obj();
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  final day = DateTime(2026, 12, 21);
  late OfflineSyncDatabaseSession db;
  late SyncService sync;
  late SpaceWrites writes;
  late ContentKeys keys;
  late Privacy privacy;
  late FakeSharedKeysServer keyServer;
  late SharedSpaceKeys spaceKeys;
  late SpaceRouter router;
  late SyncCourseGateway gateway;
  late Set<String> othersOwn;
  late List<String> deletedSpaces;
  late bool unlocked;

  setUp(() async {
    unlocked = true;
    othersOwn = {};
    deletedSpaces = [];
    final folder = await Directory.systemTemp.createTemp('sync_course');
    addTearDown(() => folder.delete(recursive: true));
    db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession('${folder.path}/sync.sqlite', persistentUserId: person);
    // Closed before its folder goes, as Windows deletes no file still open.
    addTearDown(db.close);
    sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    addTearDown(sync.dispose);
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => unlocked ? alice : null,
      seen: ledger,
    );
    final lookup = SyncSpaceLookup(db, person.uuid);
    router = SpaceRouter(lookup);
    writes = SpaceWrites(db, person, placeOf: router.spaceOf);
    keyServer = FakeSharedKeysServer();
    spaceKeys = SharedSpaceKeys(
      SharedKeys(
        keyServer.as(person.uuid),
        KeyPins(MemoryKeyPinStore()),
        keys.cipher,
        me: person.uuid,
      ),
      keys.cipher,
      () async => (await lookup.sharedStudysets()).keys.toSet(),
    );
    privacy = Privacy(db, keys, writes)
      ..spaces = router
      ..spaceKeys = spaceKeys;
    addTearDown(() async {
      await privacy.dispose();
      await spaceKeys.dispose();
      await keys.dispose();
    });
    gateway = SyncCourseGateway(
      db,
      sync,
      privacy,
      writes,
      person.uuid,
      othersOwn: () => othersOwn,
      deleteSpace: (space) async => deletedSpaces.add(space),
    );
  });

  ByteData json(Map<String, Object?> value) => ByteData.sublistView(
    utf8.encode(jsonEncode({'schemaVersion': 1, ...value})),
  );

  Map<String, Object?> read(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  protocol.UuidValue uuid(String id) => protocol.UuidValue.withValidation(id);

  /// A shared space as a sync brings it, the person a member as [role], its
  /// key open here unless [keyed] is false.
  Future<protocol.UuidValue> sharedSpace({
    OfflineSyncSpaceRole role = OfflineSyncSpaceRole.readWrite,
    bool keyed = true,
  }) async {
    await keys.refresh();
    final space = const protocol.Uuid().v7obj();
    // The engine makes a space's row as the first of its rows arrives.
    await db.db.transactionForUser(space, (t) async {
      final row = await protocol.CourseFavourite.db.insertRow(
        db,
        protocol.CourseFavourite(
          courseId: const protocol.Uuid().v7obj(),
          starredAt: DateTime.utc(2026),
        ),
        transaction: t,
      );
      await protocol.CourseFavourite.db.deleteRow(db, row, transaction: t);
    });
    final row = await OfflineSyncSpace.db.findFirstRow(
      db,
      where: (t) => t.uuidSpaceId.equals(space),
    );
    await OfflineSyncSpaceMember.db.insertRow(
      db,
      OfflineSyncSpaceMember(spaceId: row!.id!, userUuid: person, role: role),
    );
    if (keyed) {
      keyServer.addMember(
        space.uuid,
        person.uuid,
        keys: (
          encryption: alice.encryptionPublicKey,
          signing: alice.signingPublicKey,
        ),
      );
      await spaceKeys.newKey(space.uuid);
    }
    router.forget();
    return space;
  }

  /// A course of two steps, the second needing the first.
  Future<({String course, String first, String second})> made() async {
    final course = await gateway.insertCourse(json({'title': 'Cloud'}));
    final first = await gateway.insertStep(
      course,
      'a0',
      json({'needs': <String>[], 'subject': 'Linux'}),
    );
    final second = await gateway.insertStep(
      course,
      'a1',
      json({
        'needs': [first],
        'subject': 'Kubernetes',
      }),
    );
    return (course: course, first: first, second: second);
  }

  group("a course of the person's own", () {
    test('is kept with its steps in their space, sealed with their key and '
        'read back open', () async {
      final (:course, :first, :second) = await made();

      final row = (await gateway.courses()).single;
      expect(row.id, course);
      expect(row.space, person.uuid);
      expect(row.starredAt, isNull);
      expect(row.archivedAt, isNull);
      expect(read(row.payload)['title'], 'Cloud');
      expect(
        {for (final s in await gateway.steps()) s.id: (s.courseId, s.position)},
        {first: (course, 'a0'), second: (course, 'a1')},
      );
      expect(await gateway.sharing(), isEmpty);

      final personal = await privacy.personalKey();
      expect(personal, isNotNull);
      expect((await protocol.Course.db.find(db)).single.keyId, personal);
      expect(
        {for (final s in await protocol.CourseStep.db.find(db)) s.keyId},
        {personal},
      );
      expect((await writes.spacesOf(protocol.Course.t, [uuid(course)])).keys, [
        null,
      ]);
    });

    test('changes its title and its steps; one step deleted takes its mark, '
        'the course the rest', () async {
      final (:course, :first, :second) = await made();
      await gateway.markDone(first, day);
      await gateway.markDone(second, day);
      await gateway.markStarred(course, DateTime.utc(2026, 12, 21, 8));
      await gateway.markArchived(course, DateTime.utc(2026, 12, 21, 9));

      await gateway.updateCourse(course, json({'title': 'Clouds'}));
      await gateway.updateStep(
        second,
        position: 'a2',
        payload: json({'needs': <String>[], 'subject': 'Helm'}),
      );
      expect(
        read((await gateway.courses()).single.payload)['title'],
        'Clouds',
      );
      final changed = (await gateway.steps()).firstWhere((s) => s.id == second);
      expect(changed.position, 'a2');
      expect(read(changed.payload)['subject'], 'Helm');

      await gateway.deleteSteps({first});
      expect([for (final s in await gateway.steps()) s.id], [second]);
      expect(
        [
          for (final d in await protocol.CourseStepDone.db.find(db))
            d.stepId.uuid,
        ],
        [second],
      );

      await gateway.deleteCourse(course);
      expect(await protocol.Course.db.find(db), isEmpty);
      expect(await protocol.CourseStep.db.find(db), isEmpty);
      expect(await protocol.CourseStepDone.db.find(db), isEmpty);
      expect(await protocol.CourseFavourite.db.find(db), isEmpty);
      expect(await protocol.CourseArchived.db.find(db), isEmpty);
      expect(deletedSpaces, isEmpty);
    });

    test('a mark is set anew and taken away; of two made at once, the latest '
        'counts', () async {
      final (:course, :first, second: _) = await made();
      final early = DateTime.utc(2026, 12, 20);
      final late = DateTime.utc(2026, 12, 21);
      await gateway.markStarred(course, early);
      await gateway.markStarred(course, late);
      expect(await protocol.CourseFavourite.db.find(db), hasLength(1));
      // another device's, made at once
      await protocol.CourseFavourite.db.insertRow(
        db,
        protocol.CourseFavourite(courseId: uuid(course), starredAt: early),
      );
      expect((await gateway.courses()).single.starredAt, late);
      await gateway.markStarred(course, null);
      expect((await gateway.courses()).single.starredAt, isNull);

      await gateway.markArchived(course, early);
      await gateway.markArchived(course, late);
      expect(await protocol.CourseArchived.db.find(db), hasLength(1));
      await protocol.CourseArchived.db.insertRow(
        db,
        protocol.CourseArchived(courseId: uuid(course), archivedAt: early),
      );
      expect((await gateway.courses()).single.archivedAt, late);
      await gateway.markArchived(course, null);
      expect((await gateway.courses()).single.archivedAt, isNull);

      await gateway.markDone(first, day);
      expect(
        (await gateway.steps()).firstWhere((s) => s.id == first).done,
        day,
      );
      await gateway.markDone(first, null);
      expect(
        (await gateway.steps()).firstWhere((s) => s.id == first).done,
        isNull,
      );
    });

    test('a step of no course here is refused; a change of what is gone does '
        'nothing', () async {
      final gone = const protocol.Uuid().v7();
      await expectLater(
        gateway.insertStep(gone, 'a0', json({})),
        throwsArgumentError,
      );
      await gateway.updateCourse(gone, json({}));
      await gateway.updateStep(gone, position: 'a0', payload: json({}));
      await gateway.deleteSteps({gone});
      await gateway.deleteCourse(gone);
      expect(await protocol.Course.db.find(db), isEmpty);
      expect(await protocol.CourseStep.db.find(db), isEmpty);
    });
  });

  group('shared', () {
    test('a course moves whole into the space, sealed with its key, its needs '
        'and marks along, and nothing stays behind', () async {
      final old = await made();
      await gateway.markDone(old.first, day);
      await gateway.markStarred(old.course, DateTime.utc(2026, 12, 21));
      await gateway.markArchived(old.course, DateTime.utc(2026, 12, 20));
      final space = await sharedSpace();

      final moved = await gateway.moveInto(old.course, space.uuid);

      expect(moved, isNot(old.course));
      final course = (await gateway.courses()).single;
      expect(course.id, moved);
      expect(course.space, space.uuid);
      expect(course.starredAt, DateTime.utc(2026, 12, 21));
      expect(course.archivedAt, DateTime.utc(2026, 12, 20));
      expect(read(course.payload)['title'], 'Cloud');
      final [first, second] = (await gateway.steps())
        ..sort((a, b) => a.position.compareTo(b.position));
      expect({first.courseId, second.courseId}, {moved});
      expect({old.first, old.second}.contains(first.id), isFalse);
      expect(read(second.payload)['needs'], [first.id]);
      expect(first.done, day);
      expect(second.done, isNull);
      expect(await gateway.sharing(), {
        moved: (space: space.uuid, viewOnly: false, owned: true),
      });

      final key = spaceKeys.latestOf(space.uuid)!.value;
      expect((await protocol.Course.db.find(db)).single.keyId, key);
      expect(
        {for (final s in await protocol.CourseStep.db.find(db)) s.keyId},
        {key},
      );
      expect(
        await writes.spacesOf(protocol.CourseStep.t, [
          uuid(first.id),
          uuid(second.id),
        ]),
        {
          space.uuid: {uuid(first.id), uuid(second.id)},
        },
      );
      // the marks stay the person's own, unseen by the space's members
      final done = await protocol.CourseStepDone.db.find(db);
      expect(
        (await writes.spacesOf(protocol.CourseStepDone.t, [
          for (final d in done) d.id!,
        ])).keys,
        [null],
      );
    });

    test('without the key of the space nothing moves, and nothing is '
        'written', () async {
      final old = await made();
      final space = await sharedSpace(keyed: false);

      await expectLater(
        gateway.moveInto(old.course, space.uuid),
        throwsA(
          isA<PrivacyRefused>().having(
            (r) => r.reason,
            'reason',
            PrivacyRefusal.spaceKeyMissing,
          ),
        ),
      );
      expect([for (final c in await gateway.courses()) c.id], [old.course]);
      expect(await gateway.steps(), hasLength(2));
    });

    test("an Editor's new step goes in its space under its key; deleting the "
        'course deletes the space for everyone', () async {
      final old = await made();
      final space = await sharedSpace();
      final moved = await gateway.moveInto(old.course, space.uuid);

      final step = await gateway.insertStep(moved, 'b0', json({'needs': []}));
      expect(
        (await protocol.CourseStep.db.findById(db, uuid(step)))!.keyId,
        spaceKeys.latestOf(space.uuid)!.value,
      );
      expect(
        (await writes.spacesOf(protocol.CourseStep.t, [uuid(step)])).keys,
        [space.uuid],
      );

      await gateway.markStarred(moved, DateTime.utc(2026));
      await gateway.markArchived(moved, DateTime.utc(2026));
      await gateway.deleteCourse(moved);
      expect(deletedSpaces, [space.uuid]);
      expect(await gateway.courses(), isEmpty);
      expect(await gateway.steps(), isEmpty);
      expect(await gateway.sharing(), isEmpty);
      expect(await protocol.CourseFavourite.db.find(db), isEmpty);
      expect(await protocol.CourseArchived.db.find(db), isEmpty);
    });

    test("a Viewer changes nothing of someone else's course, but marks it "
        'their own way', () async {
      final old = await made();
      final space = await sharedSpace();
      final moved = await gateway.moveInto(old.course, space.uuid);
      final step = (await gateway.steps()).first.id;
      // from now on they only read there, and someone else owns it
      final member = (await OfflineSyncSpaceMember.db.find(db)).firstWhere(
        (m) => m.userUuid == person && m.role == OfflineSyncSpaceRole.readWrite,
      );
      await OfflineSyncSpaceMember.db.updateRow(
        db,
        member.copyWith(role: OfflineSyncSpaceRole.readOnly),
      );
      othersOwn = {space.uuid};
      expect(await gateway.sharing(), {
        moved: (space: space.uuid, viewOnly: true, owned: false),
      });

      for (final write in [
        () => gateway.updateCourse(moved, json({'title': 'Mine'})),
        () => gateway.insertStep(moved, 'c0', json({})),
        () => gateway.updateStep(step, position: 'z', payload: json({})),
        () => gateway.deleteSteps({step}),
      ]) {
        await expectLater(write(), throwsA(anything));
      }
      expect(
        read((await gateway.courses()).single.payload)['title'],
        'Cloud',
      );
      expect(await gateway.steps(), hasLength(2));

      await gateway.markDone(step, day);
      expect(
        (await gateway.steps()).firstWhere((s) => s.id == step).done,
        day,
      );
      await gateway.markArchived(moved, day);
      expect((await gateway.courses()).single.archivedAt, day.toUtc());
      // nor is the space, not theirs, deleted
      await expectLater(gateway.deleteCourse(moved), throwsStateError);
      expect(deletedSpaces, isEmpty);
    });
  });

  test('a readable row nobody signed is left out once the person has a key, '
      'and never written over', () async {
    final (:course, first: _, second: _) = await made();
    // seals what is the person's and remembers that it did
    await privacy.maintain();
    await protocol.Course.db.insertRow(
      db,
      protocol.Course(payload: json({'title': 'Made up'})),
    );
    await protocol.CourseStep.db.insertRow(
      db,
      protocol.CourseStep(
        courseId: uuid(course),
        position: 'a9',
        payload: json({'subject': 'Made up'}),
      ),
    );

    expect([for (final c in await gateway.courses()) c.id], [course]);
    expect(await gateway.steps(), hasLength(2));
  });

  test("a row sealed with a shared space's key never leads the person's own "
      'course to that key', () async {
    final (:course, first: _, second: _) = await made();
    await gateway.courses();
    final space = await sharedSpace();
    final key = spaceKeys.latestOf(space.uuid)!.value;
    final row = (await protocol.Course.db.find(db)).single;
    // what a member of that space and the instance could make together
    final e = privacy.seal(
      json({'title': 'Planted'}),
      keyId: key,
      table: 'course',
      id: course,
      bound: '',
    );
    await protocol.Course.db.updateRow(
      db,
      row.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
    );
    await gateway.courses();

    await gateway.updateCourse(course, json({'title': 'Secret'}));

    expect(
      (await protocol.Course.db.find(db)).single.keyId,
      await privacy.personalKey(),
    );
  });

  test('a device without the keys of an account that has them writes '
      'none', () async {
    final (:course, first: _, second: _) = await made();
    await privacy.dispose();
    unlocked = false;
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final locked = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => null,
      seen: ledger,
    );
    addTearDown(locked.dispose);
    final there = SyncCourseGateway(
      db,
      sync,
      Privacy(db, locked, writes)..spaces = router,
      writes,
      person.uuid,
      othersOwn: () => othersOwn,
      deleteSpace: (space) async => deletedSpaces.add(space),
    );

    expect(await there.courses(), isEmpty);
    await expectLater(
      there.insertCourse(json({'title': 'Open'})),
      throwsA(isA<PrivacyRefused>()),
    );
    await expectLater(
      there.updateCourse(course, json({'title': 'Open'})),
      throwsA(isA<PrivacyRefused>()),
    );
    expect(await protocol.Course.db.find(db), hasLength(1));
  });
}
