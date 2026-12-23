import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/data/stroke_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('a stroke', () {
    test('as points: a line cut into steps, its ends kept', () {
      final points = strokePolyline('M10,10L20,10');

      expect(points, hasLength(11));
      expect(points.first, (x: 10.0, y: 10.0));
      expect(points.last, (x: 20.0, y: 10.0));
    });

    test('as points: a curve flattened, no step longer than asked, ending '
        'where it ends', () {
      final points = strokePolyline('M0,0c10,0,20,10,20,20', step: 2);

      expect(points.last.x, closeTo(20, 1e-9));
      expect(points.last.y, closeTo(20, 1e-9));
      for (var i = 1; i < points.length; i++) {
        final (:x, :y) = points[i];
        final before = points[i - 1];
        final dx = x - before.x;
        final dy = y - before.y;
        expect(dx * dx + dy * dy, lessThanOrEqualTo(4 + 1e-9));
      }
    });
  });

  group('the bundled strokes', () {
    test("a character's strokes in order, and its components", () async {
      final strokes = StrokeRepository();

      final eat = await strokes.strokesOf('食');
      expect(eat!.paths, hasLength(9));
      expect(eat.paths.first, startsWith('M52.75,10.5'));
      expect((await strokes.strokesOf('語'))!.components, ['言', '吾']);
      expect((await strokes.strokesOf('あ'))!.paths, hasLength(3));
      expect(strokes.read('食'), eat);
    });

    test('none for a character KanjiVG has no file for, or for more than '
        'one character', () async {
      final strokes = StrokeRepository();

      expect(await strokes.strokesOf('😀'), isNull);
      expect(await strokes.strokesOf('食べる'), isNull);
      expect(await strokes.strokesOf(''), isNull);
    });

    test("Chinese draws its characters as Make Me a Hanzi does, KanjiVG's "
        'for what it lacks; Korean its letters with its own strokes', () async {
      final strokes = StrokeRepository();

      // 说 is simplified Chinese's alone, which KanjiVG doesn't draw.
      expect(await strokes.strokesOf('说'), isNull);
      final say = await strokes.strokesOf('说', language: 'zh-Hans');
      expect(say!.paths, hasLength(9));
      expect(strokes.read('说', language: 'zh'), say);
      // 水 is drawn by both, each in its own shapes.
      expect(
        (await strokes.strokesOf('水', language: 'zh'))!.paths,
        isNot((await strokes.strokesOf('水'))!.paths),
      );
      // A kana Make Me a Hanzi doesn't draw comes from KanjiVG.
      expect(await strokes.strokesOf('あ', language: 'zh'), isNotNull);
      expect(
        (await strokes.strokesOf('ㄹ', language: 'ko'))!.paths,
        hasLength(3),
      );
      expect(
        (await strokes.strokesOf('ㄺ', language: 'ko'))!.components,
        ['ㄹ', 'ㄱ'],
      );
      expect(await strokes.strokesOf('ㄹ', language: 'ja'), isNull);
    });

    test('each set by language: Japanese KanjiVG, Chinese Make Me a Hanzi '
        'first, Korean its letters first', () {
      expect(StrokeSet.of(null), [StrokeSet.kanjivg]);
      expect(StrokeSet.of('zh-Hant'), [
        StrokeSet.makemeahanzi,
        StrokeSet.kanjivg,
      ]);
      expect(StrokeSet.of('ko').first, StrokeSet.hangul);
    });

    test('the file a character is in: each 256 code points', () {
      expect(strokeFileOf('食'), '098');
      expect(strokeFileOf('あ'), '030');
    });
  });
}
