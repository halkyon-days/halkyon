import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';

/// The instance's web app, for the reading companion's link to the rest of
/// the library (Halkyon's ADR 0047, D18, P4): asked of the instance once
/// (`instance/info`'s `webAppUrl`), and again only after asking failed.
/// None where the instance serves no web app.
class WebAppAddress(final Future<String?> Function() _ask) {
  Future<Uri?>? _asked;

  /// The web app's address, or null where there is none.
  Future<Uri?> get address => _asked ??= _askOnce();

  Future<Uri?> _askOnce() async {
    try {
      final url = await _ask();
      return url == null ? null : Uri.tryParse(url);
    } on Object {
      _asked = null;
      return null;
    }
  }

  /// Where [studysetId] opens in the web app at [app], or its library
  /// without one: the app's routes behind the fragment, as Flutter's web
  /// apps route by default.
  static Uri linkOf(Uri app, {String? studysetId}) {
    final root = app.path.endsWith('/')
        ? app
        : app.replace(path: '${app.path}/');
    return root.replace(
      fragment: studysetId == null
          ? RoutePaths.library
          : '${RoutePaths.library}/studysets/$studysetId',
    );
  }
}
