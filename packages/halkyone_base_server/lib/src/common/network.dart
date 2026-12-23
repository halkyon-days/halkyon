import 'dart:io';
import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

// The network a request came from, which the per-network rate limits count
// by (codes by mail, password sign-ins, handle checks and proofs of the
// recovery phrase). Behind a reverse proxy every connection comes from
// the proxy, which would make each of those limits the whole instance's.
// So for a connection from a proxy the operator trusts (`TRUSTED_PROXIES`;
// deploy/compose.learn.yaml names Caddy), the visitor is the last address of
// `X-Forwarded-For`: the one the proxy saw itself and added (Caddy replaces
// what a visitor sends there unless that visitor is a proxy it trusts).
// Never the `Forwarded` header, which Caddy passes on as the visitor wrote
// it, and so never Serverpod's `remoteInfo`, which prefers that header.

/// The network [session]'s request came from (see above), as the limits
/// count it ([networkKeyOf]): its visitor's address, an IPv6 visitor's /64,
/// or `null` for a session without a request (tests, future calls), as the
/// limits have always taken it.
String networkOf(Session session) {
  final request = session.request;
  return networkKeyOf(
    visitorAddress(
      socket: request == null
          ? null
          : '${request.connectionInfo.remote.address}',
      forwardedFor: request?.headers['x-forwarded-for'],
      trustedProxies: trustedProxies(),
    ),
  );
}

/// The network the limits count [address] in: an IPv4 address itself, an
/// IPv6 address's /64 (`2001:db8:1:2::/64`; the second reading's M5), since
/// one household's line or one server gets a whole /64 and could turn
/// through its addresses past every limit; `null` for none.
String networkKeyOf(String? address) {
  final parsed = address == null ? null : InternetAddress.tryParse(address);
  if (parsed == null || parsed.type != InternetAddressType.IPv6) {
    return '$address';
  }
  final prefix = [...parsed.rawAddress.take(8), ...List.filled(8, 0)];
  return '${InternetAddress.fromRawAddress(Uint8List.fromList(prefix)).address}'
      '/64';
}

/// The address of the visitor whose connection came from [socket] (none
/// without one), with the `X-Forwarded-For` header lines [forwardedFor]: for
/// a connection from one of [trustedProxies], the header's last address;
/// otherwise, or where that is no address, [socket]'s own. An IPv4 address
/// written as IPv6 (`::ffff:192.0.2.1`, as the server's IPv6 socket sees an
/// IPv4 connection) is the IPv4 address.
String? visitorAddress({
  required String? socket,
  required Iterable<String>? forwardedFor,
  required Set<String> trustedProxies,
}) {
  if (socket == null) {
    return null;
  }
  final connection = _addressOf(socket) ?? socket;
  if (!trustedProxies.contains(connection)) {
    return connection;
  }
  final last = forwardedFor?.expand((line) => line.split(',')).lastOrNull;
  return (last == null ? null : _addressOf(last)) ?? connection;
}

/// The proxies this server takes `X-Forwarded-For` from: the operator's
/// `TRUSTED_PROXIES`, read once. Throws a [StateError] for a value that
/// isn't addresses, which hosts check as they start (`addInstanceRoutes`).
Set<String> trustedProxies() => _trustedProxies;

final _trustedProxies = trustedProxiesFrom(
  Platform.environment['TRUSTED_PROXIES'],
);

/// [value] (`TRUSTED_PROXIES`) as the addresses of the proxies trusted:
/// IP addresses separated by commas or spaces; none where unset or empty (as
/// Compose passes an unset variable). Throws a [StateError] for anything
/// else, such as a name or a network: the proxy's own address is what its
/// connections come from.
Set<String> trustedProxiesFrom(String? value) => {
  for (final entry in (value ?? '').split(RegExp(r'[\s,]+')))
    if (entry.isNotEmpty)
      _addressOf(entry) ??
          (throw StateError(
            'TRUSTED_PROXIES holds "$entry": it must be IP addresses, such '
            'as 172.30.80.2.',
          )),
};

/// [text] as an IP address in its usual form, an IPv4 address written as
/// IPv6 as the IPv4 address; null for anything else.
String? _addressOf(String text) {
  final address = InternetAddress.tryParse(text.trim());
  if (address == null) {
    return null;
  }
  final bytes = address.rawAddress;
  final mapped =
      address.type == InternetAddressType.IPv6 &&
      bytes.take(10).every((byte) => byte == 0) &&
      bytes[10] == 0xff &&
      bytes[11] == 0xff;
  return mapped
      ? InternetAddress.fromRawAddress(bytes.sublist(12)).address
      : address.address;
}
