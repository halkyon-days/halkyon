/// How an app is released: what `tool/release.dart` reads of it.
library;

import 'version.dart';

/// Everything a release of one app names: its identity, where its Flutter
/// package is, the instance its builds connect to, where it is published and
/// the files that pin its keys. Each app's lives beside it
/// (`apps/<id>/release.dart`) and is registered in `apps.dart`.
final class const AppRelease({
  /// The app's short name: the release tool's argument and its tags' prefix
  /// (`halkyon` makes `halkyon-v0.27.0`). Changed only with the app's name,
  /// its tags before then [legacyTagPrefixes] (Learn's `learn`, ADR 0045).
  required final String id,

  /// Its name as people know it, in the release's title and notes.
  required final String name,

  /// Its Android application ID, which every APK must carry.
  required final String applicationId,

  /// Its folder, relative to the repository's root: commits changing it count
  /// for its next version.
  required final String directory,

  /// Its Flutter package, whose pubspec holds the version and which the APK is
  /// built from.
  required final String flutterPackage,

  /// The stem of the files a release publishes (`halkyon` makes
  /// `halkyon-0.27.0.apk`).
  required final String artifactName,

  /// The instance the builds connect to (`--dart-define=SERVER_URL`), with
  /// its trailing slash, as the app takes it.
  required final String serverUrl,

  /// The Forgejo the repository and its releases are on.
  required final String forgejo,

  /// The repository on [forgejo], `<owner>/<name>`.
  required final String repository,

  /// The key the APK is signed with, and the file pinning its certificate.
  required final AndroidSigning android,

  /// Its listing in the project's F-Droid repository, if it has one.
  final FdroidListing? fdroid,

  /// Its snap, if it has one.
  final SnapRelease? snap,

  /// Its web app, if it has one.
  final WebRelease? web,

  /// The server images each release builds and pushes to [forgejo]'s
  /// registry (ADR 0057, D1): every one its folder has a Dockerfile for,
  /// sidecars' too. Every release pushes [sharedImages] after them.
  final List<ServerImage> images = const [],

  /// Its extension for VS Code and VSCodium, published with each release, if
  /// it has one.
  final EditorExtension? editorExtension,

  /// The prefixes of the app's tags from before they carried its [id] (`v`
  /// for Halkyon's `v0.17.0`, `learn-v` for its `learn-v0.26.0`): they count
  /// as its releases too.
  final List<String> legacyTagPrefixes = const [],

  /// Where the app's packages were before they moved into [directory]
  /// (Halkyon's at the root until 19 Oct 2026, in apps/learn until 12 Nov):
  /// a commit from then counts by them.
  final List<String> formerPaths = const [],
}) {
  /// The prefix of the app's tags: `halkyon-v`.
  String get tagPrefix => '$id-v';

  /// The pubspec holding the app's version and build.
  String get pubspec => '$flutterPackage/pubspec.yaml';

  /// The folder of what's new in each release, bundled with the app
  /// (`whats_new.dart`).
  String get whatsNewDirectory => '$flutterPackage/assets/whats_new';

  /// The instance's host, as the release notes name it.
  String get instance => Uri.parse(serverUrl).host;

  /// What every build of the app is told of its instance, as `flutter
  /// build`'s arguments: where it is.
  List<String> get dartDefines => ['--dart-define=SERVER_URL=$serverUrl'];

  /// The APK a release of [version] publishes.
  String apkFile(Version version) => '$artifactName-$version.apk';

  /// The snap a release of [version] publishes.
  String snapFile(Version version) => '${snap?.name}_${version}_amd64.snap';

  /// The archive of the web build a release of [version] publishes.
  String webArchiveFile(Version version) => '$artifactName-web-$version.tar.gz';

  /// The files besides the app's folder that make a release what it is, so
  /// that a commit changing one counts for the next version: the key pins, the
  /// F-Droid listing, the snap's recipe, and the folders its images are built
  /// from outside it ([ServerImage.sources]).
  List<String> get releaseFiles => [
    android.certificateFile,
    if (fdroid case final fdroid?) ...[
      fdroid.listing,
      fdroid.indexCertificateFile,
    ],
    if (snap case final snap?) snap.directory,
    ?editorExtension?.directory,
    ...{for (final image in images) ...image.sources},
  ];

  /// What is wrong with this configuration, empty when nothing is.
  List<String> problems() {
    final problems = <String>[];
    if (!RegExp(r'^[a-z][a-z0-9]*$').hasMatch(id)) {
      problems.add('The id "$id" is not lower-case letters and digits.');
    }
    if (!RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$')
        .hasMatch(applicationId)) {
      problems.add(
        "The application ID $applicationId isn't one Android takes.",
      );
    }
    if (!flutterPackage.startsWith('$directory/')) {
      problems.add("The Flutter package $flutterPackage isn't in $directory.");
    }
    if (!serverUrl.startsWith('https://')) {
      problems.add("The server URL $serverUrl isn't HTTPS.");
    }
    if (!serverUrl.endsWith('/')) {
      problems.add(
        "The server URL $serverUrl doesn't end with a slash, as the app is "
        'built with it.',
      );
    }
    if (!RegExp(r'^[^/\s]+/[^/\s]+$').hasMatch(repository)) {
      problems.add("The repository $repository isn't <owner>/<name>.");
    }
    if (web case final web? when !web.isHttpsOrigin) {
      problems.add("The web app's origin ${web.origin} isn't an HTTPS origin.");
    }
    final imageNames = <String>{};
    for (final image in images) {
      if (!RegExp(r'^[a-z][a-z0-9]*(-[a-z0-9]+)*$').hasMatch(image.name)) {
        problems.add(
          'The image name "${image.name}" is not lower-case letters, digits '
          'and dashes.',
        );
      }
      if (!imageNames.add(image.name)) {
        problems.add('The image name "${image.name}" is given twice.');
      }
      if (sharedImages.any((shared) => shared.name == image.name)) {
        problems.add('The image name "${image.name}" is a shared image\'s.');
      }
      if (!image.dockerfile.startsWith('$directory/') &&
          !image.sources.any(
            (source) => image.dockerfile.startsWith('$source/'),
          )) {
        problems.add("The Dockerfile ${image.dockerfile} isn't in $directory.");
      }
    }
    for (final legacy in legacyTagPrefixes) {
      if (legacy.startsWith(tagPrefix)) {
        problems.add(
          "The legacy tag prefix $legacy would match the app's own tags.",
        );
      }
    }
    return problems;
  }

  /// This configuration with the values given replaced.
  AppRelease copyWith({
    String? id,
    String? applicationId,
    String? flutterPackage,
    String? serverUrl,
    SnapRelease? snap,
    WebRelease? web,
    List<ServerImage>? images,
  }) => AppRelease(
    id: id ?? this.id,
    name: name,
    applicationId: applicationId ?? this.applicationId,
    directory: directory,
    flutterPackage: flutterPackage ?? this.flutterPackage,
    artifactName: artifactName,
    serverUrl: serverUrl ?? this.serverUrl,
    forgejo: forgejo,
    repository: repository,
    android: android,
    fdroid: fdroid,
    snap: snap ?? this.snap,
    web: web ?? this.web,
    images: images ?? this.images,
    editorExtension: editorExtension,
    legacyTagPrefixes: legacyTagPrefixes,
    formerPaths: formerPaths,
  );
}

