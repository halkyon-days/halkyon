import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/conflict_versions.dart';
import 'package:material_ui/material_ui.dart';

enum _Field() {
  title,
  body,
}

void main() {
  testWidgets('shows every version of every field with its name, and Keep '
      'keeps that one', (tester) async {
    final kept = <(_Field, Object?)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ConflictVersions<_Field>(
              versions: const {
                _Field.title: ['Kanji', 'Kanji N5'],
                _Field.body: ['Characters'],
              },
              nameOf: (field) => field.name,
              show: (version) => Text('$version'),
              onKept: (field, version) => kept.add((field, version)),
              keepLabel: 'Keep this',
            ),
          ),
        ),
      ),
    );

    expect(find.text('title'), findsNWidgets(2));
    expect(find.text('body'), findsOneWidget);
    expect(find.text('Keep this'), findsNWidgets(3));

    await tester.tap(find.text('Keep this').at(1));
    expect(kept, [(_Field.title, 'Kanji N5')]);
  });
}
