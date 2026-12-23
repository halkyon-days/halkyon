import 'package:flutter/foundation.dart';

/// The search engines a web search from the app can use (decided
/// 2026-10-10), by the address they search with `%s` for the question.
///
/// [device] hands the question to the device's own web search (Android's,
/// which its default browser or search app answers); no desktop has one an
/// app could use, so there [brave] is the default.
enum SearchEngine(
  /// The address searched, with `%s` for the question; none for [device]
  /// and [custom].
  final String? template,
) {
  device(null),
  brave('https://search.brave.com/search?q=%s'),
  ecosia('https://www.ecosia.org/search?q=%s'),
  duckDuckGo('https://duckduckgo.com/?q=%s'),
  startpage('https://www.startpage.com/do/search?query=%s'),
  qwant('https://www.qwant.com/?q=%s'),
  google('https://www.google.com/search?q=%s'),
  bing('https://www.bing.com/search?q=%s'),
  custom(null);

  /// The engine stored as [name]; the platform's default for none or an
  /// unknown one, and for [device] where there is no device search.
  static SearchEngine byName(String? name) {
    final named = SearchEngine.values.asNameMap()[name];
    return named == null || !named.availableHere ? platformDefault : named;
  }

  /// The device's own search on Android, Brave Search elsewhere.
  static SearchEngine get platformDefault =>
      defaultTargetPlatform == TargetPlatform.android ? device : brave;

  /// Whether this platform offers it: [device] only on Android.
  bool get availableHere =>
      this != device || defaultTargetPlatform == TargetPlatform.android;

  /// Whether [template] is an address a custom engine can search: http or
  /// https, with `%s` for the question.
  static bool validTemplate(String template) {
    final uri = Uri.tryParse(template.replaceAll('%s', 'q'));
    return template.contains('%s') &&
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }
}
