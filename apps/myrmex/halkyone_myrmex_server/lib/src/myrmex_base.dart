import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_myrmex_server/src/attachment/myrmex_files.dart';
import 'package:halkyone_myrmex_server/src/myrmex_data.dart';
import 'package:halkyone_sync_server/halkyone_sync_server.dart';

/// Where this project's source is published, which the instance names
/// unless its operator sets `SOURCE_URL`. Both licences require offering it
/// to the people who use the instance (AGPL-3.0-or-later for the app,
/// SSPL-1.0 for the server).
const upstreamSourceCodeUrl = 'https://code.halkyon.app/halkyon-days/halkyon';

/// The oldest build of the app this server works with (the number after `+`
/// in the app's version); apps below it are asked to update. Raise it in the
/// commit that breaks older apps, to the build of the first that works again.
///
/// 10 since SimpleLogin signs nobody in (ADR 0055, D8, decided 20 Nov 2026):
/// builds up to 9 (v0.9.0) ask for the ways in SimpleLogin offered and the
/// keys of its accounts, both gone; 10 signs in with a password alone.
const minimumAppBuild = 10;

/// Myrmex's Android releases, known by their certificate: they alone may use
/// this host's passkeys (ADR 0077, D10).
const AndroidApp _androidApp = (
  package: 'one.halky.myrmex',
  certificateSha256:
      '89:12:93:D9:E2:17:47:55:F2:6B:08:E1:56:03:C7:E5:'
      '25:35:1E:E6:DB:AD:3F:23:5A:A4:F6:69:3D:9B:FF:CD',
  opensLinks: false,
);

/// How Myrmex sets halkyone_base up (ADR 0014), the module giving every
/// Halkyon server its sign-in, the account and its deletion, the pruning and
/// the instance's basics: the instance says it serves `myrmex` (the app accepts
/// only such an instance; never change it), sign-in mails name the app, and
/// the instance names this project's source. A person's projects and keys go
/// with them ([deleteMyrmexData]). It holds the instance's
/// register, or is a member of the one [accounts] names (ADR 0016; the
/// server reads it from the operator's environment, `ACCOUNT_REGISTER_URL`).
/// It keeps the files attached to tasks and comments ([myrmexFiles], ADR 0043),
/// and the projects people share as the module's shared spaces, on its sync
/// engine ([SyncSpaceGrants], ADR 0052).
/// The server sets it up before it starts (`server.dart`), and so do its
/// tests.
HalkyonBase myrmexBase({AccountsMode accounts = const HoldsRegister()}) =>
    HalkyonBase(
      app: 'myrmex',
      appName: 'Myrmex',
      upstreamSourceCodeUrl: upstreamSourceCodeUrl,
      minimumAppBuild: minimumAppBuild,
      deletePersonData: const [deleteMyrmexData],
      accounts: accounts,
      androidApp: _androidApp,
      files: myrmexFiles,
      spaces: SyncSpaceGrants(),
    );
