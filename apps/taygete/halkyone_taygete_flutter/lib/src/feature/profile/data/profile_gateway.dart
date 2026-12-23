import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// Where the person's profile is kept, in the model's terms: on
/// Serverpod's engine sealed with the person's key (`SealedProfileGateway`).
abstract interface class ProfileGateway() {
  /// Fires when the profile changed, here or on another device.
  Stream<void> get changes;

  /// The profile; an empty one where none was written, null where one is
  /// there that can't be read here.
  Future<ProfileContent?> read();

  /// Keeps [content] as the profile.
  Future<void> write(ProfileContent content);

  /// Closes what it holds open.
  Future<void> dispose();
}
