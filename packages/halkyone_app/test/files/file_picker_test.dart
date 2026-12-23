import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/src/files/file_picker.dart';

void main() {
  // file_selector_linux refuses a group that neither allows any file nor
  // names extensions or media types, before any dialog opens (found 16 Nov
  // 2026: Myrmex's Attach did nothing on Linux).
  bool linuxTakes(List<String> extensions) =>
      typeGroupsFor('Files', extensions).every(
        (group) =>
            group.allowsAny ||
            (group.extensions?.isNotEmpty ?? false) ||
            (group.mimeTypes?.isNotEmpty ?? false),
      );

  test('any file: no filter at all, which every platform takes', () {
    expect(typeGroupsFor('Files', const []), isEmpty);
    expect(linuxTakes(const []), isTrue);
  });

  test('named extensions filter by them', () {
    final groups = typeGroupsFor('Anki', const ['apkg', 'colpkg']);
    expect(linuxTakes(const ['apkg', 'colpkg']), isTrue);
    expect(groups.single.extensions, ['apkg', 'colpkg']);
  });
}
