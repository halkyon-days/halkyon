/// When the UUID v7 [id] was made, from the milliseconds since 1970 in its
/// first 48 bits (RFC 9562), in UTC; null for an id of another version.
DateTime? uuidV7Time(String id) {
  final hex = id.replaceAll('-', '');
  if (hex.length != 32 || hex[12] != '7') {
    return null;
  }
  final millis = int.tryParse(hex.substring(0, 12), radix: 16);
  return millis == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
}
