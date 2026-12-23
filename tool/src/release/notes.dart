/// The notes a release is published with on GitHub.
library;

import 'app_release.dart';
import 'version.dart';
import 'web_build.dart';
import 'whats_new.dart';

/// What the release of [version] of [app] says: what it brings since
/// [previousTag] (what's new in English, [whatsNew], as the app shows it;
/// without, the features and fixes among [commits], oldest first, by their
/// descriptions), how to install each file, and how to check them; with
/// [webBuild], the web build's hash (`web_build.dart`'s [buildHash]), where
/// the web app is; with [images], the server images by digest (ADR 0057,
/// D1); with [instanceKit], the kit's archive (D2a); with [extension], the
/// editors' extension (ADR 0082, D10).
String releaseNotes({
  required AppRelease app,
  required Version version,
  required String? previousTag,
  required List<Commit> commits,
  required String certificate,
  required String? fdroidFingerprint,
  required String signer,
  String? whatsNew,
  String? webBuild,
  List<String> images = const [],
  String? instanceKit,
  String? extension,
}) {
  List<String> changes(String types) => [
    for (final commit in commits)
      if (RegExp('^($types)(\\([^)]*\\))?!?: (.*)').firstMatch(commit.subject)
          case final match?)
        '- ${match.group(3)}',
  ];
  final features = changes('feat');
  final fixes = changes('fix|perf');
  final summary = whatsNew != null && whatsNewChanges(whatsNew).isNotEmpty
      ? "### What's new\n\n${whatsNewList(whatsNew)}"
      : previousTag == null
      ? 'The first release.'
      : features.isEmpty && fixes.isEmpty
      ? 'No features or fixes since $previousTag.'
      : [
          if (features.isNotEmpty) '### Features\n\n${features.join('\n')}',
          if (fixes.isNotEmpty) '### Fixes\n\n${fixes.join('\n')}',
        ].join('\n\n');
  final apk = app.apkFile(version);
  final snap = app.snap;
  final snapFile = app.snapFile(version);
  final linux = switch (snap?.storeChannel) {
    final channel? when channel.isNotEmpty =>
      '`$snapFile`, also in the Snap Store: '
          '`snap install ${snap!.name} --$channel`.',
    _ =>
      '`$snapFile`: `sudo snap install --dangerous $snapFile` (not in the '
          'Snap Store yet).',
  };
  final title =
      '${app.name} $version for Android${snap == null ? '' : ' and Linux'}. '
      '${snap == null ? 'It connects' : 'Both connect'} to ${app.instance}, '
      "the project's instance.";
  final android =
      '- **Android:** `$apk`, one APK for every phone, signed with the '
      "app's key; the SHA-256 of its certificate is `$certificate`.";
  final fdroid = switch (app.fdroid) {
    final fdroid? when fdroidFingerprint != null =>
      '- **F-Droid:** the same APK in the repository '
          '${fdroid.repositoryUrl}?fingerprint=$fdroidFingerprint',
    _ => null,
  };
  final web = switch ((app.web, webBuild)) {
    (final web?, final hash?) =>
      '- **Web:** at ${web.origin}, served from '
          "`${app.webArchiveFile(version)}`; its About shows the build's "
          'hash, `$hash`, the SHA-256 of the `build.sha256` served with it.',
    _ => null,
  };
  final server = images.isEmpty
      ? null
      : '- **Server:** for an instance of your own, '
            '${images.map((image) => '`$image`').join(', ')}, as '
            '`images.txt` lists ${images.length == 1 ? 'it' : 'them'}.';
  final kit = instanceKit == null
      ? null
      : '- **Instance:** `$instanceKit`, the kit to run an instance of your '
            'own (its README).';
  final editors = extension == null
      ? null
      : '- **VS Code and VSCodium:** `$extension`, the extension to practise '
            'in. Choose “Install from VSIX…” in the Extensions view.';
  final checksums =
      "`SHA256SUMS` lists the files' checksums, signed with the GPG key "
      '`$signer` (`SHA256SUMS.asc`). GitHub built every file but the APK, '
      "which is signed with the app's key on the developer's laptop, and "
      'attests it: `gh attestation verify <file> --repo ${app.repository}`.';
  return [
    title,
    summary,
    [
      '### Installing',
      '',
      android,
      ?fdroid,
      if (snap != null) '- **Linux:** $linux',
      ?web,
      ?editors,
      ?kit,
      ?server,
    ].join('\n'),
    checksums,
  ].join('\n\n');
}
