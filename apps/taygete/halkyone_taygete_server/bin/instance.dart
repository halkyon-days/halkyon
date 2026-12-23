import 'dart:io';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_taygete_server/server.dart';

/// What Taygete's operator does on the host (ADR 0057, D3, D4), compiled into
/// the image beside the server as `./bin/instance`:
///
///     docker compose exec taygete-server ./bin/instance operator you@example.org
///
/// `instance` alone says what it takes.
Future<void> main(List<String> args) async => exit(
  await runInstanceCommand(
    args,
    prefix: 'TAYGETE',
    buildPod: (args, quiet) => taygetePod(args, configOverride: quiet),
  ),
);
