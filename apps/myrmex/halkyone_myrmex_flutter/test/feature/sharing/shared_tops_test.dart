import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';

/// The project at the top of each shared space, as the sharing screens name
/// it (ADR 0052, D4, D14): the one whose parent isn't in its space.
void main() {
  StoredProject project(
    String id,
    String name, {
    String? parentId,
    String? sharedIn,
  }) => StoredProject(
    id,
    ProjectContent(name: name, parentId: parentId),
    sharedIn: sharedIn,
  );

  test('each space names the project whose parent is outside it', () {
    expect(
      sharedTopsOf([
        project('work', 'Work'),
        project('garden', 'Garden', parentId: 'home', sharedIn: 's1'),
        project('home', 'Home', sharedIn: 's1'),
        project('trip', 'Trip', sharedIn: 's2'),
      ]),
      {
        's1': (id: 'home', title: 'Home'),
        's2': (id: 'trip', title: 'Trip'),
      },
    );
  });

  test("a space whose projects haven't arrived, or don't open, is left "
      'out', () {
    expect(
      sharedTopsOf([
        const StoredProject('locked', null, sharedIn: 's1'),
        project('work', 'Work'),
      ]),
      isEmpty,
    );
  });
}
