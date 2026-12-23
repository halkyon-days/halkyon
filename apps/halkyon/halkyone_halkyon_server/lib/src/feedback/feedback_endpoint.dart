import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/feedback/feedback_gather.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// A file's SHA-256 as content names it.
final _sha256 = RegExp(r'^[0-9a-f]{64}$');

/// The reports and suggestions on a published studyset (ADR 0005, rule 6),
/// for everyone signed in to read: they are public, but for those its author
/// hid. Writing them is the sync engine's: each person writes in their own
/// space.
class FeedbackEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The threads on the published studyset [publicId] the caller may see,
  /// the most recently active first.
  Future<List<FeedbackView>> threadsOf(
    Session session,
    UuidValue publicId,
  ) => gatherFeedback(
    session,
    viewer: session.authenticated!.authUserId,
    publicIds: {publicId},
  );

  /// The suggestions and reports within the shared space [space] (Halkyon's
  /// ADR 0044, D46, D47), for its members alone, the most recently active
  /// first. Throws [NotFoundException] for anyone else, as for a space that
  /// doesn't exist.
  Future<List<FeedbackView>> threadsInSpace(
    Session session,
    UuidValue space,
  ) async {
    final viewer = session.authenticated!.authUserId;
    final role = (await sharedSpacesOf(session, viewer))[space];
    if (role == null) {
      throw NotFoundException(what: 'space');
    }
    return await gatherSpaceFeedback(
      session,
      viewer: viewer,
      spaces: {space: role},
    );
  }

  /// The file [assetId] that the draft [threadId] brings, its pack or a
  /// file of its own (Halkyon's ADR 0065, D15), for a member of the shared
  /// space it is in: an asset row in its writer's own space, the writer
  /// still a member, sealed with one of the space's keys where the draft is
  /// sealed, else named by its readable payload. Throws [NotFoundException]
  /// for anyone else, any other thread or file, and a file not uploaded.
  Future<ByteData> draftFile(
    Session session,
    UuidValue threadId,
    UuidValue assetId,
  ) async {
    final viewer = session.authenticated!.authUserId;
    // SELECT … FROM "feedback_thread" WHERE "id" = $1
    final thread = await FeedbackThread.db.findById(session, threadId);
    if (thread == null ||
        thread.kind != 'space-draft' ||
        (await sharedSpacesOf(session, viewer))[thread.publicationId] == null) {
      throw NotFoundException(what: 'file');
    }
    // SELECT … FROM "offline_sync_spaces" WHERE "id" = $1
    final writer = (await OfflineSyncSpace.db.findById(
      session,
      thread.spaceId!,
    ))?.uuidSpaceId;
    // SELECT … FROM "asset" WHERE "id" = $1 (tombstones hidden)
    final asset = await Asset.db.findById(session, assetId);
    if (writer == null ||
        asset == null ||
        asset.spaceId != thread.spaceId ||
        (await sharedSpacesOf(session, writer))[thread.publicationId] == null ||
        !(thread.keyId == null
            ? await _draftNamesFile(session, thread, assetId)
            : _isKeyOf(asset.keyId, thread.publicationId))) {
      throw NotFoundException(what: 'file');
    }
    final path = assetPath(writer, asset.sha256);
    if (!await session.storage.fileExists(
      storageId: assetStorage,
      path: path,
    )) {
      throw NotFoundException(what: 'file');
    }
    return await session.storage.retrieveFile(
      storageId: assetStorage,
      path: path,
    );
  }

  /// Whether [keyId] is a key of the shared [space]: its ID names the space
  /// (`h1.<space>.<made at>.<nonce>`, halkyone_content's `SpaceKeyId`).
  static bool _isKeyOf(String? keyId, UuidValue space) => switch (keyId?.split(
    '.',
  )) {
    ['h1', final named, final madeAt, final nonce] =>
      named == space.uuid && int.tryParse(madeAt) != null && nonce.isNotEmpty,
    _ => false,
  };

  /// Whether the readable draft [thread] names the asset [assetId]: its
  /// own payload, or a revision of it (D8), a reply its writer wrote in
  /// their own space.
  static Future<bool> _draftNamesFile(
    Session session,
    FeedbackThread thread,
    UuidValue assetId,
  ) async {
    if (_draftNames(thread.payload, assetId)) {
      return true;
    }
    // SELECT … FROM "feedback_message" WHERE "threadId" = $1
    //   AND "spaceId" = $2 (tombstones hidden)
    final revisions = await FeedbackMessage.db.find(
      session,
      where: (t) =>
          t.threadId.equals(thread.id) & t.spaceId.equals(thread.spaceId),
    );
    return revisions.any(
      (revision) =>
          revision.keyId == null && _draftNames(revision.payload, assetId),
    );
  }

  /// Whether a readable draft's [payload] names the asset [assetId], as its
  /// pack or among its files.
  static bool _draftNames(ByteData payload, UuidValue assetId) {
    try {
      return switch (jsonDecode(utf8.decode(Uint8List.sublistView(payload)))) {
        {
          'draft': {
            'pack': final String pack,
            'files': final List<Object?> files,
          },
        } =>
          pack == assetId.uuid || files.contains(assetId.uuid),
        _ => false,
      };
    } on FormatException {
      return false;
    }
  }
}

