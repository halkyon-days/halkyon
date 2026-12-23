import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart';

void main() {
  late StoredDocument file;

  setUp(() => file = MemoryDocumentShelf().document('sync_pending.json'));

  test('nothing kept yet: none pending, never synced here', () async {
    expect(await DocumentPendingChangesStore(file).read(), (
      pending: 0,
      synced: false,
    ));
  });

  test('keeps the count and whether a sync went through', () async {
    await DocumentPendingChangesStore(file).write((pending: 3, synced: true));

    expect(await DocumentPendingChangesStore(file).read(), (
      pending: 3,
      synced: true,
    ));
  });

  test('a file from before it kept that is a device that synced', () async {
    await file.write('{"pending": 2}');

    expect(await DocumentPendingChangesStore(file).read(), (
      pending: 2,
      synced: true,
    ));
  });
}
