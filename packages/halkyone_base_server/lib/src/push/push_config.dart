import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/push/push_sender.dart';
import 'package:halkyone_base_server/src/push/push_target.dart';
import 'package:halkyone_base_server/src/push/web_push_crypto.dart';
import 'package:serverpod/serverpod.dart';

/// Runs [run] on a session of its own once [delay] passed: a push folded
/// into the next minute (Halkyon's ADR 0054, D2).
typedef PushSchedule = void Function(
  Duration delay,
  Future<void> Function(Session session) run,
);

/// How an instance pushes (Halkyon's ADR 0054): its VAPID keys, its
/// address as their subject, the distributors its operator allows, and
/// what resolves, posts and waits, which tests replace.
final class PushSettings {
  PushSettings({
    required this.vapid,
    required this.subject,
    this.distributors = const {},
    this.resolve = _lookup,
    PushSender? sender,
    this.schedule,
  }) : sender = sender ?? HttpPushSender();

  /// The instance's VAPID key pair (D11).
  final P256Keys vapid;

  /// The instance's address, which every push names as its sender
  /// (`https://halkyon.li`).
  final String subject;

  /// The hosts pushed to alone (`PUSH_DISTRIBUTORS`); every public one
  /// where empty (D10).
  final Set<String> distributors;

  /// Looks up a distributor's addresses.
  final Resolve resolve;

  /// Posts a push.
  final PushSender sender;

  /// Waits for a folded push; a timer and a session of the pod's own where
  /// null.
  final PushSchedule? schedule;

  /// The addresses waiting for their minute to be up.
  final waiting = <UuidValue>{};
}

/// How [pod]'s instance pushes; null where its operator set no VAPID key
/// (`pushVapidPrivateKey` in the passwords: 32 bytes, base64url), and the
/// instance pushes to nobody. Throws a [StateError] for a key that isn't
/// one.
PushSettings? pushSettingsOf(Serverpod pod) =>
    (_settingsOf[pod] ??= (settings: _fromPod(pod))).settings;

/// Puts [settings] in place of what [pod]'s passwords and environment say,
/// null meaning no pushes: tests do.
void usePush(Serverpod pod, PushSettings? settings) =>
    _settingsOf[pod] = (settings: settings);

final _settingsOf = Expando<({PushSettings? settings})>('Push settings');

PushSettings? _fromPod(Serverpod pod) {
  final key = pod.getPassword('pushVapidPrivateKey') ?? '';
  if (key.isEmpty) {
    return null;
  }
  final List<int> private;
  try {
    private = base64Url.decode(base64Url.normalize(key.trim()));
  } on FormatException {
    throw StateError('The password pushVapidPrivateKey is not base64url.');
  }
  if (private.length != 32) {
    throw StateError(
      'The password pushVapidPrivateKey holds ${private.length} bytes: '
      'it is a P-256 private key of 32 (`instance secrets` makes one, '
      'ADR 0057).',
    );
  }
  return PushSettings(
    vapid: vapidKeysOf(Uint8List.fromList(private)),
    subject: 'https://${pod.config.apiServer.publicHost}',
    distributors: pushDistributorsFrom(
      Platform.environment['PUSH_DISTRIBUTORS'],
    ),
  );
}

Future<List<InternetAddress>> _lookup(String host) =>
    InternetAddress.lookup(host);
