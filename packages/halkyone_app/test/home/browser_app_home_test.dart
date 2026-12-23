import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_browser/halkyone_browser.dart';
import 'package:halkyone_core/halkyone_core.dart';

final class _Databases() implements BrowserDatabases {
  final deleted = <String>[];
  final stillOpen = <String>{};

  @override
  Future<void> delete(String name) async {
    if (stillOpen.contains(name)) {
      throw StateError('$name is open');
    }
    deleted.add(name);
  }
}

final class _Sealer() implements TextSealer {
  @override
  Future<String> seal(String name, String text) async => '$name:$text';

  @override
  Future<String?> open(String name, String sealed) async =>
      sealed.startsWith('$name:') ? sealed.substring(name.length + 1) : null;

  @override
  Future<void> forget() async {}
}

/// The browser's home (Halkyon's ADR 0046, D10, D11, D15).
void main() {
  final served = Instance.parse('halkyon.example.org')!;
  final other = Instance.parse('other.example.org:8443')!;
  late MemoryDocumentShelf shelf;
  late _Databases databases;
  late BrowserAppHome home;

  BrowserAppHome homeOf({bool otherInstances = false}) => BrowserAppHome(
    shelf,
    builtIn: served,
    otherInstances: otherInstances,
    databases: databases,
    sealer: _Sealer(),
    storage: FakeStorageKeeping(),
  );

  setUp(() {
    shelf = MemoryDocumentShelf();
    databases = _Databases();
    home = homeOf();
  });

  test('is the home of the instance that serves the app, and no other', () {
    expect(home.of(served), same(home.of(served)));
    expect(
      () => home.of(Instance.parse('other.example.org')!),
      throwsArgumentError,
    );
  });

  test('keeps the people under people/, each person a shelf of it, and '
      'what is kept signed in under keeping/', () async {
    final instance = home.of(served);

    await instance.people.document('sign_in_addresses.json').write('{}');
    final place = await instance.places.openOnly('person-1');
    await place.shelf.document('look.json').write('{}');
    await instance.keeping.keep(kept: true);

    expect(
      await shelf.shelf('people').document('sign_in_addresses.json').read(),
      '{}',
    );
    expect(
      await shelf
          .shelf('people')
          .shelf('person-1')
          .document('look.json')
          .read(),
      '{}',
    );
    expect(place.database, 'people/person-1/sync.sqlite');
    expect(
      await shelf.shelf('keeping').document('keep_signed_in.json').read(),
      isNotNull,
    );
  });

  test("the session, the keys and the wait are the keeping's", () {
    final instance = home.of(served);

    expect(instance.keeping.offered, isTrue);
    expect(instance.session, same(instance.keeping.session));
    expect(instance.accountKeys, same(instance.keeping.accountKeys));
    expect(instance.waits, same(instance.keeping.waits));
  });

  group('with other instances, as the reading companion keeps them '
      "(Halkyon's ADR 0047, D12)", () {
    setUp(() => home = homeOf(otherInstances: true));

    test("keeps another instance's people, databases and keeping under "
        'instances/<name>/, apart from the first', () async {
      final first = home.of(served);
      final second = home.of(other);
      await first.places.openOnly('person-1');

      final place = await second.places.openOnly('person-2');
      await second.people.document('sign_in_addresses.json').write('{}');
      await second.keeping.keep(kept: true);

      expect(second, same(home.of(other)));
      expect(
        place.database,
        'instances/other.example.org_8443/people/person-2/sync.sqlite',
      );
      final kept = shelf.shelf('instances').shelf('other.example.org_8443');
      expect(
        await kept.shelf('people').document('sign_in_addresses.json').read(),
        '{}',
      );
      expect(
        await kept.shelf('keeping').document('keep_signed_in.json').read(),
        isNotNull,
      );
      expect(
        await shelf.shelf('keeping').document('keep_signed_in.json').read(),
        isNull,
        reason: "the first instance's keeping is its own",
      );
      expect(await shelf.shelf('people').shelves(), ['person-1']);
    });

    test('forgetting an instance wipes its people, their databases and its '
        'keeping, and nothing of another', () async {
      await home.of(served).places.openOnly('person-1');
      await home.of(other).places.openOnly('person-2');
      await home.of(other).keeping.keep(kept: true);
      await shelf.document('look.json').write('{}');

      await home.forget(other);

      expect(databases.deleted, [
        'instances/other.example.org_8443/people/person-2/sync.sqlite',
      ]);
      expect(await shelf.shelf('instances').shelves(), isEmpty);
      expect(await shelf.shelf('people').shelves(), ['person-1']);

      await home.forget(served);

      expect(databases.deleted, contains('people/person-1/sync.sqlite'));
      expect(await shelf.shelves(), isNot(contains('people')));
      expect(
        await shelf.document('look.json').read(),
        '{}',
        reason: "the device's own documents stay",
      );
    });

    test('forgetting an instance whose database is still open fails, and '
        'keeps that person', () async {
      await home.of(other).places.openOnly('person-2');
      await home.of(other).keeping.keep(kept: true);
      databases.stillOpen.add(
        'instances/other.example.org_8443/people/person-2/sync.sqlite',
      );

      await expectLater(home.forget(other), throwsStateError);

      expect(
        await shelf
            .shelf('instances')
            .shelf('other.example.org_8443')
            .shelf('people')
            .shelves(),
        ['person-2'],
      );
      expect(
        await shelf
            .shelf('instances')
            .shelf('other.example.org_8443')
            .shelf('keeping')
            .document('keep_signed_in.json')
            .read(),
        isNull,
        reason: 'what keeps the person signed in goes all the same',
      );
    });

    test(
      'an instance forgotten is opened anew, with nothing held of it',
      () async {
        await home.of(other).keeping.keep(kept: true);
        final before = home.of(other);

        await home.forget(other);

        expect(home.of(other), isNot(same(before)));
      },
    );

    test('shares a place between addresses its name leaves the same, but '
        'never with the first instance', () {
      expect(
        home.sharesWith(
          Instance.parse('http://other.example.org:8443')!,
          other,
        ),
        isTrue,
      );
      expect(home.sharesWith(other, other), isFalse);
      expect(
        home.sharesWith(served, Instance.parse('http://halkyon.example.org')!),
        isFalse,
      );
    });
  });

  test('was used before once the first instance keeps anyone', () async {
    expect(await home.usedBefore(), isFalse);

    await home.of(served).places.openOnly('person-1');

    expect(await home.usedBefore(), isTrue);
  });
}
