import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_match.dart';

/// [GrammarGateway] through the Serverpod client.
class ServerpodGrammarGateway(final protocol.Client _client)
    implements GrammarGateway {
  @override
  Future<List<GrammarMatch>> check(String text, {String? language}) async {
    try {
      final check = await _client.grammar.check(
        text: text,
        language: language,
      );
      return [
        for (final match in check.matches)
          GrammarMatch(
            offset: match.offset,
            length: match.length,
            message: match.message,
            shortMessage: match.shortMessage,
            replacements: match.replacements,
            rule: match.rule,
            category: match.category,
          ),
      ];
    } on protocol.GrammarRefusedException catch (refused) {
      throw GrammarRefused(switch (refused.reason) {
        protocol.GrammarRefusal.unavailable => GrammarRefusalReason.unavailable,
        protocol.GrammarRefusal.unknownLanguage =>
          GrammarRefusalReason.unknownLanguage,
        protocol.GrammarRefusal.tooLong => GrammarRefusalReason.tooLong,
        protocol.GrammarRefusal.tooOften => GrammarRefusalReason.tooOften,
      });
    }
  }
}
