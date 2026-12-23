import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/sealed_profile_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// The person's profile (ADR 0030, D33), the body's figures, wherever it is
/// kept ([ProfileGateway]: sealed on Serverpod's engine).
class ProfileRepository(final ProfileGateway _gateway) {
  /// [person]'s profile in [rows] on Serverpod's engine, sealed with their
  /// key ([keys]).
  factory sealed(
    ProfileRowGateway rows,
    TaygeteKeys keys, {
    required String person,
  }) => ProfileRepository(SealedProfileGateway(rows, keys, person: person));

  /// Fires when the profile changed, here or on another device.
  Stream<void> get changes => _gateway.changes;

  /// The profile; an empty one where none was written, null where one is
  /// there that can't be read here.
  Future<ProfileContent?> read() => _gateway.read();

  /// Keeps [content] as the profile; throws `KeysMissing` where it is sealed
  /// and this device can't seal.
  Future<void> save(ProfileContent content) => _gateway.write(content);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
