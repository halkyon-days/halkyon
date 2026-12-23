import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:html/parser.dart' as html;
import 'package:serverpod/serverpod.dart';

// A profile's links are verified as Mastodon verifies them (Halkyon's
// ADR 0011): the page a link points to links back to the person's profile
// page with `rel="me"`. Checking means the instance fetches pages people name,
// so it fetches only HTTPS pages on public addresses, the address it checked
// being the one it connects to, a little of each, briefly.

/// A page as fetched: where it ended up after redirects, and its HTML.
typedef FetchedPage = ({Uri url, String html});

/// Fetches the pages profile links point to. Tests answer with pages of
/// their own.
abstract interface class LinkFetcher {
  /// The HTML page at [link]; null when it can't be had, or mustn't be.
  Future<FetchedPage?> fetch(Uri link);
}

/// How this instance fetches the pages profile links point to: tests put
/// their own [fetcher].
final class LinkChecks {
  LinkChecks._(this.fetcher);

  factory LinkChecks.of(Serverpod pod) => _ofPod[pod] ??= LinkChecks._(
    SafeLinkFetcher(
      userAgent:
          '${HalkyonBase.of(pod).appName} '
          '(+https://${pod.config.apiServer.publicHost}; '
          'checks rel="me" back-links of profiles)',
    ),
  );

  static final _ofPod = Expando<LinkChecks>('Link checks');

  /// What fetches the pages.
  LinkFetcher fetcher;
}

/// Those of [links] whose pages link back to [profileUrl] with `rel="me"`,
/// in their order; the pages fetched at once.
Future<List<String>> verifiedLinksOf(
  LinkFetcher fetcher,
  List<String> links, {
  required Uri profileUrl,
}) async {
  final linkingBack = await Future.wait([
    for (final link in links)
      switch (Uri.tryParse(link)) {
        final uri? =>
          fetcher
              .fetch(uri)
              .then(
                (page) =>
                    page != null &&
                    linksBackTo(
                      page.html,
                      pageUrl: page.url,
                      profileUrl: profileUrl,
                    ),
              ),
        null => Future.value(false),
      },
  ]);
  return [
    for (final (i, link) in links.indexed)
      if (linkingBack[i]) link,
  ];
}

/// Whether [page], the HTML at [pageUrl], links back to [profileUrl]: an
/// `<a>` or `<link>` whose `rel` holds `me` and whose address, resolved on
/// the page, is the profile page's, compared without case (hosts and handles
/// have none), a trailing slash, a query or a fragment.
bool linksBackTo(
  String page, {
  required Uri pageUrl,
  required Uri profileUrl,
}) {
  final wanted = _comparable(profileUrl);
  for (final element
      in html.parse(page).querySelectorAll('a[rel], link[rel]')) {
    final rel = element.attributes['rel']!.toLowerCase().split(RegExp(r'\s+'));
    final href = element.attributes['href'];
    if (!rel.contains('me') || href == null) {
      continue;
    }
    try {
      if (_comparable(pageUrl.resolve(href.trim())) == wanted) {
        return true;
      }
    } on FormatException {
      continue;
    }
  }
  return false;
}

/// [url] as profile pages compare.
String _comparable(Uri url) {
  var path = url.path.toLowerCase();
  while (path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  final port = url.hasPort ? ':${url.port}' : '';
  return '${url.scheme.toLowerCase()}://${url.host.toLowerCase()}$port$path';
}

/// Whether [address] is one anybody on the internet reaches: never the
/// instance itself or a network it is on (loopback, private, link-local,
/// shared, unique local), nor an address kept for special uses
/// (documentation, benchmarking, multicast, reserved), nor such an IPv4
/// address inside an IPv6 one.
bool isPublicAddress(InternetAddress address) {
  final bytes = address.rawAddress;
  switch (address.type) {
    case InternetAddressType.IPv4:
      return _isPublicV4(bytes);
    case InternetAddressType.IPv6:
      // IPv4-mapped (::ffff:0:0/96) and NAT64 (64:ff9b::/96): as the IPv4
      // address inside.
      if (_startsWith(bytes, const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 255, 255]) ||
          _startsWith(bytes, const [
            0,
            0x64,
            0xff,
            0x9b,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
          ])) {
        return _isPublicV4(bytes.sublist(12));
      }
      // 6to4 (2002::/16): as the IPv4 address it carries.
      if (_startsWith(bytes, const [0x20, 0x02])) {
        return _isPublicV4(bytes.sublist(2, 6));
      }
      // Only global unicast (2000::/3), without the IETF's protocol
      // assignments (2001::/23) and documentation (2001:db8::/32).
      return bytes[0] & 0xe0 == 0x20 &&
          !(bytes[0] == 0x20 && bytes[1] == 0x01 && bytes[2] < 0x02) &&
          !_startsWith(bytes, const [0x20, 0x01, 0x0d, 0xb8]);
    default:
      return false;
  }
}

