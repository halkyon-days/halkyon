import 'dart:typed_data';

import 'package:halkyone_app/src/push/push_gateway.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

/// [PushGateway] on the module's endpoint.
class ServerpodPushGateway(final protocol.Caller _base) implements PushGateway {
  @override
  Future<String?> vapidKey() => _base.push.vapidKey();

  @override
  Future<void> register({
    required String address,
    required Uint8List p256dh,
    required Uint8List auth,
  }) => _base.push.register(
    protocol.PushRegistration(
      address: address,
      p256dh: ByteData.sublistView(p256dh),
      auth: ByteData.sublistView(auth),
    ),
  );

  @override
  Future<void> forget() => _base.push.forget();
}
