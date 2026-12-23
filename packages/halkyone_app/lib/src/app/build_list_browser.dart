import 'package:http/http.dart' as http;

/// The running build's list of files, `build.sha256` beside the page, as a
/// release writes it; null where there is none (a build no release made,
/// as while developing).
Future<String?> readBuildList() async {
  final response = await http.get(Uri.base.resolve('build.sha256'));
  return response.statusCode == 200 ? response.body : null;
}