/// The person's inbox of reports and suggestions: those on their published
/// studysets and those they wrote, and what an author does about the people
/// who write. For people with an identity: anything involving other people
/// needs it.
class InboxEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// The threads on the caller's published studysets and those they wrote,
  /// and within the shared spaces they decide in, as an Owner or Editor,
  /// and those they wrote there (Halkyon's ADR 0044, D46), the most
  /// recently active first.
  Future<List<FeedbackView>> inbox(Session session) async {
    final person = session.authenticated!.authUserId;
    // SELECT "publicId" FROM "published_studyset" WHERE "authUserId" = $1
    final mine = {
      for (final studyset in await PublishedStudyset.db.find(
        session,
        where: (t) => t.authUserId.equals(person),
      ))
        studyset.publicId,
    };
    final published = await gatherFeedback(
      session,
      viewer: person,
      publicIds: mine,
      mine: true,
    );
    final inSpaces = [
      for (final view in await gatherSpaceFeedback(
        session,
        viewer: person,
        spaces: await sharedSpacesOf(session, person),
        mine: true,
      ))
        if (view.mine || view.forMe) view,
    ];
    if (inSpaces.isEmpty) {
      return published;
    }
    // Both the most recently active first, by when each was last active.
    return [...published, ...inSpaces]..sort(
      (a, b) => _lastActive(b).compareTo(_lastActive(a)),
    );
  }

  /// When [view] was last active: written or replied to. A decision's time
  /// isn't in the view, so the merged inbox orders by the others alone.
  static DateTime _lastActive(FeedbackView view) => [
    view.createdAt,
    for (final message in view.messages) message.createdAt,
  ].reduce((a, b) => a.isAfter(b) ? a : b);

  /// How many threads of the inbox have something new.
  Future<int> unseen(Session session) async =>
      (await inbox(session)).where((thread) => thread.unseen).length;

  /// Records that the caller has read the thread [threadId] as it is now.
  Future<void> markSeen(Session session, UuidValue threadId) async {
    final person = session.authenticated!.authUserId;
    final now = clock.now().toUtc();
    // INSERT INTO "feedback_seen" … ON CONFLICT: the row is the person's.
    await session.db.transaction((transaction) async {
      final row = await FeedbackSeen.db.findFirstRow(
        session,
        where: (t) => t.authUserId.equals(person) & t.threadId.equals(threadId),
        transaction: transaction,
      );
      if (row == null) {
        await FeedbackSeen.db.insertRow(
          session,
          FeedbackSeen(authUserId: person, threadId: threadId, seenAt: now),
          transaction: transaction,
        );
      } else {
        await FeedbackSeen.db.updateRow(
          session,
          row.copyWith(seenAt: now),
          transaction: transaction,
        );
      }
    });
  }

  /// Keeps the person with [handle] from writing on the caller's published
  /// studysets: what they wrote there, and write, shows to them alone.
  /// Throws [NotFoundException] for a handle nobody has; at most 30 an hour
  /// with the caller's other answers about handles, as checking one
  /// (`ProfileRefusal.tooManyHandleChecks`).
  Future<void> block(Session session, String handle) async {
    final author = session.authenticated!.authUserId;
    final blocked = await _personOf(session, handle);
    if (blocked == author) {
      return;
    }
    // SELECT … FROM "feedback_block" WHERE "authorId" = $1 AND "blockedId" = $2
    if (await FeedbackBlock.db.findFirstRow(
          session,
          where: (t) => t.authorId.equals(author) & t.blockedId.equals(blocked),
        ) ==
        null) {
      await FeedbackBlock.db.insertRow(
        session,
        FeedbackBlock(
          authorId: author,
          blockedId: blocked,
          createdAt: clock.now().toUtc(),
        ),
      );
    }
  }

  /// Lets the person with [handle] write on the caller's published
  /// studysets again; counted as [block] is.
  Future<void> unblock(Session session, String handle) async {
    final author = session.authenticated!.authUserId;
    final blocked = await _personOf(session, handle);
    // DELETE FROM "feedback_block" WHERE "authorId" = $1 AND "blockedId" = $2
    await FeedbackBlock.db.deleteWhere(
      session,
      where: (t) => t.authorId.equals(author) & t.blockedId.equals(blocked),
    );
  }

  /// The handles of the people the caller blocked.
  Future<List<String>> blockedPeople(Session session) async {
    final author = session.authenticated!.authUserId;
    // SELECT … FROM "feedback_block" WHERE "authorId" = $1
    final blocked = {
      for (final block in await FeedbackBlock.db.find(
        session,
        where: (t) => t.authorId.equals(author),
      ))
        block.blockedId,
    };
    // Their handles, from the instance's register (ADR 0016), in the order
    // of their lower case.
    return [
      for (final profile in (await profilesOf(session, blocked)).values)
        profile.handle,
    ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  /// The file [sha256] that the suggestion [threadId] names, for the author
  /// of the studyset it is on, to take it into their own: from its writer's
  /// files. Throws [NotFoundException] for anyone else, a thread that names
  /// no such file, or a file not uploaded.
  Future<ByteData> file(
    Session session,
    UuidValue threadId,
    String sha256,
  ) async {
    final author = session.authenticated!.authUserId;
    if (!_sha256.hasMatch(sha256)) {
      throw NotFoundException(what: 'file');
    }
    // SELECT … FROM "feedback_thread" WHERE "id" = $1
    final thread = await FeedbackThread.db.findById(session, threadId);
    // SELECT … FROM "published_studyset" WHERE "publicId" = $1
    final studyset = thread == null
        ? null
        : await PublishedStudyset.db.findFirstRow(
            session,
            where: (t) => t.publicId.equals(thread.publicationId),
          );
    if (thread == null ||
        studyset?.authUserId != author ||
        !_names(thread.payload, sha256)) {
      throw NotFoundException(what: 'file');
    }
    // SELECT "uuidSpaceId" FROM "offline_sync_spaces" WHERE "id" = $1
    final writer = (await OfflineSyncSpace.db.findById(
      session,
      thread.spaceId!,
    ))?.uuidSpaceId;
    final path = writer == null ? null : assetPath(writer, sha256);
    if (path == null ||
        !await session.storage.fileExists(
          storageId: assetStorage,
          path: path,
        )) {
      throw NotFoundException(what: 'file');
    }
    return await session.storage.retrieveFile(
      storageId: assetStorage,
      path: path,
    );
  }

  /// The person with [handle]; throws [NotFoundException] for none. Counted
  /// with the caller's other answers about handles (`countHandleCheck`),
  /// since whose a handle is tells that an account has it, while handles
  /// stay hidden until their people go public (ADR 0020, D5).
  Future<UuidValue> _personOf(Session session, String handle) async {
    await countHandleCheck(
      session,
      asker: session.authenticated!.authUserId.uuid,
      network: networkOf(session),
    );
    return await personWithHandle(session, handle.trim()) ??
        (throw NotFoundException(what: 'person'));
  }

  /// Whether the thread's [payload] names the file [sha256] among those of
  /// its proposed content (`files`).
  static bool _names(ByteData payload, String sha256) {
    try {
      return switch (jsonDecode(utf8.decode(Uint8List.sublistView(payload)))) {
        {'files': final List<Object?> files} => files.any(
          (file) => file is Map && file['sha256'] == sha256,
        ),
        _ => false,
      };
    } on FormatException {
      return false;
    }
  }
}
