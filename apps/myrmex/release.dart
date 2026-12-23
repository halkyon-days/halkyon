// How Myrmex is released (`dart run tool/release.dart myrmex`): the
// release tool's configuration of it, registered in tool/src/release/apps.dart.
import '../../tool/src/release/app_release.dart';

/// Myrmex's releases (ADR 0033, step 5): the APK and the snap, both
/// connecting to myrmex.li, published on code.halkyon.app, the APK in
/// the project's F-Droid repository beside Learn and Taygete.
const myrmexRelease = AppRelease(
  id: 'myrmex',
  name: 'Myrmex',
  applicationId: 'one.halky.myrmex',
  directory: 'apps/myrmex',
  flutterPackage: 'apps/myrmex/halkyone_myrmex_flutter',
  artifactName: 'myrmex',
  serverUrl: 'https://myrmex.li/',
  forgejo: 'https://code.halkyon.app',
  repository: 'halkyon-days/halkyon',
  // A PKCS #12 keystore of its own outside the repository (also in the
  // maintainer's password manager), as Learn's and Taygete's: it is the app's
  // identity, and lost, installed apps can't be updated; one key for several
  // apps would let either's build pass for the other's update. Todo's, its
  // paths and alias kept (ADR 0045, D10: the signing keys stay).
  android: AndroidSigning(
    certificateFile: 'tool/release/todo-android-certificate.sha256',
    keystoreVariable: 'MYRMEX_ANDROID_KEYSTORE',
    defaultKeystore: '.local/share/halkyon-todo/android-release.p12',
    aliasVariable: 'MYRMEX_ANDROID_KEY_ALIAS',
    defaultAlias: 'halkyon-todo',
  ),
  fdroid: FdroidListing(
    script: 'tool/fdroid_repo.sh',
    listing: 'tool/release/fdroid',
    indexCertificateFile: 'tool/release/fdroid-index-certificate.sha256',
    repositoryUrl: 'https://halkyon.app/fdroid/repo',
  ),
  // Built in a clone of its own (`SnapRelease.projectPath`), as every app's.
  // To the Store's edge channel, as Halkyon's (the name registered 12 Nov
  // 2026, ADR 0045, D17).
  snap: SnapRelease(
    name: 'myrmex',
    part: 'myrmex',
    directory: 'apps/myrmex/snap',
    storeChannel: 'edge',
  ),
  // Its web app (Halkyon's ADR 0046, step 5), which myrmex.li serves from
  // each release's build.
  web: WebRelease(
    origin: 'https://app.myrmex.li',
    workers: ['crypto_worker'],
    // Lucide's fonts no code uses (Halkyon's ADR 0046, D20).
    fontsLeftOut: unusedLucideFonts,
  ),
  // Its releases were tagged todo-v0.1.0 and so on as Halkyon Todo.
  legacyTagPrefixes: ['todo-v'],
  // Its packages were in apps/todo until renamed (12 Nov 2026, ADR 0045).
  formerPaths: ['apps/todo'],
  // Its server images (ADR 0057, D1), which an instance pulls.
  images: [
    ServerImage(
      name: 'myrmex-server',
      dockerfile: 'apps/myrmex/halkyone_myrmex_server/Dockerfile',
    ),
  ],
);
