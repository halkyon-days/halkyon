import 'package:equatable/equatable.dart';

/// Something the instance's LanguageTool found in a text it checked (ADR
/// 0024): where, what is wrong, and what could stand there instead.
/// Shown, never kept.
final class const GrammarMatch({
  /// Where it starts in the text checked, in UTF-16 code units, as the
  /// editor's offsets count.
  required final int offset,

  /// How long it is, counted so.
  required final int length,

  /// What is wrong, in a sentence.
  required final String message,

  /// The same in a few words; may be empty.
  final String shortMessage = '',

  /// What could stand there instead, the likeliest first; none where the
  /// rule only points something out.
  final List<String> replacements = const [],

  /// LanguageTool's rule (`MORFOLOGIK_RULE_EN_US`).
  final String rule = '',

  /// Its category (`TYPOS`, `GRAMMAR`, `STYLE`).
  final String category = '',
}) with Equatable {
  /// Where it ends, past its last code unit.
  int get end => offset + length;

  /// What a menu or list names it by: [shortMessage], else [message].
  String get title => shortMessage.isNotEmpty ? shortMessage : message;

  /// The same, [by] code units further on, as text before it changed
  /// length.
  GrammarMatch shifted(int by) => GrammarMatch(
    offset: offset + by,
    length: length,
    message: message,
    shortMessage: shortMessage,
    replacements: replacements,
    rule: rule,
    category: category,
  );

  @override
  List<Object?> get props => [
    offset,
    length,
    message,
    shortMessage,
    replacements,
    rule,
    category,
  ];
}

/// Why the instance checked nothing.
enum GrammarRefusalReason() {
  /// It checks nothing, or its LanguageTool didn't answer.
  unavailable,

  /// Its LanguageTool doesn't check the language asked for.
  unknownLanguage,

  /// The text was longer than one check takes.
  tooLong,

  /// More checks in the last minute than a person may ask for.
  tooOften,
}

/// The instance checked nothing, for [reason].
final class const GrammarRefused(final GrammarRefusalReason reason)
    implements Exception {
  @override
  String toString() => 'GrammarRefused(${reason.name})';
}
