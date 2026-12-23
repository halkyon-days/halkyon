import 'package:equatable/equatable.dart';

/// An instance of a Halkyon app: a server people keep their data on, by its
/// address (`https://halkyon.li/`).
final class const Instance._(
  /// Its address: HTTPS unless the person said otherwise, with a path
  /// ending in `/`, and nothing after it.
  final Uri url,
) with Equatable {
  /// The instance at [address] as a person types it or a build names it:
  /// `learn.example.org`, with `https://` or without, with a port or a path
  /// or not; null for an address that can't be one. Its host is a domain of
  /// two labels or more, an IP address, or `localhost`: a single word
  /// (`todo`) is refused as typed rather than looked for, as no instance on
  /// the internet has one. Without a scheme it is HTTPS, but on this
  /// machine, where a server running has no certificate: HTTP (the
  /// developer's review, 9 Nov 2026).
  static Instance? parse(String address) {
    var text = address.trim();
    if (text.isEmpty || text.contains(RegExp(r'\s'))) {
      return null;
    }
    final typedScheme = text.contains('://');
    if (!typedScheme) {
      text = 'https://$text';
    }
    var url = Uri.tryParse(text);
    if (url == null ||
        !(url.isScheme('https') || url.isScheme('http')) ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        !_isHost(url.host)) {
      return null;
    }
    if (!typedScheme && _isThisMachine(url.host)) {
      url = url.replace(scheme: 'http');
    }
    final path = url.path.endsWith('/') ? url.path : '${url.path}/';
    return Instance._(
      Uri(
        scheme: url.scheme,
        host: url.host.toLowerCase(),
        port: url.hasPort ? url.port : null,
        path: path,
      ),
    );
  }

  /// The instance a web app served at [page] uses (Halkyon's ADR 0046, D3,
  /// D10, D16): from `app.<domain>`, `https://<domain>/`, where the instance
  /// serves its API; from any other host, as while developing on this
  /// machine, [built], the one the build names. So one build serves every
  /// instance.
  static Instance servingPage(Uri page, {required Instance built}) {
    final host = page.host.toLowerCase();
    if (!host.startsWith('app.')) {
      return built;
    }
    final domain = host.substring('app.'.length);
    if (!domain.contains('.') || _ipBytes(domain) != null) {
      return built;
    }
    return Instance.parse('https://$domain/') ?? built;
  }

  /// Whether what the app sends there is safe on the way: over HTTPS, or
  /// over plain HTTP to this machine alone (`localhost`, `127.0.0.0/8`,
  /// `::1`), which never leaves it. Plain HTTP anywhere else would let
  /// anyone on the way read and change it: the proofs that sign in, the
  /// keys' wrappings, every request a session carries (ADR 0017).
  bool get isSecure => url.isScheme('https') || _isThisMachine(url.host);

  /// Whether [host] is this machine: `localhost`, `127.0.0.0/8` or `::1`.
  static bool _isThisMachine(String host) =>
      host.toLowerCase() == 'localhost' ||
      switch (_ipBytes(host)) {
        [127, _, _, _] => true,
        final List<int> bytes when bytes.length == 16 => bytes.indexed.every(
          (byte) => byte.$2 == (byte.$1 == 15 ? 1 : 0),
        ),
        _ => false,
      };

  /// [host]'s bytes where it is an IP address (IPv6 without its brackets,
  /// as a [Uri] holds it), else null; parsed in Dart itself, which the web
  /// can do too.
  static List<int>? _ipBytes(String host) {
    for (final parse in [Uri.parseIPv4Address, Uri.parseIPv6Address]) {
      try {
        return parse(host);
      } on FormatException {
        // Not this kind of address.
      }
    }
    return null;
  }

  /// Whether [host] can be an instance's: an IP address, `localhost`, or a
  /// domain of two labels or more, none empty.
  static bool _isHost(String host) =>
      _ipBytes(host) != null ||
      host.toLowerCase() == 'localhost' ||
      (host.contains('.') && !host.split('.').any((label) => label.isEmpty));

  /// How people know it: its host, with the port if it has one
  /// (`halkyon.li`, `localhost:8080`).
  String get name => url.hasPort ? '${url.host}:${url.port}' : url.host;

  /// Its address as the name of a folder or a shelf, where a device or a
  /// browser keeps what it holds of the account on it: `learn.example.org`,
  /// `localhost_8080`, `example.org_learn` for one under a path. The scheme
  /// is left out, so `http://` and `https://` on one host share it.
  String get placeName {
    final path = url.path;
    return '$name${path == '/' ? '' : path}'
        .replaceAll(RegExp(r'/+$'), '')
        .replaceAll(RegExp('[^a-z0-9.-]'), '_');
  }

  @override
  List<Object?> get props => [url];

  @override
  String toString() => '$url';
}
