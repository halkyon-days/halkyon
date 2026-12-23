import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/push/push_distributor.dart';
import 'package:unifiedpush_platform_interface/unifiedpush_platform_interface.dart';

/// [PushDistributor] on UnifiedPush's Android library (Halkyon's ADR 0054,
/// D3), which registers itself on Android alone: opened once a Flutter
/// engine, before anything registers, so no address it gives is lost.
class UnifiedPushDistributor._() implements PushDistributor {
  final _events = StreamController<PushEvent>.broadcast();

  /// The address each instance was given last, which a listener gets first:
  /// the library hands what it held over as it is initialized, before any
  /// person's registration listens.
  final _addresses = <String, PushAddressGiven>{};

  void _add(PushEvent event) {
    switch (event) {
      case PushAddressGiven():
        _addresses[event.instance] = event;
      case PushAddressGone():
        _addresses.remove(event.instance);
      case PushReceived():
    }
    _events.add(event);
  }

  /// The device's distributors on Android; none elsewhere.
  static Future<PushDistributor?> forDevice() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    final distributor = UnifiedPushDistributor._();
    await UnifiedPushPlatform.instance.initializeCallback(
      onNewEndpoint: (endpoint, instance) {
        final keys = endpoint.pubKeySet;
        if (keys == null) {
          // The server pushes only encrypted (RFC 8291): an address
          // without keys is no use to it.
          log('A push address came without keys', name: 'Push');
          return;
        }
        distributor._add(
          PushAddressGiven(
            instance,
            address: endpoint.url,
            p256dh: _decoded(keys.pubKey),
            auth: _decoded(keys.auth),
          ),
        );
      },
      onRegistrationFailed: (reason, instance) =>
          log('Push registration failed: ${reason.name}', name: 'Push'),
      onUnregistered: (instance) => distributor._add(PushAddressGone(instance)),
      onMessage: (message, instance) =>
          distributor._add(PushReceived(instance)),
    );
    return distributor;
  }

  @override
  Stream<PushEvent> get events => Stream.multi((listener) {
    _addresses.values.forEach(listener.add);
    final live = _events.stream.listen(
      listener.add,
      onError: listener.addError,
      onDone: listener.close,
    );
    listener.onCancel = live.cancel;
  });

  @override
  Future<List<String>> installed() =>
      UnifiedPushPlatform.instance.getDistributors([]);

  @override
  Future<String?> chosen() => UnifiedPushPlatform.instance.getDistributor();

  @override
  Future<void> choose(String distributor) =>
      UnifiedPushPlatform.instance.saveDistributor(distributor);

  @override
  Future<void> register(String instance, {required String vapid}) =>
      UnifiedPushPlatform.instance.register(instance, [], null, vapid);

  @override
  Future<void> unregister(String instance) =>
      UnifiedPushPlatform.instance.unregister(instance);
}

/// A key as the library hands it: base64url, perhaps without padding.
Uint8List _decoded(String key) => base64Url.decode(base64Url.normalize(key));
