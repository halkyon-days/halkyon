import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_license.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// The threads of reports and suggestions [viewer] may see (ADR 0005, rule
/// 6): those on the published studysets [publicIds], and with [mine] those
/// [viewer] wrote, the most recently active first.
///
/// Rows come from people's own synced spaces, which a modified app could
/// fill with anything, so what counts is decided here, as they are read:
/// a thread only from a person with an identity and a public profile whom
/// the author hasn't blocked, never a suggestion on a studyset under "no
/// derivatives"; a reply only from the thread's writer or the author; a
/// decision only from the author. A hidden thread shows to its writer and
/// the author alone.
Future<List<FeedbackView>> gatherFeedback(
  Session session, {
  required UuidValue viewer,
  Set<UuidValue> publicIds = const {},
  bool mine = false,
}) async {
  final viewerSpace = mine ? await _spaceOf(session, viewer) : null;
  // SELECT … FROM "feedback_thread"
  //   WHERE "publicationId" = ANY($1) OR "spaceId" = $2
  final threads = await FeedbackThread.db.find(
    session,
    where: (t) => viewerSpace == null
        ? t.publicationId.inSet(publicIds)
        : t.publicationId.inSet(publicIds) | t.spaceId.equals(viewerSpace),
  );
  if (threads.isEmpty) {
    return const [];
  }
  final threadIds = {for (final thread in threads) thread.id!};

  // The published studysets they are on, with their latest release.
  // SELECT … FROM "published_studyset" WHERE "publicId" = ANY($1)
  final published = {
    for (final studyset in await PublishedStudyset.db.find(
      session,
      where: (t) => t.publicId.inSet({
        for (final thread in threads) thread.publicationId,
      }),
    ))
      studyset.publicId: studyset,
  };
  final latest = <int, StudysetRelease>{};
  // SELECT … FROM "studyset_release" WHERE "publishedStudysetId" = ANY($1)
  for (final release in await StudysetRelease.db.find(
    session,
    where: (t) => t.publishedStudysetId.inSet({
      for (final studyset in published.values) studyset.id!,
    }),
  )) {
    if (release.version > (latest[release.publishedStudysetId]?.version ?? 0)) {
      latest[release.publishedStudysetId] = release;
    }
  }

  // SELECT … FROM "feedback_message" WHERE "threadId" = ANY($1)
  final messages = await FeedbackMessage.db.find(
    session,
    where: (t) => t.threadId.inSet(threadIds),
  );
  // SELECT … FROM "feedback_decision" WHERE "threadId" = ANY($1)
  final decisions = await FeedbackDecision.db.find(
    session,
    where: (t) => t.threadId.inSet(threadIds),
  );

  // Whose each space is: a person's own space bears their id.
  // SELECT … FROM "offline_sync_spaces" WHERE "id" = ANY($1)
  final personOf = {
    for (final space in await OfflineSyncSpace.db.find(
      session,
      where: (t) => t.id.inSet(<int>{
        for (final thread in threads) thread.spaceId!,
        for (final message in messages) message.spaceId!,
        for (final decision in decisions) decision.spaceId!,
      }),
    ))
      space.id!: space.uuidSpaceId,
  };
  final people = {
    ...personOf.values,
    for (final studyset in published.values) studyset.authUserId,
  };
  // Their public profiles, which the instance's register keeps (ADR 0016).
  final profiles = await profilesOf(session, people);
  // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = ANY($1)
  final identifiedPeople = {
    for (final person in await AuthUser.db.find(
      session,
      where: (t) => t.id.inSet(people),
    ))
      if (person.scopeNames.contains(identified.name)) person.id,
  };
  // SELECT … FROM "feedback_block" WHERE "authorId" = ANY($1)
  final blocked = {
    for (final block in await FeedbackBlock.db.find(
      session,
      where: (t) => t.authorId.inSet({
        for (final studyset in published.values) studyset.authUserId,
      }),
    ))
      (block.authorId, block.blockedId),
  };
  // SELECT … FROM "feedback_seen" WHERE "authUserId" = $1
  //   AND "threadId" = ANY($2)
  final seen = {
    for (final row in await FeedbackSeen.db.find(
      session,
      where: (t) => t.authUserId.equals(viewer) & t.threadId.inSet(threadIds),
    ))
      row.threadId: row.seenAt,
  };

  final domain = accountDomain(session.serverpod);
  FeedbackPerson personFor(Profile profile) => FeedbackPerson(
    handle: profile.handle,
    displayName: profile.displayName,
    avatarUrl: profile.avatarUrl,
    agentOf: profile.agentOf,
  );

  final views = <(DateTime, FeedbackView)>[];
  for (final thread in threads) {
    final studyset = published[thread.publicationId];
    final writer = personOf[thread.spaceId];
    final release = studyset == null ? null : latest[studyset.id];
    final payload = _text(thread.payload);
    if (studyset == null ||
        release == null ||
        writer == null ||
        payload == null ||
        !const {'report', 'suggestion'}.contains(thread.kind)) {
      continue;
    }
    final author = studyset.authUserId;
    final writerProfile = profiles[writer];
    final authorProfile = profiles[author];
    if (writerProfile == null ||
        authorProfile == null ||
        !identifiedPeople.contains(writer) ||
        (thread.kind == 'suggestion' && forbidsAdaptations(release.license))) {
      continue;
    }
    final isBlocked = blocked.contains((author, writer));
    final mineToo = writer == viewer;
    final forMe = author == viewer;
    // What a blocked person writes shows to them alone.
    if (isBlocked && !mineToo) {
      continue;
    }

    // The author's decisions, the latest of each pair standing.
    var status = 'open';
    var hidden = false;
    DateTime? decidedAt;
    final ofThread = [
      for (final decision in decisions)
        if (decision.threadId == thread.id &&
            personOf[decision.spaceId] == author)
          decision,
    ]..sort((a, b) => a.id!.uuid.compareTo(b.id!.uuid));
    for (final decision in ofThread) {
      switch (decision.decision) {
        case 'closed' || 'accepted' || 'declined':
          status = decision.decision;
        case 'reopened':
          status = 'open';
        case 'hidden':
          hidden = true;
        case 'shown':
          hidden = false;
      }
      decidedAt = _timeOf(decision.id!);
    }
    if (hidden && !mineToo && !forMe) {
      continue;
    }

    final replies = <FeedbackMessageView>[];
    for (final message
        in messages.where((message) => message.threadId == thread.id).toList()
          ..sort((a, b) => a.id!.uuid.compareTo(b.id!.uuid))) {
      final by = personOf[message.spaceId];
      final text = _text(message.payload);
      if ((by != writer && by != author) || text == null) {
        continue;
      }
      replies.add(
        FeedbackMessageView(
          id: message.id!,
          by: personFor(by == author ? authorProfile : writerProfile),
          fromAuthor: by == author,
          payload: text,
          createdAt: _timeOf(message.id!),
        ),
      );
    }

    final createdAt = _timeOf(thread.id!);
    // What the other side did last: what is new to the viewer.
    final theirs = [
      if (!mineToo) createdAt,
      for (final reply in replies)
        if (reply.fromAuthor != forMe) reply.createdAt,
      if (mineToo && !forMe) ?decidedAt,
    ];
    final lastSeen = seen[thread.id];
    final active = [
      createdAt,
      for (final reply in replies) reply.createdAt,
      ?decidedAt,
    ].reduce((a, b) => a.isAfter(b) ? a : b);
    views.add((
      active,
      FeedbackView(
        threadId: thread.id!,
        publicId: studyset.publicId,
        studysetTitle: release.title,
        location: '$domain/@${authorProfile.handle}/${studyset.slug}',
        kind: thread.kind,
        writer: personFor(writerProfile),
        payload: payload,
        createdAt: createdAt,
        messages: replies,
        status: status,
        hidden: hidden,
        mine: mineToo,
        forMe: forMe,
        unseen:
            (mineToo || forMe) &&
            theirs.any((at) => lastSeen == null || at.isAfter(lastSeen)),
      ),
    ));
  }
  views.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final (_, view) in views) view];
}

