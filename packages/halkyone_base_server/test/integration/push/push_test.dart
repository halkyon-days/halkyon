import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// A push as the fake distributor got it.
typedef _Sent = ({
  Uri address,
  InternetAddress at,
  Map<String, String> headers,
  Uint8List body,
});

/// The distributors' servers: what they got, and what they answer.
final class _Distributors implements PushSender {
  final sent = <_Sent>[];
  int status = 201;

  @override
  Future<int> post(
    Uri address, {
    required InternetAddress at,
    required Map<String, String> headers,
    required Uint8List body,
  }) async {
    sent.add((address: address, at: at, headers: headers, body: body));
    return status;
  }

  Set<String> get addresses => {for (final s in sent) s.address.toString()};
}

/// Each device's push keys, as its distributor library makes them.
PushRegistration _device(String address) => PushRegistration(
  address: address,
  p256dh: ByteData.sublistView(newVapidKeys().public),
  auth: ByteData.sublistView(
    Uint8List.fromList([for (var i = 0; i < 16; i++) Random().nextInt(256)]),
  ),
);

/// Push to sync (Halkyon's ADR 0054): each signed-in device's address, and
/// the pushes after a sync stored rows in a space, to its members' other
/// devices; every rule refused too.
void main() {
  withServerpod('Push to sync', (sessionBuilder, endpoints) {
    late Session session;
    late Serverpod pod;
    late _Distributors distributors;
    late List<Future<void> Function(Session session)> scheduled;
    late DateTime now;
    late P256Keys vapid;
    late UuidValue anna;
    late UuidValue ben;
    late UuidValue carla;
    late UuidValue annasPhone;
    late UuidValue annasLaptop;
    late UuidValue bensPhone;
    late UuidValue carlasPhone;
    late UuidValue shared;

    /// Every name resolves to a public address, but `home.example`.
    Future<List<InternetAddress>> resolve(String host) async => [
      InternetAddress(host == 'home.example' ? '192.168.1.10' : '159.69.1.1'),
    ];

    setUp(() async {
      useBase(sessionBuilder);
      session = sessionBuilder.build();
      pod = session.serverpod;
      distributors = _Distributors();
      scheduled = [];
      now = DateTime.utc(2026, 11, 19, 12);
      vapid = newVapidKeys();
      usePush(
        pod,
        PushSettings(
          vapid: vapid,
          subject: 'https://halkyon.example',
          resolve: resolve,
          sender: distributors,
          schedule: (delay, run) => scheduled.add(run),
        ),
      );
      Future<UuidValue> person() async =>
          (await AuthServices.instance.authUsers.create(session)).id;
      anna = await person();
      ben = await person();
      carla = await person();
      annasPhone = await signInNewDevice(session, anna, scopes: {identified});
      annasLaptop = await signInNewDevice(session, anna, scopes: {identified});
      bensPhone = await signInNewDevice(session, ben, scopes: {identified});
      carlasPhone = await signInNewDevice(session, carla, scopes: {identified});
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
      usePush(pod, null);
      await PushAddress.db.deleteWhere(
        session,
        where: (t) => t.id.notEquals(null),
      );
    });

    TestSessionBuilder on(UuidValue person, UuidValue device) =>
        sessionBuilder.copyWith(
          authentication: AuthenticationOverride.authenticationInfo(
            person.uuid,
            {identified},
            authId: device.uuid,
          ),
        );

    Future<T> atNow<T>(Future<T> Function() body) =>
        withClock(Clock(() => now), body);

    Future<List<PushAddress>> stored() => PushAddress.db.find(
      session,
      orderBy: (t) => t.address,
    );

    Matcher refused(PushAddressRefusal reason) => throwsA(
      isA<PushAddressRefusedException>().having(
        (e) => e.reason,
        'reason',
        reason,
      ),
    );

    /// Registers each device at `https://push.example/<name>`.
    Future<void> registerAll() async {
      for (final (person, device, name) in [
        (anna, annasPhone, 'annas-phone'),
        (anna, annasLaptop, 'annas-laptop'),
        (ben, bensPhone, 'bens-phone'),
        (carla, carlasPhone, 'carlas-phone'),
      ]) {
        await endpoints.push.register(
          on(person, device),
          _device('https://push.example/$name'),
        );
      }
    }

    group('registering', () {
      test("the instance's VAPID key, for the distributor", () async {
        expect(
          await endpoints.push.vapidKey(on(anna, annasPhone)),
          base64Url.encode(vapid.public).replaceAll('=', ''),
        );
      });

      test('a device registers its address for its own session, once; '
          'again replaces it', () async {
        await atNow<void>(
          () => endpoints.push.register(
            on(anna, annasPhone),
            _device('https://push.example/one'),
          ),
        );
        await endpoints.push.register(
          on(anna, annasPhone),
          _device('https://push.example/two'),
        );

        final [address] = await stored();
        expect(address.sessionId, annasPhone);
        expect(address.authUserId, anna);
        expect(address.transport, PushTransport.webPush);
        expect(address.address, 'https://push.example/two');
      });

      test("another's session is never touched: registering and forgetting "
          "act on the caller's own", () async {
        await endpoints.push.register(
          on(anna, annasPhone),
          _device('https://push.example/anna'),
        );
        await endpoints.push.register(
          on(ben, bensPhone),
          _device('https://push.example/ben'),
        );
        await endpoints.push.forget(on(ben, bensPhone));

        expect(
          [for (final a in await stored()) a.address],
          [
            'https://push.example/anna',
          ],
        );
        await endpoints.push.forget(on(anna, annasPhone));
        expect(await stored(), isEmpty);
      });

      test('refused without signing in', () async {
        final nobody = sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        );
        await expectLater(
          endpoints.push.register(nobody, _device('https://push.example/x')),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
        await expectLater(
          endpoints.push.vapidKey(nobody),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });

      test('refused, storing nothing, for an address the server may not '
          'push to or keys that are none', () async {
        for (final (url, reason) in [
          ('http://push.example/x', PushAddressRefusal.notHttps),
          ('https://push.example:8080/x', PushAddressRefusal.notHttps),
          ('https://home.example/x', PushAddressRefusal.notPublic),
          ('https://127.0.0.1/x', PushAddressRefusal.notPublic),
        ]) {
          await expectLater(
            endpoints.push.register(on(anna, annasPhone), _device(url)),
            refused(reason),
            reason: url,
          );
        }
        final device = _device('https://push.example/x');
        await expectLater(
          endpoints.push.register(
            on(anna, annasPhone),
            device.copyWith(auth: ByteData(15)),
          ),
          refused(PushAddressRefusal.badKeys),
        );
        await expectLater(
          endpoints.push.register(
            on(anna, annasPhone),
            device.copyWith(p256dh: ByteData(65)),
          ),
          refused(PushAddressRefusal.badKeys),
        );
        expect(await stored(), isEmpty);
      });

      test('refused where the operator named other distributors', () async {
        usePush(
          pod,
          PushSettings(
            vapid: vapid,
            subject: 'https://halkyon.example',
            distributors: {'ntfy.sh'},
            resolve: resolve,
            sender: distributors,
          ),
        );
        await endpoints.push.register(
          on(anna, annasPhone),
          _device('https://ntfy.sh/up1'),
        );
        await expectLater(
          endpoints.push.register(
            on(anna, annasLaptop),
            _device('https://push.example/x'),
          ),
          refused(PushAddressRefusal.distributorNotAllowed),
        );
        expect(await stored(), hasLength(1));
      });

      test('refused, with no key to hand out, where the operator set no '
          'VAPID key', () async {
        usePush(pod, null);
        expect(await endpoints.push.vapidKey(on(anna, annasPhone)), isNull);
        await expectLater(
          endpoints.push.register(
            on(anna, annasPhone),
            _device('https://push.example/x'),
          ),
          refused(PushAddressRefusal.unavailable),
        );
      });
    });

    group('pushing', () {
      test("rows stored in a shared space push to its members' devices "
          'but the writing one, and to nobody outside it', () async {
        await registerAll();

        await atNow(
          () => pushSpaceChanged(
            session,
            shared,
            by: anna,
            fromSession: annasPhone,
          ),
        );

        expect(distributors.addresses, {
          'https://push.example/annas-laptop',
          'https://push.example/bens-phone',
        });
      });

      test("rows stored in a person's own space push to their other devices "
          'alone', () async {
        await registerAll();

        await atNow(
          () => pushSpaceChanged(
            session,
            const Uuid().v7obj(),
            by: anna,
            fromSession: annasPhone,
          ),
        );

        expect(distributors.addresses, {'https://push.example/annas-laptop'});
      });

      test('a push is encrypted, signed with VAPID, says nothing more, '
          'and goes to the address checked', () async {
        await registerAll();

        await atNow(
          () => pushSpaceChanged(
            session,
            shared,
            by: ben,
            fromSession: bensPhone,
          ),
        );

        final push = distributors.sent.firstWhere(
          (s) => s.address.path == '/annas-phone',
        );
        expect(push.at, InternetAddress('159.69.1.1'));
        expect(push.headers['Content-Encoding'], 'aes128gcm');
        expect(push.headers['TTL'], '86400');
        expect(push.headers['Topic'], 'sync');
        expect(
          push.headers['Authorization'],
          startsWith('vapid t='),
        );
        expect(
          push.headers['Authorization'],
          endsWith(', k=${base64Url.encode(vapid.public).replaceAll('=', '')}'),
        );
        // The header (86 bytes), the content and its tag: no padding.
        expect(push.body.length, lessThan(86 + 64 + 1 + 16));
      });

      test('at most one push a device a minute: later changes fold into one '
          'when the minute is up', () async {
        await registerAll();
        Future<void> change() => atNow(
          () => pushSpaceChanged(
            session,
            shared,
            by: anna,
            fromSession: annasPhone,
          ),
        );

        await change();
        now = now.add(const Duration(seconds: 20));
        await change();
        now = now.add(const Duration(seconds: 10));
        await change();
        expect(distributors.sent, hasLength(2));

        now = now.add(const Duration(seconds: 30));
        for (final run in [...scheduled]) {
          await atNow(() => run(session));
        }
        expect(distributors.sent, hasLength(4));
        expect(scheduled, hasLength(2), reason: 'one wait a device');
      });

      test('an address gone for good (404, 410) is forgotten; any other '
          'failure keeps it', () async {
        await registerAll();
        distributors.status = 500;
        await atNow(
          () => pushSpaceChanged(
            session,
            shared,
            by: anna,
            fromSession: annasPhone,
          ),
        );
        expect(await stored(), hasLength(4));

        distributors.status = 404;
        now = now.add(const Duration(minutes: 2));
        await atNow(
          () => pushSpaceChanged(
            session,
            shared,
            by: anna,
            fromSession: annasPhone,
          ),
        );
        expect(
          [for (final a in await stored()) a.address],
          [
            'https://push.example/annas-phone',
            'https://push.example/carlas-phone',
          ],
        );

        distributors.status = 410;
        now = now.add(const Duration(minutes: 2));
        await atNow(
          () => pushSpaceChanged(
            session,
            shared,
            by: ben,
            fromSession: bensPhone,
          ),
        );
        expect(
          [for (final a in await stored()) a.address],
          [
            'https://push.example/carlas-phone',
          ],
        );
      });

      test('nothing where the operator set no VAPID key', () async {
        await registerAll();
        usePush(pod, null);

        await pushSpaceChanged(
          session,
          shared,
          by: anna,
          fromSession: annasPhone,
        );

        expect(distributors.sent, isEmpty);
      });
    });

    group('forgetting', () {
      test("an ended session's address goes with the hourly pruning", () async {
        await registerAll();
        await ServerSideSession.db.deleteWhere(
          session,
          where: (t) => t.id.equals(annasLaptop),
        );

        await forgetUnconfirmedAuthenticators(session, now: now);

        expect(await stored(), hasLength(3));
        expect(
          [for (final a in await stored()) a.sessionId],
          isNot(contains(annasLaptop)),
        );
      });

      test("a person's addresses go with them", () async {
        await registerAll();

        await deletePerson(session, anna);

        expect(
          {for (final a in await stored()) a.authUserId},
          {ben, carla},
        );
      });
    });
  });
}
