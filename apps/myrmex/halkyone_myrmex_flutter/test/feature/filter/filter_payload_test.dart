import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/data/filter_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

void main() {
  test('a filter comes back as it went', () {
    final filter = FilterContent(
      name: 'Urgent',
      query: 'today & p1',
      description: noteOf("What can't wait"),
      color: PaletteColor.cobalt,
      favorite: true,
      position: 3,
    );

    expect(decodeFilter(encodeFilter(filter)), filter);
  });

  test('the optional parts stay out of a plain filter', () {
    const filter = FilterContent(name: 'Mine', query: '#Home');

    expect(decodeFilter(encodeFilter(filter)), filter);
  });

  test('a filter of a later schema is not read', () {
    expect(
      decodeFilter(
        encodeJson(filterSchemaVersion + 1, {'name': 'New', 'query': 'today'}),
      ),
      isNull,
    );
  });

  test('a label keeps being a favourite, and older labels are none', () {
    const label = LabelContent(name: 'errand', favorite: true);

    expect(decodeLabel(encodeLabel(label)), label);
    expect(
      decodeLabel(encodeLabel(const LabelContent(name: 'old')))?.favorite,
      isFalse,
    );
  });
}