/// The threads within shared spaces [viewer] may see (Halkyon's ADR 0044,
/// D44, D46, D47): those in [spaces] (each a space [viewer] is a member
/// of), and with [mine] those [viewer] wrote in any space they are in, the
/// most recently active first.
///
/// Rows come from people's own synced spaces, so what counts is decided
/// here, as with [gatherFeedback]: a thread only of a space kind, naming
/// the space, by someone who is a member now; a reply only from a member;
/// a decision only from a row in the space itself, where the engine lets
/// its Owner and Editors alone write. A hidden thread shows to its writer
/// and the space's Owner and Editors alone. A sealed payload (a private
/// shared studyset's) passes as it is, in base64 with its key and nonce,
/// which the members' devices open.
Future<List<FeedbackView>> gatherSpaceFeedback(
  Session session, {
  required UuidValue viewer,
  required Map<UuidValue, SharedSpaceRole> spaces,
  bool mine = false,
}) async {
  if (spaces.isEmpty) {
    return const [];
  }
  final viewerSpace = mine ? await _spaceOf(session, viewer) : null;
  // SELECT … FROM "feedback_thread" WHERE "kind" = ANY($1)
  //   AND ("publicationId" = ANY($2) OR "spaceId" = $3)
  final threads = await FeedbackThread.db.find(
    session,
    where: (t) =>
        t.kind.inSet(_spaceKinds) &
        (viewerSpace == null
            ? t.publicationId.inSet(spaces.keys.toSet())
            : t.publicationId.inSet(spaces.keys.toSet()) |
                  t.spaceId.equals(viewerSpace)),
  );
  // Only the spaces the viewer is in: another's thread they wrote counts
  // no more once they went.
  final inView = [
    for (final thread in threads)
      if (spaces.containsKey(thread.publicationId)) thread,
  ];
  if (inView.isEmpty) {
    return const [];
  }
  final threadIds = {for (final thread in inView) thread.id!};
  final members = await membersOfSpaces(session, {
    for (final thread in inView) thread.publicationId,
  });

  // SELECT … FROM "feedback_message" WHERE "threadId" = ANY($1)
  final messages = await FeedbackMessage.db.find(
    session,
    where: (t) => t.threadId.inSet(threadIds),
  );
  // SELECT … FROM "feedback_decision" WHERE "threadId" = ANY($1)
  final decisions = await FeedbackDecision.db.find(
    session,
    where: (t) => t.threadId.inSet(threadIds),
  );
  // Whose each space is: a person's own space bears their id, a shared
  // space its own.
  // SELECT … FROM "offline_sync_spaces" WHERE "id" = ANY($1)
  final uuidOf = {
    for (final space in await OfflineSyncSpace.db.find(
      session,
      where: (t) => t.id.inSet(<int>{
        for (final thread in inView) thread.spaceId!,
        for (final message in messages) message.spaceId!,
        for (final decision in decisions) decision.spaceId!,
      }),
    ))
      space.id!: space.uuidSpaceId,
  };
  final profiles = await profilesOf(session, {
    for (final ofSpace in members.values) ...ofSpace.keys,
  });
  // SELECT … FROM "feedback_seen" WHERE "authUserId" = $1
  //   AND "threadId" = ANY($2)
  final seen = {
    for (final row in await FeedbackSeen.db.find(
      session,
      where: (t) => t.authUserId.equals(viewer) & t.threadId.inSet(threadIds),
    ))
      row.threadId: row.seenAt,
  };

  FeedbackPerson personOf(UuidValue person) => switch (profiles[person]) {
    final profile? => FeedbackPerson(
      handle: profile.handle,
      displayName: profile.displayName,
      avatarUrl: profile.avatarUrl,
      agentOf: profile.agentOf,
    ),
    null => FeedbackPerson(handle: '', displayName: ''),
  };

  final views = <(DateTime, FeedbackView)>[];
  for (final thread in inView) {
    final space = thread.publicationId;
    final roles = members[space] ?? const {};
    final writer = uuidOf[thread.spaceId];
    final payload = _passed(thread.payload, sealed: thread.keyId != null);
    if (writer == null || !roles.containsKey(writer) || payload == null) {
      continue;
    }
    bool decides(UuidValue person) => switch (roles[person]) {
      SharedSpaceRole.owner || SharedSpaceRole.editor => true,
      _ => false,
    };
    final mineToo = writer == viewer;
    final forMe = decides(viewer);

    // Decisions written in the space itself, the latest of each pair
    // standing.
    var status = 'open';
    var hidden = false;
    DateTime? decidedAt;
    final ofThread = [
      for (final decision in decisions)
        if (decision.threadId == thread.id && uuidOf[decision.spaceId] == space)
          decision,
    ]..sort((a, b) => a.id!.uuid.compareTo(b.id!.uuid));
    for (final decision in ofThread) {
      switch (decision.decision) {
        case 'closed' || 'accepted' || 'declined':
          status = decision.decision;
        case 'reopened':
          status = 'open';
        case 'hidden':
          hidden = true;
        case 'shown':
          hidden = false;
      }
      decidedAt = _timeOf(decision.id!);
    }
    if (hidden && !mineToo && !forMe) {
      continue;
    }

    final replies = <FeedbackMessageView>[];
    // When others than the viewer replied.
    final othersReplied = <DateTime>[];
    for (final message
        in messages.where((message) => message.threadId == thread.id).toList()
          ..sort((a, b) => a.id!.uuid.compareTo(b.id!.uuid))) {
      final by = uuidOf[message.spaceId];
      final text = _passed(message.payload, sealed: message.keyId != null);
      if (by == null || !roles.containsKey(by) || text == null) {
        continue;
      }
      replies.add(
        FeedbackMessageView(
          id: message.id!,
          by: personOf(by),
          fromAuthor: decides(by),
          payload: text,
          keyId: message.keyId,
          nonce: _base64(message.nonce),
          createdAt: _timeOf(message.id!),
        ),
      );
      if (by != viewer) {
        othersReplied.add(_timeOf(message.id!));
      }
    }

    final createdAt = _timeOf(thread.id!);
    // What others did last: what is new to the viewer.
    final theirs = [
      if (!mineToo) createdAt,
      ...othersReplied,
      if (mineToo && !forMe) ?decidedAt,
    ];
    final lastSeen = seen[thread.id];
    final active = [
      createdAt,
      for (final reply in replies) reply.createdAt,
      ?decidedAt,
    ].reduce((a, b) => a.isAfter(b) ? a : b);
    views.add((
      active,
      FeedbackView(
        threadId: thread.id!,
        publicId: space,
        studysetTitle: '',
        location: '',
        kind: thread.kind,
        writer: personOf(writer),
        payload: payload,
        space: space,
        keyId: thread.keyId,
        nonce: _base64(thread.nonce),
        createdAt: createdAt,
        messages: replies,
        status: status,
        hidden: hidden,
        mine: mineToo,
        forMe: forMe,
        unseen:
            (mineToo || forMe) &&
            theirs.any((at) => lastSeen == null || at.isAfter(lastSeen)),
      ),
    ));
  }
  views.sort((a, b) => b.$1.compareTo(a.$1));
  return [for (final (_, view) in views) view];
}

