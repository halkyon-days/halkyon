import 'dart:io';

import 'package:serverpod/serverpod.dart';

/// The headers every API response carries (Halkyon's ADR 0046, D3): where the
/// instance serves a web app, it allows that app's origin alone; without one,
/// Serverpod's default, which allows any (development, and an instance
/// without a web app). Passed as `Serverpod(args, httpResponseHeaders: …)`.
///
/// The apps send their session as a bearer token, never a cookie, so another
/// origin's page couldn't act as anyone even with `*`; the one origin keeps
/// it so for the plain calls, should that ever change. An extension's page
/// reaches them anyway under its host permission (Halkyon's ADR 0047, D12).
Headers? apiResponseHeaders() => apiResponseHeadersFor(webAppOrigin());

/// The instance's web app's origin, if it serves one ([webAppOriginOf] the
/// server's environment).
String? webAppOrigin() => webAppOriginOf(Platform.environment);

/// The web app's origin in [environment]: `WEB_APP_ORIGIN`, or
/// `SERVERPOD_ALLOWED_ORIGINS` where a compose file from before 23 Nov 2026
/// sets it alone ([webAppOriginFrom]). Serverpod reads the latter itself
/// too and refuses a WebSocket from any other origin, which refused the
/// reading companion's sync, whose origin Firefox makes anew for every
/// install (Halkyon's ADR 0047, D14); the kit sets the former alone, so
/// Serverpod takes a WebSocket from any origin, as Bitwarden's hub does,
/// the session's bearer token saying who it is.
String? webAppOriginOf(Map<String, String> environment) => webAppOriginFrom(
  switch (environment['WEB_APP_ORIGIN']) {
    final origin? when origin.trim().isNotEmpty => origin,
    _ => environment['SERVERPOD_ALLOWED_ORIGINS'],
  },
);

/// [apiResponseHeaders] for [allowed], the web app's origin or null for none.
Headers? apiResponseHeadersFor(String? allowed) {
  if (allowed == null) {
    return null;
  }
  return Headers.build((headers) {
    headers
      ..accessControlAllowOrigin = AccessControlAllowOriginHeader.origin(
        origin: Origin.parse(allowed),
      )
      // Serverpod's default: its calls are POSTs.
      ..accessControlAllowMethods = AccessControlAllowMethodsHeader.methods([
        Method.post,
      ]);
  });
}

/// [value] as the web app's one origin, as browsers send it (lowercase, no
/// trailing slash, as Serverpod compares it); null when unset or empty
/// (Compose passes unset variables on as empty strings). Throws a
/// [StateError] for several origins, which one response header can't name,
/// and for what isn't an origin, so a server set wrongly doesn't start.
String? webAppOriginFrom(String? value) {
  final origins = [
    for (final each in (value ?? '').split(','))
      if (each.trim().toLowerCase().replaceFirst(RegExp(r'/+$'), '')
          case final origin when origin.isNotEmpty)
        origin,
  ];
  switch (origins) {
    case []:
      return null;
    case [final origin]:
      final uri = Uri.tryParse(origin);
      if (uri == null ||
          !uri.hasScheme ||
          uri.host.isEmpty ||
          uri.path.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment) {
        throw StateError(
          'WEB_APP_ORIGIN: "$origin" is no origin '
          '(scheme://host[:port])',
        );
      }
      return origin;
    default:
      throw StateError(
        'WEB_APP_ORIGIN names ${origins.length} origins; an '
        'instance serves one web app, whose origin alone the API allows',
      );
  }
}
