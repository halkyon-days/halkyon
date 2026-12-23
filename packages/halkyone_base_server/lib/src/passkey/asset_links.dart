import 'dart:convert';

import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:serverpod/serverpod.dart';

/// The instance's `assetlinks.json` (ADR 0077, D10): [app]'s releases, known
/// by their certificate, may use the passkeys of this host, and open its
/// links where the app claims them (ADR 0055, D10).
String assetLinks(AndroidApp app) => jsonEncode([
  {
    'relation': [
      'delegate_permission/common.get_login_creds',
      if (app.opensLinks) 'delegate_permission/common.handle_all_urls',
    ],
    'target': {
      'namespace': 'android_app',
      'package_name': app.package,
      'sha256_cert_fingerprints': [app.certificateSha256],
    },
  },
]);

/// Serves [assetLinks] at `/.well-known/assetlinks.json` on [pod]'s web
/// server, where the host names its Android app (`HalkyonBase.androidApp`);
/// before the profile pages' route.
void addAssetLinksRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  if (HalkyonBase.of(pod).androidApp case final app?) {
    pod.webServer.addRoute(
      _AssetLinksRoute(assetLinks(app)),
      '/.well-known/assetlinks.json',
    );
  }
}

class _AssetLinksRoute(final String _links) extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async =>
      Response.ok(
        body: Body.fromString(_links, mimeType: MimeType.json),
      );
}
