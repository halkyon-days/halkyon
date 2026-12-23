import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/generated/protocol.dart';

/// Looks up the addresses a host name has.
typedef Resolve = Future<List<InternetAddress>> Function(String host);

/// The address to push to [address] at (Halkyon's ADR 0054, D10): an
/// https URL on its default port, without a user, its host one of
/// [allowedHosts] where any are named, every address [resolve] finds for
/// it public. The caller connects to the address returned, not to the name
/// again, so a name answering otherwise the second time reaches nothing
/// behind it. Throws [PushAddressRefusedException].
Future<InternetAddress> checkedPushTarget(
  Uri address, {
  required Set<String> allowedHosts,
  Resolve resolve = _lookup,
}) async {
  if (address.scheme != 'https' ||
      address.host.isEmpty ||
      address.userInfo.isNotEmpty ||
      address.port != 443) {
    throw PushAddressRefusedException(reason: PushAddressRefusal.notHttps);
  }
  final host = address.host.toLowerCase();
  if (allowedHosts.isNotEmpty && !allowedHosts.contains(host)) {
    throw PushAddressRefusedException(
      reason: PushAddressRefusal.distributorNotAllowed,
    );
  }
  final literal = InternetAddress.tryParse(host);
  final List<InternetAddress> found;
  try {
    found = literal != null ? [literal] : await resolve(host);
  } on SocketException {
    throw PushAddressRefusedException(reason: PushAddressRefusal.notPublic);
  }
  if (found.isEmpty || !found.every(isPublicAddress)) {
    throw PushAddressRefusedException(reason: PushAddressRefusal.notPublic);
  }
  return found.first;
}

/// The hosts `PUSH_DISTRIBUTORS` names, by commas or spaces, lower case;
/// none (every public host) where [value] is unset or blank.
Set<String> pushDistributorsFrom(String? value) => {
  for (final host in (value ?? '').split(RegExp(r'[\s,]+')))
    if (host.isNotEmpty) host.toLowerCase(),
};

/// Whether [address] is on the public internet: IPv4 outside the ranges
/// IANA reserves for special use (RFC 6890: this network, private,
/// shared, loopback, link-local, documentation, benchmarking, multicast,
/// reserved, broadcast), IPv6 in global unicast (`2000::/3`) outside
/// documentation and the 6to4 and Teredo ranges, which carry IPv4
/// addresses within. Mapped and translated IPv4 is refused as a whole.
bool isPublicAddress(InternetAddress address) {
  final bytes = address.rawAddress;
  return switch (address.type) {
    InternetAddressType.IPv4 => _publicV4(bytes),
    InternetAddressType.IPv6 => _publicV6(bytes),
    _ => false,
  };
}

bool _publicV4(Uint8List b) {
  bool within(List<int> prefix, int bits) {
    for (var i = 0; i < bits; i++) {
      final mask = 0x80 >> (i % 8);
      if ((b[i ~/ 8] & mask) != (prefix[i ~/ 8] & mask)) {
        return false;
      }
    }
    return true;
  }

  const reserved = [
    ([0, 0, 0, 0], 8),
    ([10, 0, 0, 0], 8),
    ([100, 64, 0, 0], 10),
    ([127, 0, 0, 0], 8),
    ([169, 254, 0, 0], 16),
    ([172, 16, 0, 0], 12),
    ([192, 0, 0, 0], 24),
    ([192, 0, 2, 0], 24),
    ([192, 88, 99, 0], 24),
    ([192, 168, 0, 0], 16),
    ([198, 18, 0, 0], 15),
    ([198, 51, 100, 0], 24),
    ([203, 0, 113, 0], 24),
    ([224, 0, 0, 0], 4),
    ([240, 0, 0, 0], 4),
  ];
  return !reserved.any((range) => within(range.$1, range.$2));
}

bool _publicV6(Uint8List b) {
  // Global unicast, 2000::/3.
  if (b[0] & 0xe0 != 0x20) {
    return false;
  }
  final first = (b[0] << 8) | b[1];
  final second = (b[2] << 8) | b[3];
  return !(
  // 2001::/23: IETF protocols, Teredo (2001::/32) among them.
  (first == 0x2001 && second < 0x0200) ||
      // 2001:db8::/32: documentation.
      (first == 0x2001 && second == 0x0db8) ||
      // 2002::/16: 6to4.
      first == 0x2002 ||
      // 3fff::/20: documentation.
      (first == 0x3fff && second < 0x1000));
}

Future<List<InternetAddress>> _lookup(String host) =>
    InternetAddress.lookup(host);
