import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/search_engine.dart';
import 'package:url_launcher/url_launcher.dart';

/// Searches the web for a question asked from the app (decided 2026-10-10):
/// with the device's own web search on Android where chosen, else by opening
/// the chosen engine's results in the browser. Nothing goes anywhere but to
/// the engine, and only what the person sends.
class WebSearch({
  final Future<bool> Function(Uri url) _open = _openOutside,
  final Future<bool> Function(String query) _deviceSearch = _searchOnDevice,
}) {
  /// How long a query may be: search engines cut longer ones anyway, and a
  /// link stays well within what browsers accept.
  static const maxQueryLength = 1500;

  /// The results of [query] at [engine] ([customUrl] for a custom one);
  /// Brave Search's for [SearchEngine.device], or for a custom address
  /// that won't do.
  static Uri urlFor(
    String query,
    SearchEngine engine, {
    String? customUrl,
  }) {
    final template = switch (engine) {
      SearchEngine.custom
          when customUrl != null && SearchEngine.validTemplate(customUrl) =>
        customUrl,
      _ => engine.template ?? SearchEngine.brave.template!,
    };
    return Uri.parse(
      template.replaceAll('%s', Uri.encodeQueryComponent(clip(query))),
    );
  }

  /// [query], cut to [maxQueryLength].
  static String clip(String query) => query.length <= maxQueryLength
      ? query
      : query.substring(0, maxQueryLength);

  /// Searches the web for [query] with [engine]; false if nothing could
  /// open it. The device's search falls back to Brave Search where nothing
  /// on the device answers.
  Future<bool> search(
    String query, {
    required SearchEngine engine,
    String? customUrl,
  }) async {
    if (engine == SearchEngine.device && await _deviceSearch(clip(query))) {
      return true;
    }
    return await _open(urlFor(query, engine, customUrl: customUrl));
  }
}

Future<bool> _openOutside(Uri url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);

/// Hands [query] to Android's web search (`ACTION_WEB_SEARCH`, in
/// `MainActivity.kt`); false elsewhere or where no app answers it.
Future<bool> _searchOnDevice(String query) async {
  if (defaultTargetPlatform != TargetPlatform.android) {
    return false;
  }
  try {
    return await const MethodChannel(
          'one.halky.halkyon/search',
        ).invokeMethod<bool>('webSearch', query) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
