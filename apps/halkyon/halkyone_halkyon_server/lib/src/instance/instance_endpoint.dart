import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/grammar/grammar_checking.dart';
import 'package:halkyone_halkyon_server/src/instance/jellyfin_suggestion.dart';
import 'package:serverpod/serverpod.dart';

/// What this instance offers. Public: the app asks before anyone is signed in.
/// Released apps read the oldest build the server works with here, so it
/// keeps every field they need: halkyone_base's own basics fill those it
/// shares. A nullable one may go, as an older app reads it as none (the
/// connector's address, ADR 0022).
class InstanceEndpoint extends Endpoint {
  /// This instance's offer: email sign-in only where it can mail codes,
  /// where its source is, the oldest app build it works with, the domain its
  /// people's handles are on, the Jellyfin server it suggests, the languages
  /// it checks writing in, where it keeps people's data and its backups, and
  /// its web app.
  Future<InstanceInfo> info(Session session) async {
    final pod = session.serverpod;
    return InstanceInfo(
      sourceCodeUrl: sourceCodeUrl(pod),
      minimumAppBuild: HalkyonBase.of(pod).minimumAppBuild,
      accountDomain: accountDomain(pod),
      jellyfinUrl: JellyfinSuggestion.of(pod).url?.toString(),
      grammarLanguages: GrammarChecking.of(pod).languages,
      emailSignIn: emailSignInAvailable(pod),
      dataLocation: dataLocation(),
      backupLocation: backupLocation(),
      webAppUrl: webAppOrigin(),
    );
  }
}
