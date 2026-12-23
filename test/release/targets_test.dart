import 'package:test/test.dart';

import '../../tool/src/release/targets.dart';
import '../../tool/src/release/version.dart';

void main() {
  const apps = {'halkyon', 'myrmex', 'taygete'};

  test('one app, as before, with or without the version asked for', () {
    expect(parseTargets(['halkyon'], apps), [const ReleaseTarget('halkyon')]);
    expect(parseTargets(['taygete', 'minor'], apps), [
      const ReleaseTarget('taygete', Bump.minor),
    ]);
  });

  test('several apps, one after another in the order named, each with its '
      'own version asked for after a colon or not at all', () {
    expect(parseTargets(['taygete:minor', 'halkyon'], apps), [
      const ReleaseTarget('taygete', Bump.minor),
      const ReleaseTarget('halkyon'),
    ]);
    expect(parseTargets(['halkyon', 'taygete', 'patch'], apps), [
      const ReleaseTarget('halkyon'),
      const ReleaseTarget('taygete', Bump.patch),
    ]);
  });

  test('refuses no app, an unknown one, one named twice, a version without '
      'its app or asked for twice, and an unknown version', () {
    for (final words in [
      <String>[],
      ['enhydra'],
      ['halkyon', 'halkyon:minor'],
      ['minor'],
      ['halkyon:minor', 'patch'],
      ['halkyon', 'minor', 'patch'],
      ['halkyon:huge'],
      ['halkyon:'],
    ]) {
      expect(
        () => parseTargets(words, apps),
        throwsFormatException,
        reason: '$words',
      );
    }
  });
}
