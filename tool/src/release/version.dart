/// Versions and the commits that decide them, as releases read them.
library;

/// A version, `<major>.<minor>.<patch>`, as semantic versioning has it.
final class const Version(final int major, final int minor, final int patch) {
  /// [text] as a version, or null when it is none (no prefix, no suffix).
  static Version? tryParse(String text) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)$').firstMatch(text);
    if (match == null) {
      return null;
    }
    return Version(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  /// This version raised by [bump], the parts after it starting again.
  Version bumped(Bump bump) => switch (bump) {
    Bump.major => Version(major + 1, 0, 0),
    Bump.minor => Version(major, minor + 1, 0),
    Bump.patch => Version(major, minor, patch + 1),
  };

  @override
  bool operator ==(Object other) =>
      other is Version &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Which part of a version a release raises.
enum Bump() {
  major,
  minor,
  patch,
}

/// The version and build number a pubspec declares (`version: 0.17.0+20`),
/// or null when its version line isn't `<major>.<minor>.<patch>+<build>`.
(Version, int)? declaredVersion(String pubspec) {
  final match = RegExp(
    r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$',
    multiLine: true,
  ).firstMatch(pubspec);
  if (match == null) {
    return null;
  }
  return (Version.tryParse(match.group(1)!)!, int.parse(match.group(2)!));
}

/// A commit, as far as a release reads it: its subject and body, and the
/// files it changed (none for a merge).
final class const Commit({
  required final String hash,
  required final String subject,
  final String body = '',
  final List<String> files = const [],
});

/// A conventional commit's type and scope, as a subject starts with them.
const _type = r'^[a-z]+(\([^)]*\))?';

/// Whether [commit] breaks what came before: `!` after its type, or a line of
/// its body starting `BREAKING CHANGE:`.
bool isBreaking(Commit commit) =>
    RegExp('$_type!:').hasMatch(commit.subject) ||
    RegExp('^BREAKING CHANGE:', multiLine: true).hasMatch(commit.body);

/// The part of [current] that [commits] raise: a breaking change the major
/// number from 1.0 on and the minor one before, a feature the minor number, a
/// fix or a speed-up the patch number; null when none of them is among them,
/// as other types (docs, test, chore, …) release nothing by themselves.
Bump? bumpFor(Version current, Iterable<Commit> commits) {
  if (commits.any(isBreaking)) {
    return current.major >= 1 ? Bump.major : Bump.minor;
  }
  if (commits.any(
    (commit) => RegExp(r'^feat(\([^)]*\))?:').hasMatch(commit.subject),
  )) {
    return Bump.minor;
  }
  if (commits.any(
    (commit) => RegExp(r'^(fix|perf)(\([^)]*\))?:').hasMatch(commit.subject),
  )) {
    return Bump.patch;
  }
  return null;
}
