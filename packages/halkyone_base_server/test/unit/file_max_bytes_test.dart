import 'package:halkyone_base_server/base.dart';
import 'package:test/test.dart';

/// The largest file an instance keeps, its operator's word (Halkyon's ADR
/// 0048's amendment of 23 Nov 2026): FILE_MAX_MB, up to 500 MB while files
/// live in the database (ADR 0058).
void main() {
  const mib = 1024 * 1024;

  test('is 100 MB where the operator says nothing', () {
    expect(FileStore.maxBytesFromEnvironment({}), 100 * mib);
    expect(FileStore.maxBytesFromEnvironment({'FILE_MAX_MB': ''}), 100 * mib);
  });

  test('is what the operator sets, up to 500 MB', () {
    expect(
      FileStore.maxBytesFromEnvironment({'FILE_MAX_MB': '350'}),
      350 * mib,
    );
    expect(
      FileStore.maxBytesFromEnvironment({'FILE_MAX_MB': '500'}),
      FileStore.ceilingBytes,
    );
  });

  test('stops the server above 500 MB, which the database cannot hold '
      'safely yet, and for what is no size', () {
    for (final value in ['501', '2000', '0', '-5', 'lots', '1.5']) {
      expect(
        () => FileStore.maxBytesFromEnvironment({'FILE_MAX_MB': value}),
        throwsStateError,
        reason: value,
      );
    }
  });
}
