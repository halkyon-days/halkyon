import 'dart:async';

import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// What a running app's stream told it, and when it stops.
final class _Heard {
  _Heard(Stream<ChangeNotice> changes) {
    _subscription = changes.listen(notices.add, onError: errors.add);
  }

  final notices = <ChangeNotice>[];
  final errors = <Object>[];
  late final StreamSubscription<ChangeNotice> _subscription;

  /// Whether the stream told of a change since it opened.
  int get changes => notices.where((n) => !n.opened).length;

  Future<void> close() => _subscription.cancel();
}

/// Gives the messages posted their time to arrive.
Future<void> _settled() => Future<void>.delayed(
  const Duration(milliseconds: 200),
);

/// A running app hears of changes over its own connection (Halkyon's ADR
/// 0054, D12): each time the server would push to its device, whether or
/// not the instance pushes; never of another's space, nor its own writes.
void main() {
  withServerpod('Changes told to a running app', (sessionBuilder, endpoints) {
    late Session session;
    late UuidValue anna;
    late UuidValue ben;
    late UuidValue carla;
    late UuidValue annasPhone;
    late UuidValue annasLaptop;
    late UuidValue bensPhone;
    late UuidValue carlasPhone;
    late UuidValue shared;
    late List<_Heard> heard;

    setUp(() async {
      useBase(sessionBuilder);
      session = sessionBuilder.build();
      // The instance pushes to nobody: no VAPID key.
      usePush(session.serverpod, null);
      heard = [];
      Future<UuidValue> person() async =>
          (await AuthServices.instance.authUsers.create(session)).id;
      anna = await person();
      ben = await person();
      carla = await person();
      annasPhone = await signInNewDevice(session, anna, scopes: {identified});
      annasLaptop = await signInNewDevice(session, anna, scopes: {identified});
      bensPhone = await signInNewDevice(session, ben, scopes: {identified});
      carlasPhone = await signInNewDevice(session, carla, scopes: {identified});
      final now = DateTime.utc(2026, 11, 19, 12);
      shared = const Uuid().v7obj();
      await SharedSpace.db.insertRow(
        session,
        SharedSpace(id: shared, kind: 'project', createdAt: now),
      );
      for (final member in [anna, ben]) {
        await SharedSpaceMember.db.insertRow(
          session,
          SharedSpaceMember(
            sharedSpaceId: shared,
            authUserId: member,
            role: SharedSpaceRole.editor,
            joinedAt: now,
          ),
        );
      }
    });
    tearDown(() async {
      for (final h in heard) {
        await h.close();
      }
    });

    /// [device]'s app, running and listening.
    Future<_Heard> listening(UuidValue person, UuidValue device) async {
      final h = _Heard(
        endpoints.push.changes(
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              person.uuid,
              {identified},
              authId: device.uuid,
            ),
          ),
        ),
      );
      heard.add(h);
      await _settled();
      return h;
    }

    test('tells a device as it connects, so it catches up', () async {
      final laptop = await listening(anna, annasLaptop);

      expect(laptop.notices.map((n) => n.opened), [true]);
      expect(laptop.changes, 0);
    });

    test("tells every member's other devices of a change in a shared space, "
        'without a VAPID key', () async {
      final phone = await listening(anna, annasPhone);
      final laptop = await listening(anna, annasLaptop);
      final bens = await listening(ben, bensPhone);

      await pushSpaceChanged(
        session,
        shared,
        by: anna,
        fromSession: annasPhone,
      );
      await _settled();

      expect(laptop.changes, 1);
      expect(bens.changes, 1);
      expect(phone.changes, 0, reason: 'the writing device synced already');
    });

    test(
      "a change in a person's own space reaches their own devices alone",
      () async {
        final phone = await listening(anna, annasPhone);
        final laptop = await listening(anna, annasLaptop);
        final bens = await listening(ben, bensPhone);
        final own = const Uuid().v7obj();

        await pushSpaceChanged(session, own, by: anna, fromSession: annasPhone);
        await _settled();

        expect(laptop.changes, 1);
        expect(phone.changes, 0);
        expect(bens.changes, 0, reason: "Ben isn't in Anna's own space");
      },
    );

    test('is denied of a shared space the person is no member of', () async {
      final carlas = await listening(carla, carlasPhone);

      await pushSpaceChanged(
        session,
        shared,
        by: anna,
        fromSession: annasPhone,
      );
      await _settled();

      expect(carlas.changes, 0);
      expect(carlas.errors, isEmpty);
    });

    test('tells each change, unfolded: the app folds them itself', () async {
      final laptop = await listening(anna, annasLaptop);

      for (var i = 0; i < 3; i++) {
        await pushSpaceChanged(
          session,
          shared,
          by: ben,
          fromSession: bensPhone,
        );
      }
      await _settled();

      expect(laptop.changes, 3);
    });

    test('is denied to a caller not signed in', () async {
      final h = _Heard(endpoints.push.changes(sessionBuilder));
      heard.add(h);
      await _settled();

      expect(h.notices, isEmpty);
      expect(h.errors.single, isA<ServerpodUnauthenticatedException>());
    });

    test('stops telling once the app closed its stream', () async {
      final laptop = await listening(anna, annasLaptop);
      await laptop.close();

      await pushSpaceChanged(session, shared, by: ben, fromSession: bensPhone);
      await _settled();

      expect(laptop.changes, 0);
    });
  });
}
