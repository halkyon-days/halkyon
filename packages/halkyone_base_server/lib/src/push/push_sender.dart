import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// Posts a push to a distributor (Halkyon's ADR 0054, D10).
abstract interface class PushSender {
  /// Posts [body] with [headers] to [address], connecting to [at], the
  /// address its host was checked to have; returns the HTTP status.
  Future<int> post(
    Uri address, {
    required InternetAddress at,
    required Map<String, String> headers,
    required Uint8List body,
  });
}

/// Posts over HTTPS to the address checked, never to the name again (D10):
/// the TLS certificate is checked for the URL's host, no redirect is
/// followed, the answer's body is never read, and it gives up after
/// [timeout].
final class HttpPushSender implements PushSender {
  HttpPushSender({
    this.timeout = const Duration(seconds: 5),
    this._context,
  });

  /// How long a push may take, connecting included.
  final Duration timeout;

  final SecurityContext? _context;

  @override
  Future<int> post(
    Uri address, {
    required InternetAddress at,
    required Map<String, String> headers,
    required Uint8List body,
  }) async {
    final client = HttpClient(context: _context)
      ..connectionTimeout = timeout
      ..findProxy = ((_) => 'DIRECT')
      ..connectionFactory = (uri, proxyHost, proxyPort) async =>
          ConnectionTask.fromSocket(
            Socket.connect(at, uri.port, timeout: timeout).then(
              (socket) => SecureSocket.secure(
                socket,
                host: uri.host,
                context: _context,
              ),
            ),
            () {},
          );
    try {
      return await () async {
        final request = await client.postUrl(address)
          ..followRedirects = false
          ..contentLength = body.length;
        headers.forEach(request.headers.set);
        request.add(body);
        final response = await request.close();
        final status = response.statusCode;
        await response.listen(null).cancel();
        return status;
      }().timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }
}
