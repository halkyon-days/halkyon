import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_server/src/generated/protocol.dart';

/// The instance's LanguageTool (ADR 0024): the open-source server of
/// `deploy/compose.languagetool.yaml`, or another the operator names
/// (`LANGUAGETOOL_URL`). Only the server talks to it, as it has no sign-in
/// of its own; what it is sent is never kept or logged.
class LanguageTool {
  LanguageTool(this.address);

  /// Where it answers (`http://languagetool:8081/`).
  final Uri address;

  /// How long a request may take.
  static const _timeout = Duration(seconds: 10);

  /// The variants spelling is checked in where LanguageTool is to recognise
  /// the language: without one it checks English, German, Portuguese and
  /// Catalan for grammar alone.
  static const preferredVariants = 'en-US,de-DE,pt-PT,ca-ES';

  /// The codes of the languages it checks (`de-DE`, `ja-JP`).
  Future<List<String>> languages() async {
    final answer = await _request('GET', 'v2/languages');
    if (answer is! List<Object?>) {
      throw const LanguageToolFailed('no list of languages');
    }
    return [
      for (final language in answer)
        if (language case {'longCode': final String code}) code,
    ];
  }

  /// What it finds in [text], checked in [language] (one of [languages], or
  /// `auto` to recognise it).
  Future<GrammarCheck> check(String text, String language) async {
    final answer = await _request('POST', 'v2/check', {
      'text': text,
      'language': language,
      if (language == 'auto') 'preferredVariants': preferredVariants,
    });
    if (answer is! Map<String, Object?>) {
      throw const LanguageToolFailed('no check');
    }
    return grammarCheckOf(answer);
  }

  /// [method] on [path], with [form] form-encoded as LanguageTool takes
  /// it; its JSON answer.
  Future<Object?> _request(
    String method,
    String path, [
    Map<String, String>? form,
  ]) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client
          .openUrl(method, address.resolve(path))
          .timeout(_timeout);
      if (form != null) {
        request.headers.contentType = ContentType(
          'application',
          'x-www-form-urlencoded',
          charset: 'utf-8',
        );
        request.write(Uri(queryParameters: form).query);
      }
      final response = await request.close().timeout(_timeout);
      final body = await utf8.decodeStream(response).timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) {
        // Never the body: LanguageTool's errors may quote what it was sent.
        throw LanguageToolFailed('answered ${response.statusCode}');
      }
      return jsonDecode(body);
    } on LanguageToolFailed {
      rethrow;
    } on Object catch (error) {
      throw LanguageToolFailed(error.runtimeType.toString());
    } finally {
      client.close(force: true);
    }
  }
}

/// LanguageTool didn't answer as it does: [reason] says how, never with
/// what it was sent.
class LanguageToolFailed implements Exception {
  const LanguageToolFailed(this.reason);

  final String reason;

  @override
  String toString() => 'LanguageTool failed: $reason';
}

/// The most matches one check returns, so a text full of them can't send
/// a device an answer without end.
const maxMatches = 200;

/// The most suggestions one match returns.
const maxReplacements = 8;

/// LanguageTool's answer to `/v2/check`, as the app gets it: its matches,
/// those it can place, at most [maxMatches] with at most [maxReplacements]
/// suggestions each, and the language it checked in.
GrammarCheck grammarCheckOf(Map<String, Object?> answer) {
  final found = switch (answer['matches']) {
    final List<Object?> matches => matches,
    _ => const <Object?>[],
  };
  final matches = [
    for (final match in found)
      if (match case {
        'offset': final int offset,
        'length': final int length,
        'message': final String message,
      })
        GrammarMatch(
          offset: offset,
          length: length,
          message: message,
          shortMessage: switch (match['shortMessage']) {
            final String short => short,
            _ => '',
          },
          replacements: [
            if (match['replacements'] case final List<Object?> replacements)
              for (final replacement in replacements)
                if (replacement case {'value': final String value}
                    when value.isNotEmpty)
                  value,
          ].take(maxReplacements).toList(),
          rule: switch (match['rule']) {
            {'id': final String id} => id,
            _ => '',
          },
          category: switch (match['rule']) {
            {'category': {'id': final String id}} => id,
            _ => '',
          },
        ),
  ];
  return GrammarCheck(
    matches: matches.take(maxMatches).toList(),
    language: switch (answer['language']) {
      {'code': 'auto', 'detectedLanguage': {'code': final String code}} => code,
      {'code': final String code} => code,
      _ => '',
    },
    truncated: matches.length > maxMatches,
  );
}

/// Where a language alone has several variants, the one LanguageTool checks
/// spelling in: it has none for `en` or `de` as such.
const _spellingVariants = {
  'en': 'en-US',
  'de': 'de-DE',
  'pt': 'pt-PT',
  'ca': 'ca-ES',
};

/// The code [tag] (a studyset's language, `de` or `en-GB`) is checked in,
/// of LanguageTool's [codes]: the tag as it stands, else the variant its
/// language spells in, its only variant, or the language alone; `auto` for
/// none, to recognise it; null where LanguageTool lacks it. Traditional
/// Chinese has none: LanguageTool's one Chinese is simplified (`zh-CN`).
String? languageToolCode(String? tag, Iterable<String> codes) {
  final wanted = tag?.trim() ?? '';
  if (wanted.isEmpty) {
    return 'auto';
  }
  final byLower = {for (final code in codes) code.toLowerCase(): code};
  final subtags = wanted.toLowerCase().split(RegExp('[-_]'));
  final language = subtags.first;
  // A language alone only after its variants: LanguageTool lists `en` too,
  // which checks no spelling.
  if (subtags.length > 1) {
    if (byLower[subtags.join('-')] case final exact?) {
      return exact;
    }
  }
  if (language == 'zh' &&
      subtags.skip(1).any({'hant', 'tw', 'hk', 'mo'}.contains)) {
    return null;
  }
  if (_spellingVariants[language] case final variant?
      when byLower.containsKey(variant.toLowerCase())) {
    return byLower[variant.toLowerCase()];
  }
  final variants = [
    for (final code in codes)
      if (code.toLowerCase().startsWith('$language-')) code,
  ];
  if (variants.length == 1) {
    return variants.single;
  }
  return byLower[language];
}

/// The languages LanguageTool's [codes] check, each once and without its
/// variants (`de`, `ja`), in order: what the app asks about.
List<String> checkedLanguages(Iterable<String> codes) => {
  for (final code in codes) code.split('-').first.toLowerCase(),
}.toList()..sort();
