import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_match.dart';

/// Checks spelling and grammar on the instance (ADR 0024), whose
/// LanguageTool only its server reaches.
abstract interface class GrammarGateway() {
  /// What the instance finds in [text], checked in [language] (a language
  /// tag, `de` or `en-GB`; none: the one it recognises). Throws
  /// [GrammarRefused] where it checks nothing.
  Future<List<GrammarMatch>> check(String text, {String? language});
}
