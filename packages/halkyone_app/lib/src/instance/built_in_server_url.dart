import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The address of the instance an app is built for (ADR 0080, D3: what
/// Serverpod's `getServerUrl()` did, which every app's `main` called).
///
/// `--dart-define=SERVER_URL=…` first, as the release builds set it; else
/// `apiUrl` in the app's `assets/config.json`; else port 8080 on this
/// machine, which Android's emulator reaches as 10.0.2.2. [load] reads an
/// asset, the app's bundle unless a test hands in its own.
Future<String> builtInServerUrl({
  Future<String> Function(String key)? load,
}) async {
  const fromBuild = String.fromEnvironment('SERVER_URL');
  if (fromBuild.isNotEmpty) {
    return fromBuild;
  }
  final fallback = 'http://${_localhost()}:8080/';
  try {
    final text = await (load ?? rootBundle.loadString)('assets/config.json');
    final config = jsonDecode(text);
    return switch (config) {
      {'apiUrl': final String url} => url,
      _ => fallback,
    };
  } on Object {
    // A missing or broken file builds the local instance, as before.
    return fallback;
  }
}

String _localhost() =>
    defaultTargetPlatform == TargetPlatform.android && !kIsWeb
    ? '10.0.2.2'
    : 'localhost';
