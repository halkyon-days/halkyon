import 'package:halkyone_halkyon_curator/src/json_array_stream.dart';
import 'package:test/test.dart';

/// [json] fed in pieces of [size] characters.
Stream<String> pieces(String json, int size) => Stream.fromIterable([
  for (var i = 0; i < json.length; i += size)
    json.substring(i, (i + size).clamp(0, json.length)),
]);

void main() {
  const json =
      '{"version":"3.6.2","tags":{"v1":"Ichidan verb"},'
      r'"words":[{"id":"1","text":"a } brace and a \" quote"},'
      '{"id":"2","nested":[{"x":[1,2]}]}, {"id":"3"}],"after":true}';

  test("the array's elements come one by one, whatever the pieces", () async {
    for (final size in [1, 3, 7, json.length]) {
      final prefix = StringBuffer();
      final elements = await jsonArrayElements(
        pieces(json, size),
        key: 'words',
        prefix: prefix,
      ).toList();

      expect(elements, [
        {'id': '1', 'text': 'a } brace and a " quote'},
        {
          'id': '2',
          'nested': [
            {
              'x': [1, 2],
            },
          ],
        },
        {'id': '3'},
      ], reason: 'pieces of $size');
      expect(prefix.toString(), contains('"version":"3.6.2"'));
    }
  });

  test('an array that never ends is an error', () {
    expect(
      jsonArrayElements(
        pieces('{"words":[{"id":"1"}', 4),
        key: 'words',
      ).toList(),
      throwsFormatException,
    );
  });
}
