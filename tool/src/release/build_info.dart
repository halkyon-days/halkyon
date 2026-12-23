/// What GitHub's release workflow built of a release commit, as the
/// `build.json` beside its files says it (ADR 0086, D12, D14): what the
/// release tool on the developer's laptop checks, signs and publishes.
library;

import 'dart:convert';

import 'version.dart';

/// The name of the record the workflow writes beside what it built.
const buildInfoFile = 'build.json';

/// The APK the workflow builds of [artifactName]'s [version]: unsigned, so
/// named apart from the one released, which the release tool signs with the
/// app's key.
String unsignedApkFile(String artifactName, Version version) =>
    '$artifactName-$version-unsigned.apk';

/// What the release workflow built of [app]'s [version] and [build] from
/// [commit]: [files], each a plain name in the build's folder; the web
/// build's hash ([webBuild]) where the app has one; and each image pushed, by
/// reference and digest ([images]).
final class const ReleaseBuild({
  required final String app,
  required final Version version,
  required final int build,
  required final String commit,
  required final List<String> files,
  final String? webBuild,
  final Map<String, String> images = const {},
}) {
  /// [json] as a build, or null where it is none: a field missing or of
  /// another type, or a file named with a folder or as a hidden one.
  static ReleaseBuild? parse(String json) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      return null;
    }
    if (decoded
        case {
          'app': final String app,
          'version': final String versionText,
          'build': final int build,
          'commit': final String commit,
          'files': final List<Object?> files,
          'images': final Map<String, Object?> images,
        }
        when files.every(_isPlainName) &&
            images.values.every((digest) => digest is String)) {
      final version = Version.tryParse(versionText);
      final webBuild = decoded['webBuild'];
      if (version == null || (webBuild != null && webBuild is! String)) {
        return null;
      }
      return ReleaseBuild(
        app: app,
        version: version,
        build: build,
        commit: commit,
        files: files.cast<String>(),
        webBuild: webBuild as String?,
        images: images.cast<String, String>(),
      );
    }
    return null;
  }

  static bool _isPlainName(Object? file) =>
      file is String &&
      file.isNotEmpty &&
      !file.contains('/') &&
      !file.contains(r'\') &&
      !file.startsWith('.');

  /// The record, as the workflow writes it.
  String toJson() =>
      '${const JsonEncoder.withIndent('  ').convert({'app': app, 'version': '$version', 'build': build, 'commit': commit, 'files': files, 'webBuild': ?webBuild, 'images': images})}\n';

  /// Why this isn't the build of [app]'s [version] and [build] from
  /// [commit], a sentence each; empty when it is.
  List<String> problemsFor({
    required String app,
    required Version version,
    required int build,
    required String commit,
  }) => [
    if (this.app != app) 'It is a build of ${this.app}, not of $app.',
    if (this.version != version || this.build != build)
      'It is ${this.version}+${this.build}, not $version+$build.',
    if (this.commit != commit) 'It was built from ${this.commit}, not $commit.',
  ];
}
