import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_match.dart';

/// [GrammarGateway] answering from [found], by the text checked: nothing
/// for a text it doesn't hold. Remembers what was checked, in which
/// language; [refusal] refuses every check.
class FakeGrammarGateway({
  final Map<String, List<GrammarMatch>> found = const {},
}) implements GrammarGateway {
  /// The texts checked, in order, with the language asked for.
  final checked = <(String, String?)>[];

  /// Why every check is refused; null: none is.
  GrammarRefusalReason? refusal;

  @override
  Future<List<GrammarMatch>> check(String text, {String? language}) async {
    checked.add((text, language));
    if (refusal case final reason?) {
      throw GrammarRefused(reason);
    }
    return found[text] ?? const [];
  }
}
