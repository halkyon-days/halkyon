import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

ByteData _bytes(Object json) =>
    ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(json))));

/// A place's payload (ADR 0034, D5): what it writes reads back, and what
/// it can't read is left out rather than shown half.
void main() {
  test("a home and a gym read back as written, a person's own item too", () {
    for (final place in [
      PlaceContent.home('Home'),
      PlaceContent.gym('Gym'),
      const PlaceContent(
        name: 'Garage',
        items: [
          EquipmentItem(kind: EquipmentKind.own, name: 'Sandbag', count: 2),
        ],
      ),
    ]) {
      expect(decodePlace(encodePlace(place)), place);
    }
  });

  test('plates are kept in grams, the heaviest first', () {
    final json = jsonDecode(
      utf8.decode(
        Uint8List.sublistView(
          encodePlace(
            const PlaceContent(
              name: 'Home',
              items: [
                EquipmentItem(
                  kind: EquipmentKind.plates,
                  weights: {1250: 4, 20000: 2},
                ),
              ],
            ),
          ),
        ),
      ),
    ) as Map<String, Object?>;
    expect((json['items']! as List<Object?>).single, {
      'kind': 'plates',
      'count': 1,
      'weights': [
        [20000, 2],
        [1250, 4],
      ],
    });
  });

  test('a newer schema is skipped whole', () {
    expect(
      decodePlace(
        _bytes({'schemaVersion': 2, 'name': 'Home', 'items': <Object?>[]}),
      ),
      isNull,
    );
  });

  test('an unknown kind and a weight that is none are left out', () {
    expect(
      decodePlace(
        _bytes({
          'schemaVersion': 1,
          'name': 'Home',
          'items': [
            {'kind': 'rowingMachine'},
            {
              'kind': 'plates',
              'count': 0,
              'weights': [
                [5000, 2],
                [-1, 2],
                [2500, 0],
                'x',
              ],
            },
          ],
        }),
      ),
      const PlaceContent(
        name: 'Home',
        items: [
          EquipmentItem(kind: EquipmentKind.plates, weights: {5000: 2}),
        ],
      ),
    );
  });

  test('what is no place reads as none', () {
    expect(decodePlace(_bytes([1, 2])), isNull);
    expect(decodePlace(ByteData(0)), isNull);
  });

  test('a weight vest keeps its weight, and how far an adjustable one goes '
      '(ADR 0034, D7)', () {
    const place = PlaceContent(
      name: 'Home',
      items: [
        EquipmentItem(
          kind: EquipmentKind.weightVest,
          grams: 6000,
          gramsUpTo: 10000,
        ),
        EquipmentItem(kind: EquipmentKind.weightVest, grams: 8000),
      ],
    );
    expect(decodePlace(encodePlace(place)), place);
  });

  test("an upper weight that isn't above the vest's weight is left out", () {
    final place = decodePlace(
      _bytes({
        'schemaVersion': 1,
        'name': 'Home',
        'items': [
          {'kind': 'weightVest', 'count': 1, 'grams': 8000, 'gramsUpTo': 8000},
        ],
      }),
    );
    expect(place!.items.single.gramsUpTo, isNull);
  });
}
