import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_sync_server/halkyone_sync_server.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../support/myrmex_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// The distributors' servers: where pushes went.
final class _Distributors implements PushSender {
  final addresses = <String>[];

  @override
  Future<int> post(
    Uri address, {
    required InternetAddress at,
    required Map<String, String> headers,
    required Uint8List body,
  }) async {
    addresses.add(address.toString());
    return 201;
  }
}

/// Pushes once the sync engine stored a device's rows (Halkyon's ADR 0054,
/// D2): the engine's hook, on a session of the pod's own, to the space's
/// members but the device that wrote.
void main() {
  withServerpod(
    'Pushes after a sync',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late _Distributors distributors;
      late UuidValue anna;
      late UuidValue annasPhone;
      late UuidValue annasLaptop;

      setUp(() async {
        useMyrmexBase(sessionBuilder);
        session = sessionBuilder.build();
        distributors = _Distributors();
        usePush(
          session.serverpod,
          PushSettings(
            vapid: newVapidKeys(),
            subject: 'https://myrmex.example',
            resolve: (host) async => [InternetAddress('159.69.1.1')],
            sender: distributors,
          ),
        );
        anna = const Uuid().v7obj();
        annasPhone = const Uuid().v7obj();
        annasLaptop = const Uuid().v7obj();
        for (final (device, name) in [
          (annasPhone, 'phone'),
          (annasLaptop, 'laptop'),
        ]) {
          await PushAddress.db.insertRow(
            session,
            PushAddress(
              sessionId: device,
              authUserId: anna,
              transport: PushTransport.webPush,
              address: 'https://push.example/$name',
              p256dh: ByteData.sublistView(newVapidKeys().public),
              auth: ByteData(16),
              updatedAt: DateTime.now().toUtc(),
            ),
          );
        }
      });
      tearDown(() async {
        usePush(session.serverpod, null);
        await PushAddress.db.deleteWhere(
          session,
          where: (t) => t.authUserId.equals(anna),
        );
      });

      test("a sync's own space reaches the person's other devices, named by "
          "the sync's session", () async {
        final syncing = sessionBuilder
            .copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                anna.uuid,
                {},
                authId: annasPhone.uuid,
              ),
            )
            .build();

        await pushOnInboundMerge(syncing, anna, anna);

        expect(distributors.addresses, ['https://push.example/laptop']);
      });

      test('the sync session closing first changes nothing', () async {
        final syncing = sessionBuilder
            .copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                anna.uuid,
                {},
                authId: annasLaptop.uuid,
              ),
            )
            .build();

        final pushing = pushOnInboundMerge(syncing, anna, anna);
        await syncing.close();
        await pushing;

        expect(distributors.addresses, ['https://push.example/phone']);
      });
    },
  );
}
