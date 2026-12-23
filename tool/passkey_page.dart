// Builds the instance's passkey page's script (Halkyon's ADR 0077, D6):
// halkyone_passkey_page's web/main.dart through dart2js at -O2, as the web
// apps' workers are built, into the Serverpod hosts' web/passkey/, which they
// serve it from. Each server's image builds it the same way; here for a run on
// the laptop.
//
//   dart run tool/passkey_page.dart
import 'dart:io';

import 'src/passkey_page.dart';

Future<void> main() async {
  File(passkeyPageScript).parent.createSync(recursive: true);
  final run = await Process.start(
    Platform.resolvedExecutable,
    passkeyPageCompile,
    mode: ProcessStartMode.inheritStdio,
  );
  if (await run.exitCode != 0) {
    exit(1);
  }
  final deps = File('$passkeyPageScript.deps');
  if (deps.existsSync()) {
    deps.deleteSync();
  }
  stdout.writeln('✓ $passkeyPageScript');
  for (final path in passkeyPageHostScripts) {
    File(path).parent.createSync(recursive: true);
    File(passkeyPageScript).copySync(path);
    stdout.writeln('✓ $path');
  }
}
