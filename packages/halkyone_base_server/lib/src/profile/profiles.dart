import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';

// People's public profiles as a host's own code reads them (ADR 0016): the
// handles beside what people published, wrote or asked, wherever the
// instance's register keeps them. A host never reads the profiles' table
// itself: on a member of the instance, it is empty.

/// [person]'s public profile; null for none.
Future<Profile?> profileOf(Session session, UuidValue person) =>
    AccountRegister.of(session.serverpod).profileOf(session, person);

/// The public profiles of those of [people] who have one, by person.
Future<Map<UuidValue, Profile>> profilesOf(
  Session session,
  Set<UuidValue> people,
) => AccountRegister.of(session.serverpod).profilesOf(session, people);

/// The person whose handle is [handle], whatever its case; null for none.
Future<UuidValue?> personWithHandle(Session session, String handle) =>
    AccountRegister.of(session.serverpod).personWithHandle(session, handle);

/// Saves [person]'s public profile as `ProfileEndpoint.save` does: for a
/// host's tests, which make people with profiles.
Future<Profile> saveProfile(
  Session session,
  UuidValue person, {
  required String handle,
  String displayName = '',
  String bio = '',
  List<String> links = const [],
}) => AccountRegister.of(session.serverpod).saveProfile(
  session,
  person,
  handle: handle,
  displayName: displayName,
  bio: bio,
  links: links,
);

/// Fixes [person]'s handle from now on, as others refer to it (Halkyon
/// Learn: from their first publish); nothing when it is fixed already or
/// they have no profile.
Future<void> fixHandle(Session session, UuidValue person) =>
    AccountRegister.of(session.serverpod).fixHandle(session, person);
