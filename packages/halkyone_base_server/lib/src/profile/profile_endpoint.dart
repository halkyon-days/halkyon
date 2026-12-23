import 'dart:typed_data';

import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Your public profile (Halkyon's ADR 0005, rule 2; ADR 0016): the
/// handle others find you by, your display name, bio and links, the same in
/// every service of the instance. Only for people with an identity: a profile
/// is for others to see.
///
/// The person always comes from the session, never from the client: a
/// profile is only ever the caller's own.
class ProfileEndpoint extends Endpoint {
  @override
  Set<Scope> get requiredScopes => {identified};

  /// Your public profile; null while you have none.
  Future<Profile?> mine(Session session) =>
      _register(session).profileOf(session, _caller(session));

  /// Saves your public profile, making it if you have none. Throws
  /// [ProfileRefusedException] when it can't be saved (see
  /// [ProfileRefusal]): a handle someone else has, whatever its case, or a
  /// new handle once yours is fixed. A new handle counts as [checkHandle]
  /// counts it.
  Future<Profile> save(
    Session session,
    String handle,
    String displayName,
    String bio,
    List<String> links,
  ) => _register(session).saveProfile(
    session,
    _caller(session),
    handle: handle,
    displayName: displayName,
    bio: bio,
    links: links,
    network: networkOf(session),
  );

  /// Checks which of your links' pages link back to your profile's page
  /// with `rel="me"` (Halkyon's ADR 0011), and keeps the answer: the
  /// app asks after a link is saved, and on Check again. At most 10 times an
  /// hour, as each check fetches every page linked
  /// ([ProfileRefusal.tooManyLinkChecks]). Throws [ProfileNotFoundException]
  /// while you have no profile.
  Future<Profile> checkLinks(Session session) =>
      _register(session).checkLinks(session, _caller(session));

  /// Why [handle] couldn't be yours, as saving it would refuse it: not a
  /// handle, reserved for the instance, someone else's whatever its case,
  /// or a new one once yours is fixed; null when it can, as your own can. For
  /// the app to say so while it is typed; saving checks again. Handles stay
  /// hidden until their people go public (Halkyon's ADR 0020, D5), so
  /// this tells that an account exists: at most 30 an hour for you and 60
  /// from your network, with every other answer about a new handle (saving
  /// one, signing up with one), refused beyond
  /// ([ProfileRefusal.tooManyHandleChecks], thrown); your own handle and
  /// what is no handle aren't counted.
  Future<ProfileRefusal?> checkHandle(Session session, String handle) =>
      _register(session).checkHandle(
        session,
        _caller(session),
        handle,
        network: networkOf(session),
      );

  /// Shows [png] as your avatar, in place of any before: a PNG of at most
  /// 1 MB, which the app draws from the picture chosen. Throws
  /// [ProfileRefusedException] for anything else, and
  /// [ProfileNotFoundException] while you have no profile.
  Future<Profile> setAvatar(Session session, ByteData png) =>
      _register(session).setAvatar(session, _caller(session), png);

  /// Shows no avatar any more. Throws [ProfileNotFoundException] while you
  /// have no profile.
  Future<Profile> removeAvatar(Session session) =>
      _register(session).removeAvatar(session, _caller(session));

  /// Removes what your public profile shows (display name, bio, links,
  /// avatar), making it private again: the handle stays yours (Halkyon
  /// Halkyon's ADR 0020, D27). Returns it; null when you have none. Throws
  /// [ProfileRefusedException] once your handle is fixed: others refer to
  /// it.
  Future<Profile?> remove(Session session) =>
      _register(session).removeProfile(session, _caller(session));
}

/// The public profiles of others, found by their handles. Any signed-in
/// person may read them: they are public.
class ProfilesEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The public profile with [handle], whatever its case. Throws
  /// [ProfileNotFoundException] when there is none, and as well while its
  /// person hasn't gone public (Halkyon's ADR 0020, D5): published
  /// nothing and left the rest of the profile empty (display name, bio,
  /// links, avatar).
  Future<Profile> byHandle(Session session, String handle) async =>
      await _register(session).profileByHandle(session, handle) ??
      (throw ProfileNotFoundException(what: 'profile'));
}

AccountRegister _register(Session session) =>
    AccountRegister.of(session.serverpod);

UuidValue _caller(Session session) => session.authenticated!.authUserId;
