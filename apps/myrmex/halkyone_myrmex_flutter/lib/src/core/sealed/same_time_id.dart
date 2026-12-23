import 'package:halkyone_core/halkyone_core.dart' show generateUuidV7;

/// A new UUID v7 for a row copied from the row [old], at the time [old] was
/// made where it is a UUID v7 itself (its first 48 bits, milliseconds since
/// 1970), with fresh random bits after them; so when it was added still
/// shows (an import's, ADR 0052, D17; a move's across spaces, D18).
String sameTimeId(String old) {
  final fresh = generateUuidV7();
  return _v7.hasMatch(old) ? old.substring(0, 13) + fresh.substring(13) : fresh;
}

final _v7 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);