/// The kinds of thread within a shared space (D46), a draft's too
/// (Halkyon's ADR 0065, D4).
const _spaceKinds = {'space-report', 'space-suggestion', 'space-draft'};

/// A payload as a view passes it: sealed, in base64; readable, its JSON's
/// text; null for a blank one or one that isn't readable as it says.
String? _passed(ByteData payload, {required bool sealed}) => sealed
    ? (payload.lengthInBytes == 0 ? null : _base64(payload))
    : _text(payload);

String? _base64(ByteData? bytes) =>
    bytes == null ? null : base64Encode(Uint8List.sublistView(bytes));

/// The id of [person]'s own space; null while they have none.
Future<int?> _spaceOf(Session session, UuidValue person) async =>
    // SELECT "id" FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
    (await OfflineSyncSpace.db.findFirstRow(
      session,
      where: (t) => t.uuidSpaceId.equals(person),
    ))?.id;

/// When the row [id] (a UUID v7, made by the device that wrote it) was
/// written, in UTC.
DateTime _timeOf(UuidValue id) {
  final hex = id.uuid.replaceAll('-', '');
  return hex[12] == '7'
      ? DateTime.fromMillisecondsSinceEpoch(
          int.parse(hex.substring(0, 12), radix: 16),
          isUtc: true,
        )
      : DateTime.utc(1970);
}

/// A payload's JSON as its text; null for a blank one or one that isn't a
/// JSON object.
String? _text(ByteData payload) {
  if (payload.lengthInBytes == 0) {
    return null;
  }
  try {
    final text = utf8.decode(Uint8List.sublistView(payload));
    return jsonDecode(text) is Map ? text : null;
  } on FormatException {
    return null;
  }
}
