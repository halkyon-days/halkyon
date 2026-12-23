// The browsers check.dart runs the browser tests in (Halkyon's ADR 0046,
// D23): each pinned by its SHA-256, downloaded once into the user's cache,
// ~/.cache/halkyon-web/, as the web tools' toolchains are. Ubuntu's own
// Chromium and Firefox are snaps, which the CI runner's unit can't run.
import 'dart:io';

import 'package:path/path.dart' as p;

import 'downloads.dart';

export 'downloads.dart' show PinnedDownload, ToolFailure;

/// A browser, by the name package:test gives it (`-p`).
enum WebBrowser(
  final PinnedDownload download,

  /// The browser's executable within its unpacked download.
  final String executable,

  /// The variable through which package:test is given the executable.
  final String variable,
) {
  /// Chrome for Testing, Google's builds of Chrome for automation: no
  /// updates of their own, no first-run dialogs. Google publishes no hash;
  /// this one was taken from the download on 15 Nov 2026.
  chrome(
    PinnedDownload(
      'Chrome for Testing 157.0.8103.78',
      'https://storage.googleapis.com/chrome-for-testing-public/'
          '157.0.8103.78/linux64/chrome-linux64.zip',
      '9223832977a13db3646201b1341c1f9cf08afa3ceae92540116d7b0c062364fb',
    ),
    'chrome-linux64/chrome',
    'CHROME_EXECUTABLE',
  ),

  /// Mozilla's Firefox, as released; its hash is the one Mozilla's
  /// `SHA256SUMS` of the release names.
  firefox(
    PinnedDownload(
      'Firefox 160.0',
      'https://archive.mozilla.org/pub/firefox/releases/160.0/'
          'linux-x86_64/en-US/firefox-160.0.tar.xz',
      'fde774e9757c8878534c05ec210db592bf6a1b244c57941ffb2e364c04f35fcd',
    ),
    'firefox/firefox',
    'FIREFOX_EXECUTABLE',
  );

  /// What package:test runs with to start this browser at [path]. Firefox
  /// it starts with a window, which a machine without a display has none
  /// of; Chrome it starts headless itself.
  Map<String, String> environment(String path) => {
    variable: path,
    if (this == firefox) 'MOZ_HEADLESS': '1',
  };
}

/// The browsers [option] names, comma-separated (`chrome,firefox`), each
/// once, in their order. Throws a [FormatException] for an empty name or
/// one that isn't a [WebBrowser]'s.
List<WebBrowser> browsersNamed(String option) {
  final named = <WebBrowser>[];
  for (final name in option.split(',').map((name) => name.trim())) {
    final browser = WebBrowser.values.where((each) => each.name == name);
    if (browser.isEmpty) {
      throw FormatException(
        'no browser "$name": ${WebBrowser.values.map((b) => b.name).join(', ')}',
      );
    }
    if (!named.contains(browser.single)) {
      named.add(browser.single);
    }
  }
  return named;
}

/// A script starting Chrome at [chrome] without its sandbox: Chrome builds
/// it of user namespaces or a setuid helper, and the CI runner's unit allows
/// neither (`RestrictNamespaces`, `NoNewPrivileges`). It loads our own tests
/// from the machine alone, inside the unit that boxes the whole job.
String chromeWithoutSandbox(String chrome) =>
    '#!/bin/sh\n'
    "exec '${chrome.replaceAll("'", r"'\''")}' --no-sandbox \"\$@\"\n";

/// The libraries `ldd`'s [output] couldn't find, each once, sorted.
List<String> missingLibraries(String output) => {
  for (final line in output.split('\n'))
    if (RegExp(r'^\s*(\S+) => not found').firstMatch(line) case final match?)
      match.group(1)!,
}.toList()..sort();

/// [browser] unpacked in [cache], downloaded the first time; the executable
/// package:test is to start, Chrome's through [chromeWithoutSandbox]. Throws
/// a [ToolFailure] where the machine lacks a library it needs.
Future<String> webBrowser(Directory cache, WebBrowser browser) async {
  final folder = await unpackedDownload(cache, browser.download);
  final executable = p.join(folder, browser.executable);
  if (browser == WebBrowser.chrome) {
    // The zip's modes aren't kept by Dart's archive package.
    await runQuietly('chmod', [
      'u+x',
      executable,
      p.join(folder, 'chrome-linux64', 'chrome_crashpad_handler'),
    ]);
  }
  // Firefox's own libraries lie beside its libxul, where its launcher finds
  // them: only the system's are asked of the machine.
  final ldd = await Process.run(
    'ldd',
    [
      if (browser == WebBrowser.firefox)
        p.join(folder, 'firefox', 'libxul.so')
      else
        executable,
    ],
    environment: {'LD_LIBRARY_PATH': p.dirname(executable)},
  );
  final missing = missingLibraries('${ldd.stdout}');
  if (missing.isNotEmpty) {
    throw ToolFailure(
      '${browser.download.name} needs libraries this machine lacks: '
      '${missing.join(', ')}',
    );
  }
  if (browser != WebBrowser.chrome) {
    return executable;
  }
  final wrapper = File('$folder.no-sandbox.sh')
    ..writeAsStringSync(chromeWithoutSandbox(executable));
  await runQuietly('chmod', ['u+x', wrapper.path]);
  return wrapper.path;
}