/// The app's extension for VS Code and VSCodium (Halkyon's ADR 0082, D10), a
/// version of its own beside the app's.
final class const EditorExtension({
  /// Its package, whose `package.json` holds its version: commits changing it
  /// count for the app's next version.
  required final String directory,

  /// The Dart tool packing it, from the root into [builtIn].
  required final String tool,

  /// The folder [tool] leaves the one `.vsix` in.
  required final String builtIn,

  /// The stem of the file a release publishes.
  required final String artifactName,
}) {
  /// The file a release publishes of the extension's [version].
  String fileFor(String version) => '$artifactName-$version.vsix';
}

/// The app's Android key: a PKCS #12 keystore outside the repository, and the
/// file pinning its certificate's SHA-256 (nothing signed otherwise is
/// released).
final class const AndroidSigning({
  /// The file, relative to the root, holding the certificate's SHA-256 as
  /// keytool prints it.
  required final String certificateFile,

  /// The environment variable naming the keystore, if not the default.
  required final String keystoreVariable,

  /// The keystore's default path, relative to the home folder.
  required final String defaultKeystore,

  /// The environment variable naming the key's alias, if not the default.
  required final String aliasVariable,

  /// The key's default alias.
  required final String defaultAlias,
});

/// The app's listing in the project's F-Droid repository, which
/// [script] (Bash: glue for fdroidserver) updates and uploads.
final class const FdroidListing({
  /// The script that checks the repository's tools and key (`--check`) and
  /// publishes an APK in it.
  required final String script,

  /// The repository's settings and the app's listing.
  required final String listing,

  /// The file pinning the SHA-256 of the certificate signing the
  /// repository's indexes.
  required final String indexCertificateFile,

  /// The repository's address, as the release notes name it.
  required final String repositoryUrl,
});

