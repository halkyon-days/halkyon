import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    show Namespace, Uuid;
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// The person's profile on Serverpod's engine (ADR 0030, D33), sealed with
/// their key as their workouts are (D7), in one row whose ID is made from
/// theirs, so that every device of theirs writes the same one.
class SealedProfileGateway(
  final ProfileRowGateway _gateway,
  final TaygeteKeys _keys, {

  /// Whose profile it is: their auth user ID.
  required final String person,
}) implements ProfileGateway {
  late final String _id = const Uuid().v5(
    Namespace.url.value,
    'https://halkyon.app/train/profile/$person',
  );
  late final _envelope = PayloadEnvelope(_keys.cipher);
  StreamSubscription<void>? _remote;

  late final StreamController<void> _changes = StreamController.broadcast(
    onListen: () => _remote = _gateway.remoteChanges.listen(_changes.add),
    onCancel: () => _remote?.cancel(),
  );

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<ProfileContent?> read() async {
    await _keys.refresh();
    final envelope = await _gateway.read(_id);
    if (envelope == null) {
      return const ProfileContent();
    }
    if (envelope.keyId == null) {
      // Taygete writes nothing unsealed: a readable row is the instance's.
      return null;
    }
    return switch (_envelope.open(envelope, table: 'profile', id: _id)) {
      Readable(:final payload) => decodeProfile(payload),
      Locked() => null,
    };
  }

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<void> write(ProfileContent content) async {
    final keyId = await _keys.keyToWrite();
    await _gateway.write(
      _id,
      _envelope.seal(
        encodeProfile(content),
        keyId: keyId,
        table: 'profile',
        id: _id,
      ),
    );
    _changes.add(null);
  }

  @override
  Future<void> dispose() => _changes.close();
}
