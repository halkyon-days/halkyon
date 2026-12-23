import 'dart:typed_data';

import 'package:halkyone_app/src/profile/data/public_profile_gateway.dart';
import 'package:halkyone_app/src/profile/model/public_profile.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as base;

/// [PublicProfileGateway] asking the instance's halkyone_base, whose register
/// keeps people's profiles (ADR 0016): one profile for every Halkyon app
/// (decided 2026-11-02), asked through the module's endpoints on the app's
/// client, [_base].
class BasePublicProfileGateway(final base.Caller _base)
    implements PublicProfileGateway {
  /// The caller's own profile's endpoint.
  base.EndpointProfile get _profiles => _base.profile;

  @override
  Future<PublicProfile?> mine() async => switch (await _profiles.mine()) {
    final profile? => _profile(profile),
    null => null,
  };

  @override
  Future<PublicProfile> save({
    required String handle,
    required String displayName,
    required String bio,
    required List<String> links,
  }) => _refusing(
    () async => _profile(
      await _profiles.save(handle, displayName, bio, links),
    ),
  );

  @override
  Future<PublicProfile?> byHandle(String handle) async {
    try {
      return _profile(await _base.profiles.byHandle(handle));
    } on base.ProfileNotFoundException {
      return null;
    }
  }

  @override
  Future<ProfileProblem?> checkHandle(String handle) async =>
      switch (await _profiles.checkHandle(handle)) {
        null => null,
        // A reason this app doesn't know reads as an invalid handle.
        final reason =>
          ProfileProblem.values.asNameMap()[reason.name] ??
              ProfileProblem.handleInvalid,
      };

  @override
  Future<PublicProfile?> remove() => _refusing(
    () async => switch (await _profiles.remove()) {
      final profile? => _profile(profile),
      null => null,
    },
  );

  @override
  Future<PublicProfile> setAvatar(Uint8List png) => _refusing(
    () async => _profile(
      await _profiles.setAvatar(ByteData.sublistView(png)),
    ),
  );

  @override
  Future<PublicProfile> removeAvatar() =>
      _refusing(() async => _profile(await _profiles.removeAvatar()));

  @override
  Future<PublicProfile> checkLinks() =>
      _refusing(() async => _profile(await _profiles.checkLinks()));

  /// [call], its refusal as a [ProfileRefused]; a reason this app doesn't
  /// know reads as an invalid handle.
  Future<T> _refusing<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on base.ProfileRefusedException catch (error) {
      throw ProfileRefused(
        ProfileProblem.values.asNameMap()[error.reason.name] ??
            ProfileProblem.handleInvalid,
      );
    }
  }

  PublicProfile _profile(base.Profile profile) => PublicProfile(
    handle: profile.handle,
    address: profile.address,
    displayName: profile.displayName,
    bio: profile.bio,
    links: profile.links,
    verifiedLinks: profile.verifiedLinks ?? const [],
    pageUrl: profile.pageUrl,
    avatarUrl: profile.avatarUrl,
    handleFixed: profile.handleFixed,
  );
}
