import 'dart:math';

import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';

/// A device id for Jellyfin: 32 random hexadecimal digits.
String newJellyfinDeviceId() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// [state] as JSON.
Map<String, Object?> jellyfinStateToJson(JellyfinState state) => {
  'deviceId': state.deviceId,
  if (state.account case final account?)
    'account': {
      'address': '${account.server.address}',
      'serverId': account.server.id,
      'serverName': account.server.name,
      'version': account.server.version,
      'userId': account.userId,
      'userName': account.userName,
      'token': account.token,
    },
};

/// The state [json] holds; a new device id where it holds none.
JellyfinState jellyfinStateFromJson(Object? json) {
  final map = json is Map<String, Object?> ? json : const <String, Object?>{};
  final account = map['account'];
  return JellyfinState(
    deviceId: switch (map['deviceId']) {
      final String id when id.isNotEmpty => id,
      _ => newJellyfinDeviceId(),
    },
    account: switch (account) {
      {
        'address': final String address,
        'serverId': final String serverId,
        'userId': final String userId,
        'token': final String token,
      } =>
        JellyfinAccount(
          server: JellyfinServer(
            address: Uri.parse(address),
            id: serverId,
            name: account['serverName'] as String? ?? '',
            version: account['version'] as String? ?? '',
          ),
          userId: userId,
          userName: account['userName'] as String? ?? '',
          token: token,
        ),
      _ => null,
    },
  );
}
