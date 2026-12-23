import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/protocol.dart' show CloudStorageEntry;
import 'package:serverpod/serverpod.dart';

/// Handles kept for the instance itself, whatever their case: names people
/// would take for the instance's own, and paths the instance may need.
const reservedHandles = {
  'abuse',
  'admin',
  'administrator',
  'api',
  'halkyon',
  'help',
  'info',
  'instance',
  'moderator',
  'postmaster',
  'root',
  'security',
  'settings',
  'support',
  'system',
  'webmaster',
};

/// The longest display name.
const maxDisplayNameLength = 30;

/// The longest bio.
const maxBioLength = 500;

/// The most links a profile holds.
const maxLinks = 4;

/// The longest link.
const maxLinkLength = 2000;

/// The largest avatar, in bytes.
const maxAvatarBytes = 1024 * 1024;

/// Where avatars are kept: Serverpod's public storage, served to anyone.
const avatarStorage = 'public';

/// The path of the avatar whose SHA-256 is [hash], in [avatarStorage].
String avatarPath(String hash) => 'avatars/$hash.png';

/// Whether [bytes] are a PNG of at most [maxAvatarBytes]: by its signature;
/// the app sends one it drew itself, without the picture's metadata.
bool isAvatar(ByteData bytes) {
  const signature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (bytes.lengthInBytes > maxAvatarBytes ||
      bytes.lengthInBytes <= signature.length) {
    return false;
  }
  for (final (i, byte) in signature.indexed) {
    if (bytes.getUint8(i) != byte) {
      return false;
    }
  }
  return true;
}

final _handle = RegExp(r'^[A-Za-z0-9_]{1,30}$');

/// Whether [handle] has a handle's form: 1 to 30 letters a to z, digits or
/// underscores.
bool isHandle(String handle) => _handle.hasMatch(handle);

/// Why a profile of [handle], [displayName], [bio] and [links] can't be
/// saved, judged by itself (not whether its handle is free); null when it
/// can. Handles as Mastodon's: 1 to 30 letters a to z, digits or
/// underscores, so they read the same everywhere in the fediverse.
ProfileRefusal? profileRefusal({
  required String handle,
  required String displayName,
  required String bio,
  required List<String> links,
}) {
  if (!isHandle(handle)) {
    return ProfileRefusal.handleInvalid;
  }
  if (reservedHandles.contains(handle.toLowerCase())) {
    return ProfileRefusal.handleReserved;
  }
  if (displayName.runes.length > maxDisplayNameLength) {
    return ProfileRefusal.displayNameTooLong;
  }
  if (bio.runes.length > maxBioLength) {
    return ProfileRefusal.bioTooLong;
  }
  if (links.length > maxLinks) {
    return ProfileRefusal.tooManyLinks;
  }
  for (final link in links) {
    final uri = Uri.tryParse(link);
    if (link.length > maxLinkLength ||
        uri == null ||
        !(uri.isScheme('https') || uri.isScheme('http')) ||
        uri.host.isEmpty) {
      return ProfileRefusal.linkInvalid;
    }
  }
  return null;
}

/// The domain people's handles are on (Halkyon's ADR 0005, rule 2):
/// the operator's `ACCOUNT_DOMAIN` (`halkyon.eu`), else the server's own
/// public host. It can never change once anyone follows a handle on it.
String accountDomain(Serverpod pod) =>
    operatorAccountDomain() ?? pod.config.apiServer.publicHost;

/// The account domain the operator set (`ACCOUNT_DOMAIN`); null for none.
String? operatorAccountDomain() =>
    switch (Platform.environment['ACCOUNT_DOMAIN']?.trim()) {
      final domain? when domain.isNotEmpty => domain,
      _ => null,
    };

/// The address of [handle]'s profile page: on the operator's account domain
/// over HTTPS where one is set (`ACCOUNT_DOMAIN`); else on the instance's web
/// server, as it is reached.
Uri profilePageUrl(Serverpod pod, String handle) {
  if (operatorAccountDomain() case final domain?) {
    return Uri.https(domain, '/@$handle');
  }
  final web = pod.config.webServer;
  if (web == null) {
    return Uri.https(pod.config.apiServer.publicHost, '/@$handle');
  }
  final usual = web.publicScheme == 'https' ? 443 : 80;
  return Uri(
    scheme: web.publicScheme,
    host: web.publicHost,
    port: web.publicPort == usual ? null : web.publicPort,
    path: '/@$handle',
  );
}

/// Whether [row]'s person has gone public (Halkyon's ADR 0020, D5):
/// published something, or filled in their profile (a display name, a bio,
/// a link or an avatar). Until then their handle is theirs alone: its page
/// and `profiles.byHandle` answer as for a handle nobody has.
bool isPublic(PublicProfile row) =>
    row.firstPublishedAt != null ||
    row.displayName.isNotEmpty ||
    row.bio.isNotEmpty ||
    row.links.isNotEmpty ||
    row.avatarHash != null;

/// [row] as the app sees it: without whose it is.
Future<Profile> profileViewOf(Session session, PublicProfile row) async =>
    Profile(
      handle: row.handle,
      address: '${row.handle}@${accountDomain(session.serverpod)}',
      displayName: row.displayName,
      bio: row.bio,
      links: row.links,
      verifiedLinks: [
        for (final link in row.verifiedLinks ?? const <String>[])
          if (row.links.contains(link)) link,
      ],
      pageUrl: '${profilePageUrl(session.serverpod, row.handle)}',
      avatarUrl: switch (row.avatarHash) {
        final hash? => (await session.storage.publicDownloadUrl(
          storageId: avatarStorage,
          path: avatarPath(hash),
        )).toString(),
        null => null,
      },
      handleFixed: row.firstPublishedAt != null,
      agentOf: await _agentOwnerHandle(session, row.authUserId),
    );

/// The handle of the person whose agent [person] is (Halkyon's ADR 0044,
/// D45); null for a person, or an agent whose owner has no handle.
Future<String?> _agentOwnerHandle(Session session, UuidValue person) async {
  // SELECT … FROM "agent_account" WHERE "agentId" = $1
  final agent = await AgentAccount.db.findFirstRow(
    session,
    where: (t) => t.agentId.equals(person),
  );
  if (agent == null) {
    return null;
  }
  // SELECT … FROM "public_profile" WHERE "authUserId" = $1
  return (await PublicProfile.db.findFirstRow(
    session,
    where: (t) => t.authUserId.equals(agent.ownerId),
  ))?.handle;
}

/// Deletes the avatar whose SHA-256 is [hash] unless a profile still shows
/// it: two people may have chosen the same picture.
Future<void> forgetAvatar(
  Session session,
  String hash, {
  Transaction? transaction,
}) async {
  // SELECT count(*) FROM "public_profile" WHERE "avatarHash" = $1
  final shown = await PublicProfile.db.count(
    session,
    where: (t) => t.avatarHash.equals(hash),
    transaction: transaction,
  );
  if (shown == 0) {
    // DELETE FROM "serverpod_cloud_storage"
    //   WHERE "storageId" = 'public' AND "path" = 'avatars/<hash>.png'
    await CloudStorageEntry.db.deleteWhere(
      session,
      where: (t) =>
          t.storageId.equals(avatarStorage) & t.path.equals(avatarPath(hash)),
      transaction: transaction,
    );
  }
}
