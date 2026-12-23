import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/grammar/grammar_checking.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Spelling and grammar checked by the instance's LanguageTool (ADR 0024),
/// for those signed in: LanguageTool has no sign-in of its own, so the
/// server alone reaches it. Neither the text nor what was found is kept or
/// logged. Refusals are `GrammarRefusedException`s.
class GrammarEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// What LanguageTool finds in [text], checked in [language] (a language
  /// tag, `de` or `en-GB`; none: the one it recognises). Refused where the
  /// instance checks nothing or its LanguageTool fails, for a language it
  /// lacks, a text longer than `GrammarChecking.maxText`, and beyond
  /// `GrammarChecking.perMinute` checks a minute.
  Future<GrammarCheck> check(
    Session session, {
    required String text,
    String? language,
  }) => GrammarChecking.of(
    session.serverpod,
  ).check(session.authenticated!.authUserId, text, language: language);
}
