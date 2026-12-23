import 'dart:typed_data';

import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_content/src/shared_space/shared_keys_gateway.dart';

/// [SharedKeysGateway] on halkyone_base's `sharedSpaceKeys` endpoint.
class ServerpodSharedKeysGateway(final protocol.Caller _base)
    implements SharedKeysGateway {
  @override
  Future<List<MemberKeys>> memberKeys(String space) async => [
    for (final member in await _base.sharedSpaceKeys.memberKeys(_id(space)))
      (
        person: member.person.uuid,
        member: member.member?.uuid,
        handle: member.handle,
        keys: (
          encryption: Uint8List.sublistView(member.encryption),
          signing: Uint8List.sublistView(member.signing),
        ),
      ),
  ];

  @override
  Future<List<KeyNeed>> keysNeeded(String space) async => [
    for (final need in await _base.sharedSpaceKeys.keysNeeded(_id(space)))
      (keyId: need.keyId, person: need.person.uuid),
  ];

  @override
  Future<void> seal(String space, List<SealedKey> keys) =>
      _base.sharedSpaceKeys.seal(_id(space), [
        for (final key in keys)
          protocol.SharedSpaceSealedKey(
            keyId: key.keyId,
            person: _id(key.person),
            sealedKey: ByteData.sublistView(key.sealed),
          ),
      ]);

  @override
  Future<List<SealedKey>> mine(String space) async => [
    for (final key in await _base.sharedSpaceKeys.mine(_id(space)))
      (
        keyId: key.keyId,
        person: key.person.uuid,
        sealed: Uint8List.sublistView(key.sealedKey),
      ),
  ];

  @override
  Future<bool> rollDue(String space) =>
      _base.sharedSpaceKeys.rollDue(_id(space));

  protocol.UuidValue _id(String id) => protocol.UuidValue.withValidation(id);
}
