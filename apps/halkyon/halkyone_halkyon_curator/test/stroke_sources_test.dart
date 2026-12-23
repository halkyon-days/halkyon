import 'dart:io';

import 'package:halkyone_halkyon_curator/src/sources/hangul_strokes.dart';
import 'package:halkyone_halkyon_curator/src/sources/kanjivg.dart';
import 'package:halkyone_halkyon_curator/src/sources/makemeahanzi.dart';
import 'package:test/test.dart';

void main() {
  test("Make Me a Hanzi's medians as lines in KanjiVG's square, y pointing "
      'down; the first split of the decomposition as components', () {
    final strokes = makemeahanziStrokes(
      File('test/fixtures/makemeahanzi-graphics-sample.txt').readAsLinesSync(),
      dictionary: File('test/fixtures/makemeahanzi-dictionary-sample.txt')
          .readAsLinesSync(),
    );

    final water = strokes['水']!;
    expect(water.strokes, hasLength(4));
    // [473, 814] in its square whose y points up from 124 below the
    // bottom: x 473 × 109 / 1024, y (900 − 814) × 109 / 1024.
    expect(water.strokes.first, startsWith('M50.3,9.2 L53.2,11.2'));
    // 水's decomposition (⿻亅？) names one part; the unknown one is left out.
    expect(water.components, ['亅']);
    expect(strokes['海']!.components, ['氵', '每']);
    expect(strokes['海']!.strokes, hasLength(10));
  });

  test('stroke files say how they were changed where the licence asks', () {
    final files = strokeFiles(
      makemeahanziStrokes(
        File('test/fixtures/makemeahanzi-graphics-sample.txt')
            .readAsLinesSync(),
      ),
      notice: makemeahanziNotice('2026-10-14'),
    );

    expect(files.keys, ['06c', '06d']);
    expect(files['06c']!['notice'], contains('on 2026-10-14'));
    expect(files['06c']!['水'], isA<Map<String, Object>>());
  });

  test('the Hangul letters: each in the order schools teach, the pairs of '
      'consonants side by side, each in its half', () {
    final strokes = hangulStrokes();

    expect(strokes, hasLength(51));
    expect(strokes['ㄹ']!.strokes, hasLength(3));
    expect(strokes['ㅇ']!.strokes.single, startsWith('M54.5,24.5 C38,24.5'));
    final cluster = strokes['ㄺ']!;
    expect(cluster.components, ['ㄹ', 'ㄱ']);
    expect(cluster.strokes, hasLength(4));
    // ㄹ narrowed into the left half, ㄱ into the right one.
    expect(cluster.strokes.first, startsWith('M19.4,22 L44.2,22'));
    expect(cluster.strokes.last, startsWith('M62.4,26'));
  });
}
