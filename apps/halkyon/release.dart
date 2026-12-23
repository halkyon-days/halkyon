// How Halkyon is released (`dart run tool/release.dart halkyon`): the
// release tool's configuration of it, registered in tool/src/release/apps.dart.
import '../../tool/src/release/app_release.dart';

/// Halkyon's releases: the APK and the snap, both connecting to
/// halkyon.li, the project's instance, published on code.halkyon.app,
/// in the project's F-Droid repository and in the Snap Store's edge channel.
const halkyonRelease = AppRelease(
  id: 'halkyon',
  name: 'Halkyon',
  applicationId: 'one.halky.halkyon',
  directory: 'apps/halkyon',
  flutterPackage: 'apps/halkyon/halkyone_halkyon_flutter',
  artifactName: 'halkyon',
  serverUrl: 'https://halkyon.li/',
  forgejo: 'https://code.halkyon.app',
  repository: 'halkyon-days/halkyon',
  // A PKCS #12 keystore outside the repository (also in the maintainer's
  // password manager): there is no Google Play, so it is the app's identity,
  // and lost, installed apps can't be updated. Learn's, its paths and alias
  // kept (ADR 0045, D10: the signing keys stay).
  android: AndroidSigning(
    certificateFile: 'tool/release/android-certificate.sha256',
    keystoreVariable: 'HALKYON_ANDROID_KEYSTORE',
    defaultKeystore: '.local/share/halkyon-learn/android-release.p12',
    aliasVariable: 'HALKYON_ANDROID_KEY_ALIAS',
    defaultAlias: 'halkyon-learn',
  ),
  fdroid: FdroidListing(
    script: 'tool/fdroid_repo.sh',
    listing: 'tool/release/fdroid',
    indexCertificateFile: 'tool/release/fdroid-index-certificate.sha256',
    repositoryUrl: 'https://halkyon.app/fdroid/repo',
  ),
  // To the Store's edge channel (since 23 Oct 2026, as v0.18.0 went there by
  // hand): stable once the app leaves its early days.
  snap: SnapRelease(
    name: 'halkyon',
    part: 'halkyon',
    directory: 'apps/halkyon/snap',
    storeChannel: 'edge',
  ),
  // Its web app (ADR 0046), which halkyon.li serves from each release's
  // build.
  web: WebRelease(
    origin: 'https://app.halkyon.li',
    workers: ['crypto_worker', 'halkyon_worker'],
    // Its CJK fonts, some 41 MB, loaded once a studyset's language asks for
    // one (lib/src/core/theme/cjk_fonts.dart), and Lucide's unused ones (D20).
    fontsLeftOut: [
      'Noto Sans JP',
      'Noto Sans SC',
      'Noto Sans TC',
      'Noto Sans KR',
      ...unusedLucideFonts,
    ],
  ),
  // Its extension for VS Code and VSCodium (ADR 0082, D10), a file of each
  // release; it is put on Open VSX by hand.
  editorExtension: EditorExtension(
    directory: 'extensions/vscode',
    tool: 'tool/vscode_extension.dart',
    builtIn: 'build/vscode',
    artifactName: 'halkyon-vscode',
  ),
  // Its releases up to build 21 were tagged v0.18.0 and so on, then
  // learn-v0.19.0 to learn-v0.26.0 as Halkyon Learn (ADR 0045).
  legacyTagPrefixes: ['v', 'learn-v'],
  // Its packages were at the repository's root until it moved into apps/learn
  // (19 Oct 2026, ADR 0015), there until renamed (12 Nov 2026, ADR 0045).
  formerPaths: [
    'apps/learn',
    'halkyon_learn_client',
    'halkyon_learn_curator',
    'halkyon_learn_flutter',
    'halkyon_learn_server',
  ],
  // Its server images (ADR 0057, D1), which an instance pulls.
  images: [
    ServerImage(
      name: 'halkyon-server',
      dockerfile: 'apps/halkyon/halkyone_halkyon_server/Dockerfile',
    ),
    ServerImage(
      name: 'halkyon-dictionaries',
      dockerfile: 'apps/halkyon/halkyone_halkyon_curator/Dockerfile',
    ),
  ],
);
