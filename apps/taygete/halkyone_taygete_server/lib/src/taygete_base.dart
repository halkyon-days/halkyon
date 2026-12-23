import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_taygete_server/src/taygete_data.dart';

/// Where this project's source is published, which the instance names
/// unless its operator sets `SOURCE_URL`. Both licences require offering it
/// to the people who use the instance (AGPL-3.0-or-later for the app,
/// SSPL-1.0 for the server).
const upstreamSourceCodeUrl = 'https://code.halkyon.app/halkyon-days/halkyon';

/// The oldest build of the app this server works with (the number after `+`
/// in the app's version); apps below it are asked to update. Raise it in the
/// commit that breaks older apps, to the build of the first that works again.
///
/// 7 since SimpleLogin signs nobody in (ADR 0055, D8, decided 20 Nov 2026):
/// builds up to 6 (v0.6.0) ask for the ways in SimpleLogin offered and the
/// keys of its accounts, both gone; 7 signs in with a password alone.
const minimumAppBuild = 7;

/// Taygete's Android releases, known by their certificate: they alone may use
/// this host's passkeys (ADR 0077, D10).
const AndroidApp _androidApp = (
  package: 'one.halky.taygete',
  certificateSha256:
      '38:BD:ED:BA:9B:8D:3F:2B:77:DE:20:E1:4F:65:9E:0B:'
      'BE:66:7A:07:6C:0F:56:05:8E:80:95:B2:B4:11:8A:6D',
  opensLinks: false,
);

/// How Taygete sets halkyone_base up (ADR 0014), the module giving every
/// Halkyon server its sign-in, the account and its deletion, the pruning and
/// the instance's basics: the instance says it serves `taygete` (the app accepts
/// only such an instance; never change it), sign-in mails name the app, and
/// the instance names this project's source. A person's workouts go with
/// them ([deleteTaygeteData]). It holds the instance's
/// register, or is a member of the one [accounts] names (ADR 0016; the
/// server reads it from the operator's environment, `ACCOUNT_REGISTER_URL`).
/// The server sets it up before it starts (`server.dart`), and so do its
/// tests.
HalkyonBase taygeteBase({AccountsMode accounts = const HoldsRegister()}) =>
    HalkyonBase(
      app: 'taygete',
      appName: 'Taygete',
      upstreamSourceCodeUrl: upstreamSourceCodeUrl,
      minimumAppBuild: minimumAppBuild,
      deletePersonData: const [deleteTaygeteData],
      accounts: accounts,
      androidApp: _androidApp,
    );
