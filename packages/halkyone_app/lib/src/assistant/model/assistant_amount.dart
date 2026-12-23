import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';

/// A limit as the operator types it, in [unit]: an amount of money with up
/// to six decimals (a point or a comma before them), as millionths; tokens
/// as a whole number, its thousands grouped by points or commas, or not
/// (`1000000`, `1,000,000`); spaces and underscores left out. Empty means
/// no limit (null); anything else that isn't a number of at most 12 digits
/// (before the decimals) is a [FormatException].
int? limitFromText(String text, AssistantLimitUnit unit) {
  final typed = text.trim().replaceAll(RegExp(r'[\s_]'), '');
  if (typed.isEmpty) {
    return null;
  }
  switch (unit) {
    case AssistantLimitUnit.tokens:
      final grouped = RegExp(r'^\d{1,3}([,.])\d{3}(?:\1\d{3})*$');
      final digits = typed.replaceAll(RegExp('[,.]'), '');
      if ((!RegExp(r'^\d+$').hasMatch(typed) && !grouped.hasMatch(typed)) ||
          digits.length > 12) {
        throw FormatException('Not a number of tokens', text);
      }
      return int.parse(digits);
    case AssistantLimitUnit.money:
      final match = RegExp(r'^(\d{1,12})(?:[.,](\d{1,6}))?$').firstMatch(typed);
      if (match == null) {
        throw FormatException('Not an amount', text);
      }
      final whole = int.parse(match[1]!);
      final fraction = (match[2] ?? '').padRight(6, '0');
      return whole * 1000000 + int.parse(fraction);
  }
}

/// [limit], in [unit], as [limitFromText] reads it back: money with a
/// point and no more decimals than it has, tokens as digits; empty for no
/// limit.
String limitText(int? limit, AssistantLimitUnit unit) {
  if (limit == null) {
    return '';
  }
  return switch (unit) {
    AssistantLimitUnit.tokens => '$limit',
    AssistantLimitUnit.money => _decimal(limit),
  };
}

String _decimal(int micros) {
  final whole = micros ~/ 1000000;
  final fraction = (micros % 1000000)
      .toString()
      .padLeft(6, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return fraction.isEmpty ? '$whole' : '$whole.$fraction';
}
