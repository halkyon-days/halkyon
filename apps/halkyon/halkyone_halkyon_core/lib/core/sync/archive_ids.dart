import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';

/// The id the top studyset of the archive whose top was [archiveTop] gets
/// as it is imported, the [generation]th time: the first (0) while that
/// import is anywhere but Recently deleted, so importing the archive again
/// finds what the first wrote and adds only what it lacks; the next once it
/// is deleted, so the archive is then imported afresh, beside the deleted
/// one (decided 5 Dec 2026). A UUID v7 of [archiveTop]'s time, as the app
/// reads a studyset's creation from its id.
String archiveTopId(String archiveTop, int generation) => _derived(
  'top\n$archiveTop\n$generation',
  uuidV7Time(archiveTop) ?? DateTime.fromMillisecondsSinceEpoch(0),
);

/// The id the archive's item [item] gets as it is imported under the top
/// studyset [top] ([archiveTopId]): a UUID v7 of [item]'s time where its id
/// is one, else of [top]'s.
String archiveItemId(String top, String item) => _derived(
  'item\n$top\n$item',
  uuidV7Time(item) ?? uuidV7Time(top) ?? DateTime.fromMillisecondsSinceEpoch(0),
);

/// A UUID v7 (RFC 9562) of [at], the rest of it [name]'s SHA-256.
String _derived(String name, DateTime at) {
  final hash = sha256
      .convert(utf8.encode('halkyon archive id v1\n$name'))
      .bytes;
  final bytes = [...hash.take(16)];
  // the milliseconds in 48 bits, by division: a browser's ints are doubles,
  // whose shifts keep 32 bits alone
  var millis = at.millisecondsSinceEpoch;
  for (var i = 5; i >= 0; i--) {
    bytes[i] = millis % 256;
    millis ~/= 256;
  }
  bytes[6] = 0x70 | (bytes[6] & 0x0f);
  bytes[8] = 0x80 | (bytes[8] & 0x3f);
  final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')]
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
