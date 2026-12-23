import 'package:halkyone_halkyon_core/core/sync/archive_ids.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:test/test.dart';

/// The ids an archive's items get as they are imported (decided 5 Dec 2026):
/// the same each time the same archive is imported, so a second import
/// finds what the first wrote; UUIDs v7 made when the item was, as the app
/// reads an item's creation from its id.
void main() {
  const top = '019a6f4c-1d2e-7a3b-8c4d-5e6f7a8b9c0d';
  const card = '019a7000-0000-7abc-9def-0123456789ab';

  group('archiveTopId', () {
    test('is the same for the same archive and generation, another for '
        'another', () {
      expect(archiveTopId(top, 0), archiveTopId(top, 0));
      expect(archiveTopId(top, 1), isNot(archiveTopId(top, 0)));
      expect(
        archiveTopId('019a6f4c-1d2e-7a3b-8c4d-5e6f7a8b9c0e', 0),
        isNot(archiveTopId(top, 0)),
      );
    });

    test("is a UUID v7 of the archive's top's time, not the archive's id", () {
      final id = archiveTopId(top, 0);
      expect(id, matches(_v7));
      expect(id, isNot(top));
      expect(uuidV7Time(id), uuidV7Time(top));
    });
  });

  group('archiveItemId', () {
    test(
      'is the same for the same top and item, another under another top',
      () {
        final under = archiveTopId(top, 0);
        expect(archiveItemId(under, card), archiveItemId(under, card));
        expect(
          archiveItemId(archiveTopId(top, 1), card),
          isNot(archiveItemId(under, card)),
        );
        expect(
          archiveItemId(under, '019a7000-0000-7abc-9def-0123456789ac'),
          isNot(archiveItemId(under, card)),
        );
      },
    );

    test("is a UUID v7 of the item's time where its id is one, else the "
        "top's", () {
      final under = archiveTopId(top, 0);
      expect(archiveItemId(under, card), matches(_v7));
      expect(uuidV7Time(archiveItemId(under, card)), uuidV7Time(card));
      expect(uuidV7Time(archiveItemId(under, 'card-1')), uuidV7Time(top));
    });

    test('keeps times past 2^32 milliseconds whole', () {
      final at = DateTime.utc(2026, 12, 5, 17, 40, 1, 234);
      final hex = at.millisecondsSinceEpoch.toRadixString(16).padLeft(12, '0');
      final item =
          '${hex.substring(0, 8)}-${hex.substring(8)}-7000-8000-'
          '000000000000';
      expect(
        uuidV7Time(archiveItemId(archiveTopId(top, 0), item)),
        at,
      );
    });
  });
}

final _v7 = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);
