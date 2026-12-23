import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Your devices', (sessionBuilder, endpoints) {
    late UuidValue alice;
    late UuidValue aliceLaptop;
    late UuidValue alicePhone;
    late UuidValue bob;
    late UuidValue bobPhone;

    setUp(() async {
      useHalkyonBase(sessionBuilder);
      final session = sessionBuilder.build();
      final authUsers = AuthServices.instance.authUsers;
      alice = (await authUsers.create(session, scopes: {identified})).id;
      bob = (await authUsers.create(session, scopes: {identified})).id;
      aliceLaptop = await signInNewDevice(session, alice, scopes: {identified});
      alicePhone = await signInNewDevice(session, alice, scopes: {identified});
      bobPhone = await signInNewDevice(session, bob, scopes: {identified});
    });

    /// A caller signed in as [person] on [device], identified unless [scopes]
    /// says otherwise.
    TestSessionBuilder signedIn(
      UuidValue person,
      UuidValue device, {
      Set<Scope>? scopes,
    }) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(
        person.uuid,
        scopes ?? {identified},
        authId: device.uuid,
      ),
    );

    test('refuses anonymous people', () async {
      await expectLater(
        endpoints.devices.list(signedIn(alice, aliceLaptop, scopes: {})),
        throwsA(isA<ServerpodInsufficientAccessException>()),
      );
    });

    test('refuses callers who are not signed in', () async {
      await expectLater(
        endpoints.devices.list(
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.unauthenticated(),
          ),
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
    });

    test('lists only your own devices, and marks the one asking', () async {
      final devices = await endpoints.devices.list(
        signedIn(alice, aliceLaptop),
      );

      expect(
        devices.map((device) => device.sessionId),
        unorderedEquals([aliceLaptop, alicePhone]),
      );
      expect(
        devices.singleWhere((device) => device.isThisDevice).sessionId,
        aliceLaptop,
      );
    });

    test('signs out one of your devices', () async {
      await endpoints.devices.signOut(signedIn(alice, aliceLaptop), alicePhone);

      final devices = await endpoints.devices.list(
        signedIn(alice, aliceLaptop),
      );
      expect(devices.map((device) => device.sessionId), [aliceLaptop]);
    });

    test(
      "refuses to sign out someone else's device, exactly like a missing one",
      () async {
        final notFound = throwsA(
          isA<NotFoundException>().having((e) => e.what, 'what', 'device'),
        );

        await expectLater(
          endpoints.devices.signOut(signedIn(alice, aliceLaptop), bobPhone),
          notFound,
        );
        await expectLater(
          endpoints.devices.signOut(
            signedIn(alice, aliceLaptop),
            const Uuid().v4obj(),
          ),
          notFound,
        );

        final bobsDevices = await endpoints.devices.list(
          signedIn(bob, bobPhone),
        );
        expect(bobsDevices.map((device) => device.sessionId), [bobPhone]);
      },
    );
  });
}
