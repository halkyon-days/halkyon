// How Enhydra is released (`dart run tool/release.dart enhydra`): the
// release tool's configuration of it, registered in tool/src/release/apps.dart.
import '../../tool/src/release/app_release.dart';

/// Enhydra's releases (ADR 0038, step 7; first released 22 Nov 2026): the APK
/// and the snap, both connecting to enhydra.li (ADR 0056, D6), published on
/// code.halkyon.app, the APK in the project's F-Droid repository beside
/// Halkyon, Myrmex and Taygete, and the server's image an instance pulls.
const enhydraRelease = AppRelease(
  id: 'enhydra',
  name: 'Enhydra',
  applicationId: 'one.halky.enhydra',
  directory: 'apps/enhydra',
  flutterPackage: 'apps/enhydra/halkyone_enhydra_flutter',
  artifactName: 'enhydra',
  serverUrl: 'https://enhydra.li/',
  forgejo: 'https://code.halkyon.app',
  repository: 'halkyon-days/halkyon',
  // A PKCS #12 keystore of its own outside the repository (also in the
  // maintainer's password manager), as every app's: it is the app's identity,
  // and lost, installed apps can't be updated; one key for several apps would
  // let either's build pass for the other's update. Made new for Enhydra, under
  // Halkyon Days' names (ADR 0045, D10).
  android: AndroidSigning(
    certificateFile: 'tool/release/enhydra-android-certificate.sha256',
    keystoreVariable: 'ENHYDRA_ANDROID_KEYSTORE',
    defaultKeystore: '.local/share/halkyone-enhydra/android-release.p12',
    aliasVariable: 'ENHYDRA_ANDROID_KEY_ALIAS',
    defaultAlias: 'halkyone-enhydra',
  ),
  fdroid: FdroidListing(
    script: 'tool/fdroid_repo.sh',
    listing: 'tool/release/fdroid',
    indexCertificateFile: 'tool/release/fdroid-index-certificate.sha256',
    repositoryUrl: 'https://halkyon.app/fdroid/repo',
  ),
  // Built in a clone of its own (`SnapRelease.projectPath`), as every app's,
  // to the Store's edge channel.
  snap: SnapRelease(
    name: 'enhydra',
    part: 'enhydra',
    directory: 'apps/enhydra/snap',
    storeChannel: 'edge',
  ),
  // Its packages were in apps/meditate until renamed (20 Nov 2026, ADR 0056);
  // never released as Halkyon Meditate, so no tags of its own before.
  formerPaths: ['apps/meditate'],
  // Its server's image (ADR 0057, D1), which an instance pulls.
  images: [
    ServerImage(
      name: 'enhydra-server',
      dockerfile: 'apps/enhydra/halkyone_enhydra_server/Dockerfile',
    ),
  ],
);
