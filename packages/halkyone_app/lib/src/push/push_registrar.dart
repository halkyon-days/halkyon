import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/push/push_distributor.dart';
import 'package:halkyone_app/src/push/push_gateway.dart';
import 'package:halkyone_app/src/push/push_wake.dart';
import 'package:halkyone_core/halkyone_core.dart';

/// Registers this device for the signed-in person with their instance
/// (Halkyon's ADR 0054, D7), while [_wake] is ready: with the instance's
/// VAPID key at every start, as the distributor wants it, the address it
/// gives handed to the instance; unregistered, and forgotten there, as the
/// person switches it off. A push for the instance calls [_onPush]; what
/// the distributor says of another instance is never handed to this one.
class PushRegistrar(
  final PushWake _wake,
  final PushGateway _server, {

  /// The instance's URL, the registration's name at the distributor.
  required final String instance,

  /// Syncs: something changed on the instance.
  required final VoidCallback _onPush,
}) implements Disposable {
  final _instancePushes = ValueNotifier<bool?>(null);
  StreamSubscription<PushEvent>? _events;
  var _disposed = false;

  /// The distributor the instance was registered with, while it is.
  String? _registeredWith;

  late final _updates = CoalescingRunner(
    _update,
    onError: (error, _) =>
        log('Push registration failed: $error', name: 'Push'),
  );

  /// Whether the instance pushes at all, as it said once asked: null until
  /// then, false where it has no VAPID key.
  ValueListenable<bool?> get instancePushes => _instancePushes;

  /// The device's setting it registers by.
  PushWake get wake => _wake;

  /// Registers as [_wake] allows, now and whenever it changes.
  void start() {
    final source = _wake.source;
    if (source == null) {
      return;
    }
    _events = source.events
        .where((event) => event.instance == instance)
        .listen(_heard);
    _wake.addListener(_wakeChanged);
    _wakeChanged();
  }

  void _wakeChanged() {
    if (!_disposed) {
      unawaited(_updates.run());
    }
  }

  Future<void> _update() async {
    final source = _wake.source!;
    if (!_wake.ready) {
      if (_registeredWith != null) {
        _registeredWith = null;
        await source.unregister(instance);
        await _server.forget();
      }
      return;
    }
    final distributor = _wake.distributor;
    if (_registeredWith == distributor) {
      return;
    }
    final vapid = await _server.vapidKey();
    if (_disposed) {
      return;
    }
    _instancePushes.value = vapid != null;
    if (vapid == null) {
      return;
    }
    await source.register(instance, vapid: vapid);
    _registeredWith = distributor;
  }

  void _heard(PushEvent event) {
    if (_disposed) {
      return;
    }
    switch (event) {
      case PushAddressGiven(:final address, :final p256dh, :final auth):
        unawaited(
          _tell(
            'kept',
            () =>
                _server.register(address: address, p256dh: p256dh, auth: auth),
          ),
        );
      case PushAddressGone():
        _registeredWith = null;
        unawaited(_tell('forgotten', _server.forget));
      case PushReceived():
        _onPush();
    }
  }

  /// Tells the instance, logging where it can't be reached: the next start
  /// registers again.
  Future<void> _tell(String what, Future<void> Function() call) async {
    try {
      await call();
    } on Object catch (error) {
      log('Push address not $what: $error', name: 'Push');
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _wake.removeListener(_wakeChanged);
    await _events?.cancel();
    await _updates.idle;
    _instancePushes.dispose();
  }
}
