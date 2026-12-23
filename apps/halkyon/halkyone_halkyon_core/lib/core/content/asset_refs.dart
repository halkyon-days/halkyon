import 'dart:convert';
import 'dart:typed_data';

// The asset rows a payload names (Halkyon's ADR 0043), apart from Privacy
// (ADR 0080, D9), as the feedback's repository swaps them on either backend.

/// The asset rows [payload] names: whole `asset:<id>` values (images,
/// sounds, screenshots) and a PDF's `asset`.
Set<String> assetsInPayload(ByteData payload) {
  final named = <String>{};
  void visit(Object? value, [String? key]) {
    switch (value) {
      case final String text when text.startsWith('asset:'):
        named.add(text.substring('asset:'.length));
      case final String text when key == 'asset':
        named.add(text);
      case final Map<String, Object?> map:
        map.forEach((key, value) => visit(value, key));
      case final List<Object?> list:
        list.forEach(visit);
    }
  }

  visit(payloadJson(payload));
  return named;
}

/// [payload] naming the asset rows [swaps] gives for those it names (whole
/// values alone, never text); [payload] itself where it names none.
ByteData payloadWithAssets(ByteData payload, Map<String, String> swaps) {
  if (swaps.isEmpty) {
    return payload;
  }
  var changed = false;
  Object? swapped(Object? value, [String? key]) {
    switch (value) {
      case final String text
          when text.startsWith('asset:') &&
              swaps.containsKey(text.substring('asset:'.length)):
        changed = true;
        return 'asset:${swaps[text.substring('asset:'.length)]}';
      case final String text when key == 'asset' && swaps.containsKey(text):
        changed = true;
        return swaps[text];
      case final Map<String, Object?> map:
        return {
          for (final MapEntry(:key, :value) in map.entries)
            key: swapped(value, key),
        };
      case final List<Object?> list:
        return [for (final item in list) swapped(item)];
      default:
        return value;
    }
  }

  final json = payloadJson(payload);
  if (json == null) {
    return payload;
  }
  final result = swapped(json);
  return changed
      ? ByteData.sublistView(utf8.encode(jsonEncode(result)))
      : payload;
}

/// [payload]'s JSON; null for a blank one or one that isn't JSON.
Object? payloadJson(ByteData payload) {
  if (payload.lengthInBytes == 0) {
    return null;
  }
  try {
    return jsonDecode(utf8.decode(Uint8List.sublistView(payload)));
  } on FormatException {
    return null;
  }
}
