/// The apps one run of the release tool releases, as its command line names
/// them: `halkyon`, `taygete minor` (as always), or several in a row,
/// `taygete:minor halkyon`, released one after another in that order.
library;

import 'version.dart';

/// An app to release, and the version asked for, if any.
final class const ReleaseTarget(final String app, [final Bump? chosen]) {
  @override
  bool operator ==(Object other) =>
      other is ReleaseTarget && other.app == app && other.chosen == chosen;

  @override
  int get hashCode => Object.hash(app, chosen);

  @override
  String toString() => chosen == null ? app : '$app:${chosen!.name}';
}

/// The apps [words] name, of [apps], each with its version if asked for:
/// after a colon (`taygete:minor`) or as the word after it (`taygete minor`).
/// Throws a [FormatException] saying what is wrong otherwise.
List<ReleaseTarget> parseTargets(List<String> words, Set<String> apps) {
  final bumps = Bump.values.asNameMap();
  final targets = <ReleaseTarget>[];
  for (final word in words) {
    if (bumps[word] case final bump?) {
      final last = targets.lastOrNull;
      if (last == null || last.chosen != null) {
        throw FormatException('$word: which app?');
      }
      targets[targets.length - 1] = ReleaseTarget(last.app, bump);
      continue;
    }
    final [app, ...rest] = word.split(':');
    if (!apps.contains(app)) {
      throw FormatException('No app "$app": one of ${apps.join(', ')}.');
    }
    if (targets.any((target) => target.app == app)) {
      throw FormatException('$app is named twice.');
    }
    switch (rest) {
      case []:
        targets.add(ReleaseTarget(app));
      case [final name] when bumps[name] != null:
        targets.add(ReleaseTarget(app, bumps[name]));
      default:
        throw FormatException(
          '$word: the version after the colon is none of major, minor, '
          'patch.',
        );
    }
  }
  if (targets.isEmpty) {
    throw const FormatException('No app named.');
  }
  return targets;
}
