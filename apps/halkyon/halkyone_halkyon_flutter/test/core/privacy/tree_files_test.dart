import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';

/// Which files a tree's content names, and naming moved ones anew (ADR
/// 0019): whole values alone, so text mentioning a file stays as it is.
void main() {
  const old = '01980000-0000-7000-8000-000000000001';
  const moved = '01980000-0000-7000-8000-0000000000aa';
  const other = '01980000-0000-7000-8000-000000000002';

  ByteData json(Object? value) =>
      ByteData.sublistView(utf8.encode(jsonEncode(value)));
  Object? read(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)));

  final card = {
    'schemaVersion': 9,
    'front': {
      'children': [
        {'type': 'image', 'url': 'asset:$old'},
        {'type': 'audio', 'url': 'asset:$other'},
        {'type': 'paragraph', 'text': 'see asset:$old in the text'},
      ],
    },
  };
  final pdf = {'schemaVersion': 2, 'title': 'A book', 'asset': old};

  test('finds the files content names: images, sounds and a PDF', () {
    expect(Privacy.assetsIn(json(card)), {old, other});
    expect(Privacy.assetsIn(json(pdf)), {old});
    expect(Privacy.assetsIn(ByteData(0)), isEmpty);
  });

  test('names a moved file anew where a value is it whole, never inside '
      'text, and leaves the others', () {
    final swapped =
        read(
              Privacy.withAssets(json(card), {old: moved}),
            )!
            as Map<String, Object?>;
    final front = swapped['front']! as Map<String, Object?>;
    final children = (front['children']! as List<Object?>)
        .cast<Map<String, Object?>>();

    expect(children[0]['url'], 'asset:$moved');
    expect(children[1]['url'], 'asset:$other');
    expect(children[2]['text'], 'see asset:$old in the text');
    expect(
      (read(Privacy.withAssets(json(pdf), {old: moved}))!
          as Map<String, Object?>)['asset'],
      moved,
    );
  });

  test('a payload naming none of the files moved is left as it is', () {
    final payload = json(card);

    expect(identical(Privacy.withAssets(payload, {}), payload), isTrue);
    expect(
      identical(Privacy.withAssets(payload, {'unknown': moved}), payload),
      isTrue,
    );
  });
}
