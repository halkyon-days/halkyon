import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/release_material.dart';

/// The material confirmed before publishing (ADR 0044, D8 and D9).
void main() {
  const items = [
    MaterialItem(
      id: 'n1',
      kind: MaterialKind.note,
      title: 'Particles',
      studysetId: 's',
    ),
    MaterialItem(
      id: 'n2',
      kind: MaterialKind.note,
      title: 'Verbs',
      studysetId: 's',
    ),
    MaterialItem(
      id: 'p1',
      kind: MaterialKind.pdf,
      title: 'Book',
      studysetId: 's',
    ),
    MaterialItem(
      id: 'f1',
      kind: MaterialKind.file,
      title: 'Read me',
      studysetId: 's',
    ),
  ];

  test('nothing is ticked at first but what the latest release held', () {
    expect(MaterialChoice.initial(items, const {}).ticked, isEmpty);
    expect(
      MaterialChoice.initial(items, const {'p1', 'gone'}).ticked,
      {'p1'},
    );
    expect(MaterialChoice.initial(items, const {}).leftOut, [
      'n1',
      'n2',
      'p1',
      'f1',
    ]);
  });

  test('a kind is ticked whole, or none of it, and says how much is', () {
    final none = MaterialChoice.initial(items, const {});
    expect(none.allOf(MaterialKind.note), isFalse);
    final notes = none.withKind(MaterialKind.note, ticked: true);
    expect(notes.ticked, {'n1', 'n2'});
    expect(notes.allOf(MaterialKind.note), isTrue);
    expect(notes.allOf(MaterialKind.pdf), isFalse);
    expect(notes.toggled('n1').allOf(MaterialKind.note), isNull);
    expect(
      notes.withKind(MaterialKind.note, ticked: false).ticked,
      isEmpty,
    );
  });

  test('everything but this, and nothing but this, across the kinds', () {
    final none = MaterialChoice.initial(items, const {});
    expect(none.allBut('n2').ticked, {'n1', 'p1', 'f1'});
    expect(none.allBut('n2').leftOut, ['n2']);
    expect(none.allBut('n2').onlyThis('f1').ticked, {'f1'});
    expect(none.toggled('p1').toggled('p1').ticked, isEmpty);
  });
}
