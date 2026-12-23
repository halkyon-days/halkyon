import 'dart:typed_data';

import 'package:halkyone_keys/halkyone_keys.dart' show PublicKeys;

/// A member of a shared space with their public keys, as the instance hands
/// them.
typedef MemberKeys = ({
  String person,

  /// Their membership, as the members list names them; null from an
  /// instance before it (Myrmex's ADR 0052, D8).
  String? member,
  String? handle,
  PublicKeys keys,
});

/// A key the device holds that `person` lacks.
typedef KeyNeed = ({String keyId, String person});

/// A key sealed to one person: to `person` on the way to the instance,
/// from `person` (its sealer) on the way back.
typedef SealedKey = ({String keyId, String person, Uint8List sealed});

/// The boundary to the keys of spaces shared on the instance (halkyone_base's
/// `sharedSpaceKeys`, Halkyon's ADR 0044, D3). Tests replace it with a fake.
abstract interface class SharedKeysGateway() {
  /// The public keys of [space]'s members who have keys.
  Future<List<MemberKeys>> memberKeys(String space);

  /// The keys of [space] the person holds that members lack.
  Future<List<KeyNeed>> keysNeeded(String space);

  /// Keeps [keys], each sealed to the member it names.
  Future<void> seal(String space, List<SealedKey> keys);

  /// The keys of [space] sealed to the person, each naming its sealer.
  Future<List<SealedKey>> mine(String space);

  /// Whether [space] is due a new key, a member having gone since its
  /// latest (ADR 0044, D22); never for a Viewer.
  Future<bool> rollDue(String space);
}
