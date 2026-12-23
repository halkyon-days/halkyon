import 'dart:io';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_enhydra_server/server.dart';

/// What Enhydra's operator does on the host (ADR 0057, D3, D4), compiled into
/// the image beside the server as `./bin/instance`:
///
///     docker compose exec enhydra-server ./bin/instance operator you@example.org
///
/// `instance` alone says what it takes.
Future<void> main(List<String> args) async => exit(
  await runInstanceCommand(
    args,
    prefix: 'ENHYDRA',
    buildPod: (args, quiet) => enhydraPod(args, configOverride: quiet),
  ),
);
