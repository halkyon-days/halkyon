import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// A member of a shared space as its item's header shows them
/// (Halkyon's ADR 0049, D5): their handle, name and avatar; and, as an
/// assignee is named by it (Myrmex's ADR 0052, D7), their membership's
/// ID, their role and whether this is the person (`you`); and, as a
/// comment's writer is named by it (D8), their account's ID (`person`),
/// where it was read.
typedef SpaceFace = ({
  String member,
  String? handle,
  String name,
  String? avatarUrl,
  SpaceRole role,
  bool you,
  String? person,
});

/// Where the device keeps each shared space's members, as last read.
abstract interface class SpaceFaceStore() {
  /// The members kept, by space; none when nothing is or it can't be read.
  Future<Map<String, List<SpaceFace>>> read();

  /// Keeps [faces].
  Future<void> write(Map<String, List<SpaceFace>> faces);
}

/// [SpaceFaceStore] as a JSON document on the person's shelf
/// (`space_faces.json`); one that can't be read counts as none kept.
class DocumentSpaceFaceStore(final StoredDocument _document)
    implements SpaceFaceStore {
  @override
  Future<Map<String, List<SpaceFace>>> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return const {};
      }
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(text) as Map<String, dynamic>).entries)
          key: [
            for (final face in value as List)
              // One kept before memberships were is left out: the next
              // reading of the members brings it back whole.
              if (face
                  case {
                        'member': final String member,
                        'name': final String name,
                        'role': final String role,
                      } &&
                      final Map<String, dynamic> face)
                if (SpaceRole.values.asNameMap()[role] case final role?)
                  (
                    member: member,
                    handle: face['handle'] as String?,
                    name: name,
                    avatarUrl: face['avatarUrl'] as String?,
                    role: role,
                    you: face['you'] == true,
                    person: face['person'] as String?,
                  ),
          ],
      };
    } on Object catch (error) {
      log("The spaces' members are unreadable", name: 'Sharing', error: error);
      return const {};
    }
  }

  @override
  Future<void> write(Map<String, List<SpaceFace>> faces) => _document.write(
    jsonEncode({
      for (final MapEntry(:key, :value) in faces.entries)
        key: [
          for (final face in value)
            {
              'member': face.member,
              'handle': face.handle,
              'name': face.name,
              'avatarUrl': face.avatarUrl,
              'role': face.role.name,
              'you': face.you,
              'person': ?face.person,
            },
        ],
    }),
  );
}

/// Each shared space's members who joined, on this device (ADR 0049, D5):
/// the item's header shows them, offline too. Read as the person's data
/// opens, kept anew whenever the instance lists a space's members.
class SpaceFaces(final SpaceFaceStore _store) {
  var _faces = const <String, List<SpaceFace>>{};

  /// Reads the members kept.
  Future<void> open() async => _faces = await _store.read();

  /// [space]'s members as last known, the Owner first; none for a space
  /// never read.
  List<SpaceFace> of(String space) => _faces[space] ?? const [];

  /// [space]'s member whose account is [person]; none where no member
  /// kept is known to be them.
  SpaceFace? byAccount(String space, String person) =>
      of(space).where((face) => face.person == person).firstOrNull;

  /// Keeps [members] of [space] who joined, as the instance listed them,
  /// with each one's account by their membership where [accounts] tells it,
  /// else the one known before; whether that changed anything.
  Future<bool> keep(
    String space,
    List<SpaceMember> members, {
    Map<String, String>? accounts,
  }) {
    final known = {
      for (final face in of(space)) face.member: ?face.person,
    };
    return keepFaces(space, [
      for (final member in members)
        if (!member.invited)
          (
            member: member.id,
            handle: member.handle,
            name: member.displayName,
            avatarUrl: member.avatarUrl,
            role: member.role,
            you: member.you,
            person: accounts?[member.id] ?? known[member.id],
          ),
    ]);
  }

  /// Keeps [joined] as [space]'s members, as the apps' Go core lists them
  /// (Halkyon's ADR 0071, A36); whether that changed anything.
  Future<bool> keepFaces(String space, List<SpaceFace> joined) async {
    final before = of(space);
    if (before.length == joined.length &&
        [for (var i = 0; i < joined.length; i++) before[i] == joined[i]].every(
          (same) => same,
        )) {
      return false;
    }
    _faces = {..._faces, space: joined};
    await _store.write(_faces);
    return true;
  }
}
