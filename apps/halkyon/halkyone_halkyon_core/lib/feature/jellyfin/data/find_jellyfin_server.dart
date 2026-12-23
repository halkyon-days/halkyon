import 'package:halkyone_halkyon_core/core/network/loopback.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';

/// The server at [address], as typed, reached over HTTPS only (decided
/// 2026-10-13): plain HTTP would carry the person's password and token
/// unencrypted, so it is refused before anything is sent, except to a
/// server on this machine, where nothing leaves it. Without a scheme it
/// is HTTPS, or on this machine HTTPS, then HTTP.
Future<JellyfinServer> findJellyfinServer(
  JellyfinGateway gateway,
  String address,
) async {
  final typed = address.trim();
  final tries = typed.contains('://')
      ? [Uri.tryParse(typed)]
      : [Uri.tryParse('https://$typed'), Uri.tryParse('http://$typed')];
  JellyfinException? failure;
  for (final uri in tries.nonNulls) {
    if (uri.host.isEmpty) {
      continue;
    }
    if (uri.scheme != 'https' && !isLoopback(uri)) {
      // Typed with http://, a refusal; tried after HTTPS, left out.
      failure ??= JellyfinException(
        problem: typed.contains('://')
            ? JellyfinProblem.notEncrypted
            : JellyfinProblem.unreachable,
      );
      continue;
    }
    try {
      return await gateway.server(uri);
    } on JellyfinException catch (error) {
      // What answered says more than what didn't.
      if (failure == null || failure.problem == JellyfinProblem.unreachable) {
        failure = error;
      }
    }
  }
  throw failure ?? JellyfinException(problem: JellyfinProblem.unreachable);
}
