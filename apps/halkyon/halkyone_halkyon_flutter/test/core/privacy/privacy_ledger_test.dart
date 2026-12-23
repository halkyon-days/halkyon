import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';

/// What a device keeps of the person's privacy (ADR 0019): nothing it saw
/// is lost to a write that failed.
void main() {
  test('a change whose write failed is written with the next one', () async {
    final store = _FlakyStore();
    final ledger = PrivacyLedger(store);
    await ledger.open();

    store.failing = true;
    ledger.sealedWith('card:1', 's1.a.1.x');
    await ledger.flush();
    expect(store.kept, isNull);

    store.failing = false;
    await ledger.flush();
    expect(store.kept?['items'], {'card:1': 's1.a.1.x'});
  });

  group('DocumentPrivacyLedgerStore', () {
    late DocumentShelf shelf;

    setUp(() => shelf = MemoryDocumentShelf());

    test('reads none before anything was kept, then what was', () async {
      final store = DocumentPrivacyLedgerStore(shelf);
      expect(await store.read(), isNull);

      await store.write({
        'items': {'card:1': 's1.a.1.x'},
      });
      expect(await DocumentPrivacyLedgerStore(shelf).read(), {
        'items': {'card:1': 's1.a.1.x'},
      });
      expect(await shelf.document('privacy.json').read(), isNotNull);
    });

    test('sets a damaged ledger aside, never reading it as none, and '
        'starts anew', () async {
      await shelf.document('privacy.json').write('{"items": {"card:1"');
      final store = DocumentPrivacyLedgerStore(shelf, now: () => 1234);

      await expectLater(store.read(), throwsFormatException);
      expect(
        await shelf.document('privacy.json.damaged-1234').read(),
        '{"items": {"card:1"',
      );
      expect(await shelf.document('privacy.json').read(), isNull);
      expect(await store.read(), isNull);
    });
  });

  test('a no from the register is never kept; a yes is', () async {
    final store = MemoryPrivacyLedgerStore();
    final ledger = PrivacyLedger(store)..registerHasKeys = true;
    await ledger.flush();

    final again = PrivacyLedger(store);
    await again.open();
    expect(again.registerHasKeys, isTrue);

    store.kept = {...?store.kept, 'registerHasKeys': false};
    final older = PrivacyLedger(store);
    await older.open();
    expect(older.registerHasKeys, isNull);
  });
}

/// A store whose writes fail while [failing].
final class _FlakyStore() implements PrivacyLedgerStore {
  bool failing = false;
  Map<String, Object?>? kept;

  @override
  Future<Map<String, Object?>?> read() async => kept;

  @override
  Future<void> write(Map<String, Object?> ledger) async {
    if (failing) {
      throw StateError('Disk full');
    }
    kept = ledger;
  }
}
