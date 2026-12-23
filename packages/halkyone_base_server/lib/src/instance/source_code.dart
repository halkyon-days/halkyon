import 'dart:io';

import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:serverpod/serverpod.dart';

/// Where the source of what [pod] runs is: `SOURCE_URL` if the operator set
/// it, which they must when running modified code, else where the project
/// publishes it ([HalkyonBase.upstreamSourceCodeUrl]). The licences require
/// offering it to the people who use the instance.
String sourceCodeUrl(Serverpod pod) =>
    sourceCodeUrlFrom(Platform.environment['SOURCE_URL']) ??
    HalkyonBase.of(pod).upstreamSourceCodeUrl;

/// [value] as the operator's source URL; null when it is unset or empty
/// (Compose passes unset variables on as empty strings).
String? sourceCodeUrlFrom(String? value) => switch (value?.trim()) {
  final url? when url.isNotEmpty => url,
  _ => null,
};
