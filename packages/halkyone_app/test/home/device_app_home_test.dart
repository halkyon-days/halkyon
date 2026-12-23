import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:path/path.dart' as p;

/// The device's home (Halkyon's ADR 0046, D15): where the device kept
/// everything before there was a home.
void main() {
  final builtIn = Instance.parse('learn.example.org')!;
  final other = Instance.parse('other.example.org')!;
  late Directory support;
  late DeviceAppHome home;

  setUp(() async {
    support = await Directory.systemTemp.createTemp('home');
    addTearDown(() => support.delete(recursive: true));
    home = DeviceAppHome(
      support.path,
      storage: InstanceStorage(support.path, builtIn: builtIn),
    );
  });

  test("the device's own documents are in the support folder", () async {
    await home.shelf.document('look.json').write('{}');

    expect(File(p.join(support.path, 'look.json')).existsSync(), isTrue);
  });

  test("each instance's people are in its own folder, a person's place in "
      'theirs', () async {
    for (final (instance, folder) in [
      (builtIn, p.join(support.path, 'people')),
      (other, p.join(support.path, 'instances', 'other.example.org', 'people')),
    ]) {
      final instanceHome = home.of(instance);

      await instanceHome.people.document('sign_in_addresses.json').write('{}');
      final place = await instanceHome.places.openOnly('person-1');

      expect(
        File(p.join(folder, 'sign_in_addresses.json')).existsSync(),
        isTrue,
        reason: instance.name,
      );
      expect(place.folder.path, p.join(folder, 'person-1'));
      expect(place.database, p.join(folder, 'person-1', 'sync.sqlite'));
    }
  });

  test('keeps everyone signed in, offering no choice', () async {
    final keeping = home.of(builtIn).keeping;

    expect(keeping.offered, isFalse);
    expect(await keeping.kept(), isTrue);
  });
}
