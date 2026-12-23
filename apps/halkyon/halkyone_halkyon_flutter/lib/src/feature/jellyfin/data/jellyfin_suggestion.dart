import 'dart:developer';

import 'package:flutter/foundation.dart';

/// The Jellyfin server the instance suggests (decided 2026-10-13): its
/// operator's, or `jellyfin.` on its own domain, which the instance has
/// found to answer as one. The app never looks for a server itself; it asks
/// the instance once, as the suggestion is first needed, and again only
/// after asking failed. Null while unknown, or where there is none.
class JellyfinSuggestion(final Future<String?> Function() _ask) {
  final _server = ValueNotifier<Uri?>(null);
  Future<void>? _asking;

  /// The server suggested, once known.
  ValueListenable<Uri?> get server => _server;

  /// Asks the instance, unless asked already.
  Future<void> look() => _asking ??= () async {
    try {
      _server.value = switch (await _ask()) {
        final url? => Uri.tryParse(url),
        null => null,
      };
    } on Object catch (error) {
      log(
        'Asking for the suggested server failed',
        name: 'Jellyfin',
        error: error,
      );
      _asking = null;
    }
  }();
}
