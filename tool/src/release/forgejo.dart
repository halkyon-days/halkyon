/// What a release asks of its Forgejo token and of the Snap Store before it
/// builds anything, so that neither fails half an hour in.
library;

import 'dart:convert';

import 'app_release.dart';
import 'images.dart';

/// The scopes [app]'s release needs its Forgejo token to have: the
/// repository's (its tag, release and assets), and, as it pushes images, the
/// registry's and the account's name, which the registry's login takes (ADR
/// 0057, D1).
List<String> forgejoTokenScopes(AppRelease app) => [
  'write:repository',
  if (imagesToPush(app).isNotEmpty) ...['write:package', 'read:user'],
];

/// What Forgejo answered a request it refused: the HTTP [status] and, where
/// its [body] holds one, its message (a missing scope, by name).
String forgejoRefusal(int status, String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    decoded = null;
  }
  final message = decoded is Map<String, Object?> ? decoded['message'] : null;
  return message is String && message.trim().isNotEmpty
      ? 'HTTP $status: ${message.trim()}'
      : 'HTTP $status';
}

/// The snap names the Snap Store account has registered, from `snapcraft
/// names`: the first column of its table, below the heading.
Set<String> registeredSnapNames(String output) {
  final lines = LineSplitter.split(output).toList();
  final heading = lines.indexWhere((line) => line.startsWith('Name '));
  return {
    if (heading >= 0)
      for (final line in lines.skip(heading + 1))
        if (line.trim().isNotEmpty) line.trim().split(RegExp(r'\s+')).first,
  };
}
