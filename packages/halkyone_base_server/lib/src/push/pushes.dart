import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/push/push_config.dart';
import 'package:halkyone_base_server/src/push/push_target.dart';
import 'package:halkyone_base_server/src/push/web_push_crypto.dart';
import 'package:serverpod/serverpod.dart';

/// The time between two pushes to a device (Halkyon's ADR 0054, D2).
const pushInterval = Duration(minutes: 1);

/// How long a distributor keeps a push for a device it can't reach.
const _timeToLive = Duration(days: 1);

/// The channel of [person]'s running apps (Halkyon's ADR 0054, D12).
String changesChannelOf(UuidValue person) =>
    'halkyone_base.changes.${person.uuid}';

/// Tells the devices of [space]'s members that rows were stored there
/// (Halkyon's ADR 0054, D2): all but the one whose session [fromSession]
/// wrote them; [by]'s alone where [space] is no shared space, being their
/// own. Their running apps hear it at once over their own stream (D12),
/// whether or not the instance pushes. A device pushed to within the last
/// minute gets the push once the minute is up, all changes meanwhile in
/// one. A host calls it from `configureOfflineSync`'s `onMergeSuccess` on a
/// received merge (ADR 0084), without waiting for it.
Future<void> pushSpaceChanged(
  Session session,
  UuidValue space, {
  required UuidValue by,
  UuidValue? fromSession,
}) async {
  // SELECT "authUserId" FROM "shared_space_member" WHERE "sharedSpaceId" = $1
  final shared = <UuidValue>{
    for (final member in await SharedSpaceMember.db.find(
      session,
      where: (t) => t.sharedSpaceId.equals(space),
    ))
      member.authUserId,
  };
  final members = shared.isEmpty ? {by} : shared;
  for (final member in members) {
    await session.messages.postMessage(
      changesChannelOf(member),
      SpaceChange(fromSession: fromSession),
    );
  }
  final settings = pushSettingsOf(session.serverpod);
  if (settings == null) {
    return;
  }
  // SELECT * FROM "push_address"
  //   WHERE "authUserId" IN (…) AND "sessionId" <> $1
  final addresses = await PushAddress.db.find(
    session,
    where: (t) {
      final ofMembers = t.authUserId.inSet(members);
      return fromSession == null
          ? ofMembers
          : ofMembers & t.sessionId.notEquals(fromSession);
    },
  );
  final now = clock.now().toUtc();
  await Future.wait([
    for (final address in addresses)
      if (address.pushedAt case final pushedAt?
          when now.isBefore(pushedAt.add(pushInterval)))
        _wait(
          session.serverpod,
          settings,
          address.id!,
          pushedAt.add(pushInterval).difference(now),
        )
      else
        _push(session, settings, address),
  ]);
}

/// Pushes to [id] once [delay] passed, unless it waits already.
Future<void> _wait(
  Serverpod pod,
  PushSettings settings,
  UuidValue id,
  Duration delay,
) async {
  if (!settings.waiting.add(id)) {
    return;
  }
  Future<void> run(Session session) async {
    settings.waiting.remove(id);
    // SELECT * FROM "push_address" WHERE "id" = $1
    final address = await PushAddress.db.findById(session, id);
    if (address != null) {
      await _push(session, settings, address);
    }
  }

  final schedule = settings.schedule;
  if (schedule != null) {
    schedule(delay, run);
    return;
  }
  Timer(delay, () async {
    final session = await pod.createSession(enableLogging: false);
    try {
      await run(session);
    } finally {
      await session.close();
    }
  });
}

/// Pushes to [address] now; forgets it where its distributor answers that
/// it is gone for good.
Future<void> _push(
  Session session,
  PushSettings settings,
  PushAddress address,
) async {
  // UPDATE "push_address" SET "pushedAt" = $1 WHERE "id" = $2
  await PushAddress.db.updateRow(
    session,
    address.copyWith(pushedAt: clock.now().toUtc()),
    columns: (t) => [t.pushedAt],
  );
  final uri = Uri.parse(address.address);
  try {
    final at = await checkedPushTarget(
      uri,
      allowedHosts: settings.distributors,
      resolve: settings.resolve,
    );
    final status = await settings.sender.post(
      uri,
      at: at,
      headers: {
        'Content-Type': 'application/octet-stream',
        'Content-Encoding': 'aes128gcm',
        'TTL': '${_timeToLive.inSeconds}',
        // A distributor keeps one push of a topic: later ones replace it.
        'Topic': 'sync',
        'Authorization': vapidAuthorization(
          endpoint: uri,
          subject: settings.subject,
          keys: settings.vapid,
        ),
      },
      body: encryptWebPush(
        utf8.encode(jsonEncode({'instance': settings.subject})),
        uaPublic: _bytes(address.p256dh),
        authSecret: _bytes(address.auth),
      ),
    );
    if (status == 404 || status == 410) {
      // DELETE FROM "push_address" WHERE "id" = $1
      await PushAddress.db.deleteRow(session, address);
    } else if (status >= 300) {
      session.log('A push was answered $status.', level: LogLevel.info);
    }
  } on PushAddressRefusedException catch (refusal) {
    session.log(
      'A push address is refused now: ${refusal.reason.name}.',
      level: LogLevel.warning,
    );
    // A push fails as its distributor's server does; the next change tries
    // again.
  } catch (err) {
    session.log('A push failed: ${err.runtimeType}.', level: LogLevel.info);
  }
}

/// Deletes the push addresses of sessions that ended: hourly, with the
/// pruning (`forgetUnconfirmedAuthenticators`); returns how many.
Future<int> forgetEndedSessionsPushAddresses(Session session) =>
    session.db.unsafeExecute(
      'DELETE FROM "push_address" WHERE "sessionId" NOT IN '
      '(SELECT "id" FROM "serverpod_auth_core_session")',
    );

Uint8List _bytes(ByteData data) =>
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
