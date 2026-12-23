import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:test/test.dart';

// The largest PDF an instance takes, as its basics say (FILE_MAX_MB, ADR
// 0048's amendment of 23 Nov 2026).
void main() {
  test("is the instance's own, asked once and kept", () async {
    var asked = 0;
    final most = AssetRepository.instanceMaxPdfBytes(() async {
      asked++;
      return 300 * 1024 * 1024;
    });

    expect(await most(), 300 * 1024 * 1024);
    expect(await most(), 300 * 1024 * 1024);
    expect(asked, 1);
  });

  test('is 100 MB where the instance names none', () async {
    final most = AssetRepository.instanceMaxPdfBytes(() async => null);

    expect(await most(), AssetRepository.defaultMaxPdfBytes);
  });

  test("is 100 MB while the instance can't be asked, and asked again "
      'next time', () async {
    var reachable = false;
    final most = AssetRepository.instanceMaxPdfBytes(() async {
      if (!reachable) {
        throw Exception('out of reach');
      }
      return 200 * 1024 * 1024;
    });

    expect(await most(), AssetRepository.defaultMaxPdfBytes);
    reachable = true;
    expect(await most(), 200 * 1024 * 1024);
  });
}
