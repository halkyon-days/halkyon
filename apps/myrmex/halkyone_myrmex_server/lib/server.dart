import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_myrmex_server/src/generated/serverpod.dart';
import 'package:halkyone_myrmex_server/src/myrmex_base.dart';
import 'package:halkyone_myrmex_server/src/pruning.dart';
import 'package:halkyone_sync_server/halkyone_sync_server.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Myrmex's pod, set up as [run] starts it but not started: [run]
/// adds its routes and starts it, `bin/instance.dart` starts it quiet,
/// through [configOverride] (ADR 0057, D4).
Serverpod myrmexPod(
  List<String> args, {
  ServerpodConfig Function(ServerpodConfig)? configOverride,
}) {
  // The generated Serverpod is already connected with the generated code.
  final pod = Serverpod(
    args,
    configOverride: configOverride,
    // Its web app's origin alone, where the instance serves one (Halkyon's
    // ADR 0046, D3).
    httpResponseHeaders: apiResponseHeaders(),
  );
  // A push to the other devices of a space's members once a sync stored
  // rows there, so they sync while closed (Halkyon's ADR 0054, D2).
  pushAfterSync(pod);
  // What every Halkyon server has (ADR 0014): sign-in, the account and its
  // deletion, the pruning, the instance's basics, set up for Myrmex; a member
  // of the instance's register where the operator names one (ADR 0016).
  HalkyonBase.configure(
    pod,
    myrmexBase(accounts: AccountsMode.fromEnvironment()),
  );
  // Token managers validate and issue authentication keys (halkyone_base's
  // auth_config.dart); people sign in with the module's own ways, a
  // password with TOTP and codes by mail (ADR 0055).
  pod.initializeAuthServices(
    tokenManagerBuilders: tokenManagerBuilders,
  );
  return pod;
}

/// The starting point of Myrmex's server.
Future<void> run(List<String> args) async {
  final pod = myrmexPod(args);

  // The calls between the instance's services, where it is a register with
  // members or a member (ADR 0016), on the web server; Caddy never forwards
  // them.
  addInstanceRoutes(pod);
  // What the app needs for passkeys (ADR 0077, D10, D11): its Android
  // releases named, and the page its Linux app opens in the browser.
  addAssetLinksRoute(pod);
  addPasskeyPageRoute(pod);
  // Its own register's pages (Halkyon Days' ADR 0045, D7), as Halkyon's
  // server serves its own: the privacy page (before the profile pages'
  // route, whose one segment would take it) and the profile pages,
  // `/@handle`.
  addPrivacyPageRoute(pod);
  addProfilePageRoute(pod);

  await pod.start();

  await schedulePruning(pod);
}
