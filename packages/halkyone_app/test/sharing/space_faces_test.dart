import 'dart:convert';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

/// Each shared space's members kept on the device's shelf (Halkyon's ADR
/// 0049, D5), with their memberships and roles since Myrmex's ADR 0052, D7:
/// what names an assignee and the person among the members, offline too.
void main() {
  test('keeps each member with their membership and role, the person '
      'marked, across starts', () async {
    final shelf = MemoryDocumentShelf();
    final faces = SpaceFaces(DocumentSpaceFaceStore(shelf.document('f.json')));
    await faces.open();
    await faces.keep('space', const [
      SpaceMember(
        id: 'm-owner',
        handle: 'owner',
        displayName: 'Owner',
        role: SpaceRole.owner,
        joinedAt: null,
        invited: false,
        you: true,
      ),
      SpaceMember(
        id: 'm-bob',
        handle: null,
        displayName: 'Bob',
        role: SpaceRole.viewer,
        joinedAt: null,
        invited: false,
        you: false,
        avatarUrl: 'https://a/b.png',
      ),
    ]);

    final again = SpaceFaces(DocumentSpaceFaceStore(shelf.document('f.json')));
    await again.open();
    expect(again.of('space'), [
      (
        member: 'm-owner',
        handle: 'owner',
        name: 'Owner',
        avatarUrl: null,
        role: SpaceRole.owner,
        you: true,
        person: null,
      ),
      (
        member: 'm-bob',
        handle: null,
        name: 'Bob',
        avatarUrl: 'https://a/b.png',
        role: SpaceRole.viewer,
        you: false,
        person: null,
      ),
    ]);
  });

  test('faces kept before memberships were are left out, until the members '
      'are read again', () async {
    final shelf = MemoryDocumentShelf();
    await shelf
        .document('f.json')
        .write(
          jsonEncode({
            'space': [
              {'handle': 'owner', 'name': 'Owner', 'avatarUrl': null},
            ],
          }),
        );
    final faces = SpaceFaces(DocumentSpaceFaceStore(shelf.document('f.json')));
    await faces.open();

    expect(faces.of('space'), isEmpty);
  });

  test("keeps each member's account where told it, across starts, and "
      "finds a member by it (a comment's writer, Myrmex's ADR 0052, D8); "
      'a reading without accounts keeps those known', () async {
    final shelf = MemoryDocumentShelf();
    final faces = SpaceFaces(DocumentSpaceFaceStore(shelf.document('f.json')));
    await faces.open();
    SpaceMember member(String id, String name) => SpaceMember(
      id: id,
      handle: null,
      displayName: name,
      role: SpaceRole.editor,
      joinedAt: null,
      invited: false,
      you: false,
    );
    await faces.keep(
      'space',
      [member('m-bob', 'Bob'), member('m-carol', 'Carol')],
      accounts: {'m-bob': 'bob'},
    );

    final again = SpaceFaces(DocumentSpaceFaceStore(shelf.document('f.json')));
    await again.open();
    expect(again.of('space').map((face) => face.person), ['bob', null]);
    expect(again.byAccount('space', 'bob')?.name, 'Bob');
    expect(again.byAccount('space', 'carol'), isNull);
    expect(again.byAccount('elsewhere', 'bob'), isNull);

    await again.keep('space', [
      member('m-bob', 'Bob'),
      member('m-carol', 'Carol'),
    ]);
    expect(again.byAccount('space', 'bob')?.name, 'Bob');
  });
}