/// The weighted families lucide_icons_flutter bundles beside its main font
/// (`LucideIcons.check400` and so on), 2.9 MB that the icon tree-shaker
/// leaves whole as no code uses them: every web app leaves them out (D20).
const unusedLucideFonts = [
  'packages/lucide_icons_flutter/Lucide100',
  'packages/lucide_icons_flutter/Lucide200',
  'packages/lucide_icons_flutter/Lucide300',
  'packages/lucide_icons_flutter/Lucide400',
  'packages/lucide_icons_flutter/Lucide500',
  'packages/lucide_icons_flutter/Lucide600',
];

/// The app's web app (Halkyon's ADR 0046): built with each release, its
/// workers beside the page, published as an archive that the instance's
/// deploy fetches and serves at [origin] (D8, D18).
final class const WebRelease({
  /// Where the project's instance serves it (`https://app.halkyon.li`), as
  /// the release's notes name it.
  required final String origin,

  /// The workers its page starts (tool/src/web_workers.dart's names), built
  /// beside it.
  required final List<String> workers,

  /// The font families left out of the build's font manifest, whose fonts the
  /// page fetches whole before it shows anything (D20): those the app loads
  /// itself once text needs them (Halkyon's CJK fonts, some 41 MB), and those
  /// a package bundles that no code uses ([unusedLucideFonts]). A package's
  /// family is named as the manifest names it, `packages/<package>/<family>`.
  final List<String> fontsLeftOut = const [],
}) {
  /// Whether [origin] is an HTTPS origin: a scheme and a host, nothing after.
  bool get isHttpsOrigin {
    final uri = Uri.tryParse(origin);
    return uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.path.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment;
  }
}

/// The app's snap, built from [directory]'s `snapcraft.yaml` in a clone of
/// the repository of its own ([projectPath]), the app's folder in place of
/// its `snap/` (but for `snap/local/`, which the recipes share), since
/// snapcraft builds one recipe a folder, from `snap/snapcraft.yaml`. Every
/// app's since ADR 0045, step 3; Learn's was the root's own until then.
final class const SnapRelease({
  /// The snap's name.
  required final String name,

  /// The part building the app, cleaned before each release so it is built
  /// anew from the tagged commit.
  required final String part,

  /// The folder holding `snapcraft.yaml`.
  required final String directory,

  /// The Snap Store channel the snap goes to (`edge`); null: not to the Store
  /// yet, only attached to the release.
  final String? storeChannel,
}) {
  /// Where the snap is built: a clone of the repository kept in
  /// the [home] folder's cache from one release to the next, so that
  /// snapcraft keeps its build machine and its other parts (Flutter) as it
  /// does for the root's, and outside the repository, which the checks would
  /// otherwise analyse.
  String projectPath(String home) => '$home/.cache/halkyon-release/snap/$name';
}

/// A server image of the app (ADR 0057, D1): built from [dockerfile] with the
/// repository's root as its context, as the images are, and pushed as [name].
final class const ServerImage({
  /// Its name in the registry, under the repository's owner
  /// (`halkyon-server`).
  required final String name,

  /// Its Dockerfile, relative to the repository's root: in the app's folder,
  /// or in one of [sources].
  required final String dockerfile,

  /// The stage of [dockerfile] it is (`docker build --target`), where the
  /// Dockerfile makes several images; its last stage where null.
  final String? target,

  /// The folders outside the app's it is built from, relative to the
  /// repository's root (copies of others' code it takes from `third_party/`;
  /// Halkyon's ADR 0069),
  /// so that a commit changing one counts for the app's next version.
  final List<String> sources = const [],
});

/// Where the images every app's release pushes have their Dockerfiles: the
/// kit's own (ADR 0057, D2a), left out of its archive.
const sharedImagesDirectory = 'instance/images';

/// The images every app's release builds and pushes after its own, under the
/// same registry, owner and version (ADR 0057, D2a): those that more than one
/// app's server asks, so that an instance of either needs nothing of the
/// other's releases. Every Dockerfile in [sharedImagesDirectory] is one.
const sharedImages = [
  // Photon, the place search Taygete's and Myrmex's servers ask.
  ServerImage(
    name: 'places',
    dockerfile: '$sharedImagesDirectory/places/Dockerfile',
  ),
];
