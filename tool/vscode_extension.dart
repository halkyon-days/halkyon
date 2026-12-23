// Builds Halkyon's extension for VS Code and VSCodium (Halkyon's ADR 0082,
// D10): its Dart through dart2js and the files beside it, packed as
// build/vscode/halkyon-<version>.vsix, which `codium --install-extension`
// takes. Needs neither Node nor npm.
//
//   dart run tool/vscode_extension.dart
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';

import 'src/vscode_extension.dart';

Future<void> main() async {
  final folder = Directory('build/vscode')..createSync(recursive: true);
  final compiled = '${folder.path}/extension.dart.js';
  final run = await Process.start(
    Platform.resolvedExecutable,
    extensionCompile(compiled),
    mode: ProcessStartMode.inheritStdio,
  );
  if (await run.exitCode != 0) {
    exit(1);
  }
  Map<String, Object?> json(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final package = json(extensionFiles['package.json']!);
  final files = <String, List<int>>{
    '[Content_Types].xml': utf8.encode(vsixContentTypes),
    'extension.vsixmanifest': utf8.encode(
      vsixManifest(package, json(extensionFiles['package.nls.json']!)),
    ),
    'extension/extension.js': utf8.encode(
      extensionModule(File(compiled).readAsStringSync()),
    ),
    for (final MapEntry(key: name, value: path) in extensionFiles.entries)
      'extension/$name': File(path).readAsBytesSync(),
  };
  final archive = Archive();
  for (final MapEntry(key: name, value: bytes) in files.entries) {
    archive.addFile(ArchiveFile.bytes(name, bytes));
  }
  final vsix = '${folder.path}/halkyon-${package['version']}.vsix';
  File(vsix).writeAsBytesSync(ZipEncoder().encodeBytes(archive));
  for (final left in [compiled, '$compiled.deps']) {
    if (File(left).existsSync()) {
      File(left).deleteSync();
    }
  }
  stdout.writeln('✓ $vsix');
}