bool _isPublicV4(List<int> bytes) {
  final [a, b, c, _] = bytes;
  return !(a == 0 || // this network
      a == 10 || // private
      a == 127 || // loopback
      a >= 224 || // multicast, reserved, broadcast
      (a == 100 && b >= 64 && b < 128) || // shared address space
      (a == 169 && b == 254) || // link-local
      (a == 172 && b >= 16 && b < 32) || // private
      (a == 192 && b == 168) || // private
      (a == 192 && b == 0 && (c == 0 || c == 2)) || // protocols, documentation
      (a == 192 && b == 88 && c == 99) || // 6to4 relays
      (a == 198 && (b == 18 || b == 19)) || // benchmarking
      (a == 198 && b == 51 && c == 100) || // documentation
      (a == 203 && b == 0 && c == 113)); // documentation
}

bool _startsWith(List<int> bytes, List<int> prefix) {
  for (final (i, byte) in prefix.indexed) {
    if (bytes[i] != byte) {
      return false;
    }
  }
  return true;
}

/// [LinkFetcher] over HTTPS on port 443 only, to public addresses only: the
/// host's addresses are looked up and checked ([isPublicAddress]) before
/// connecting, and the connection goes to the address checked, the
/// certificate verified for the host, so no lookup in between can send it
/// elsewhere. At most [maxRedirects] redirects, each checked anew, and
/// [maxBytes] of an HTML page within [timeout]; no proxy, no cookies.
final class SafeLinkFetcher implements LinkFetcher {
  SafeLinkFetcher({required this.userAgent});

  /// How the instance names itself to the sites it asks.
  final String userAgent;

  static const maxRedirects = 3;
  static const maxBytes = 1024 * 1024;
  static const timeout = Duration(seconds: 10);

  @override
  Future<FetchedPage?> fetch(Uri link) async {
    if (!_fetchable(link)) {
      return null;
    }
    final client = HttpClient()
      ..userAgent = userAgent
      ..connectionTimeout = const Duration(seconds: 5)
      ..findProxy = ((_) => 'DIRECT')
      ..connectionFactory = _connect;
    try {
      return await _fetch(client, link).timeout(timeout);
    } on Object {
      // Unreachable, not public, not HTML, too slow, too large: unchecked.
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<FetchedPage?> _fetch(HttpClient client, Uri link) async {
    var url = link;
    for (var redirects = 0; redirects <= maxRedirects; redirects++) {
      if (!_fetchable(url)) {
        return null;
      }
      final request = await client.getUrl(url);
      request
        ..followRedirects = false
        ..headers.set(
          HttpHeaders.acceptHeader,
          'text/html, application/xhtml+xml',
        );
      final response = await request.close();
      if (const {301, 302, 303, 307, 308}.contains(response.statusCode)) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null) {
          return null;
        }
        url = url.resolve(location);
        continue;
      }
      final type = response.headers.contentType?.mimeType;
      if (response.statusCode != 200 ||
          !(type == 'text/html' || type == 'application/xhtml+xml')) {
        await response.drain<void>();
        return null;
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response) {
        bytes.add(chunk);
        if (bytes.length > maxBytes) {
          return null;
        }
      }
      return (
        url: url,
        html: utf8.decode(bytes.takeBytes(), allowMalformed: true),
      );
    }
    return null;
  }

  static bool _fetchable(Uri url) =>
      url.isScheme('https') &&
      url.host.isNotEmpty &&
      url.port == 443 &&
      url.userInfo.isEmpty;

  /// A TLS connection to [url]'s host, through the address checked.
  static Future<ConnectionTask<Socket>> _connect(
    Uri url,
    String? proxyHost,
    int? proxyPort,
  ) async {
    final literal = InternetAddress.tryParse(url.host);
    final addresses = literal != null
        ? [literal]
        : await InternetAddress.lookup(url.host);
    if (addresses.isEmpty || !addresses.every(isPublicAddress)) {
      throw SocketException('${url.host} is no public address.');
    }
    final task = await Socket.startConnect(addresses.first, url.port);
    return ConnectionTask.fromSocket(
      task.socket.then((socket) => SecureSocket.secure(socket, host: url.host)),
      task.cancel,
    );
  }
}
