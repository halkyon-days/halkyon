// How Taygete is released (`dart run tool/release.dart taygete`): the
// release tool's configuration of it, registered in tool/src/release/apps.dart.
import '../../tool/src/release/app_release.dart';

/// Taygete's releases: the APK alone (Taygete is Android's: Health
/// Connect, the recorder's foreground service, the Polar Loop), connecting
/// to taygete.li, published on code.halkyon.app and in the project's
/// F-Droid repository beside Halkyon and Myrmex.
const taygeteRelease = AppRelease(
  id: 'taygete',
  name: 'Taygete',
  applicationId: 'one.halky.taygete',
  directory: 'apps/taygete',
  flutterPackage: 'apps/taygete/halkyone_taygete_flutter',
  artifactName: 'taygete',
  serverUrl: 'https://taygete.li/',
  forgejo: 'https://code.halkyon.app',
  repository: 'halkyon-days/halkyon',
  // A PKCS #12 keystore of its own outside the repository (also in the
  // maintainer's password manager), as Halkyon's: it is the app's identity,
  // and lost, installed apps can't be updated. Train's, its path and alias
  // kept as Myrmex kept Todo's (ADR 0056, D5).
  android: AndroidSigning(
    certificateFile: 'tool/release/taygete-android-certificate.sha256',
    keystoreVariable: 'TAYGETE_ANDROID_KEYSTORE',
    defaultKeystore: '.local/share/halkyon-train/android-release.p12',
    aliasVariable: 'TAYGETE_ANDROID_KEY_ALIAS',
    defaultAlias: 'halkyon-train',
  ),
  fdroid: FdroidListing(
    script: 'tool/fdroid_repo.sh',
    listing: 'tool/release/fdroid',
    indexCertificateFile: 'tool/release/fdroid-index-certificate.sha256',
    repositoryUrl: 'https://halkyon.app/fdroid/repo',
  ),
  // The desktop's Taygete (ADR 0030, D62), built in a clone of its own as
  // Todo's (`SnapRelease.projectPath`), the root's snap/ being Learn's; to the
  // Store's edge channel, `taygete` registered anew (ADR 0056, D10),
  // `halkyon-train` closed.
  snap: SnapRelease(
    name: 'taygete',
    part: 'taygete',
    directory: 'apps/taygete/snap',
    storeChannel: 'edge',
  ),
  // Its releases were tagged train-v0.1.0 and so on as Halkyon Train.
  legacyTagPrefixes: ['train-v'],
  // Its packages were in apps/train until renamed (20 Nov 2026, ADR 0056).
  formerPaths: ['apps/train'],
  // Its server images (ADR 0057, D1), which an instance pulls, and its
  // sidecars', which serve Taygete alone (D2a): the map's tiles and the
  // routes' BRouter.
  images: [
    ServerImage(
      name: 'taygete-server',
      dockerfile: 'apps/taygete/halkyone_taygete_server/Dockerfile',
    ),
    ServerImage(
      name: 'taygete-maps',
      dockerfile: 'apps/taygete/sidecars/maps/Dockerfile',
    ),
    ServerImage(
      name: 'taygete-routing',
      dockerfile: 'apps/taygete/sidecars/routing/Dockerfile',
    ),
  ],
);
