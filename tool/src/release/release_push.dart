/// Whether a push to main brings release commits alone, which the pre-push
/// hook then lets through without the checks (tool/check.dart): a release
/// commit changes an app's version and adds its texts of what's new, nothing
/// the checks look at, as the release tool already holds when it asks CI
/// about the newest commit that isn't one (decided 3 Nov 2026, so that
/// releases in a row don't run the checks once each).
library;

import 'dart:convert';

import 'version.dart';

final _subject = RegExp(r'^chore\(release\): [a-z]+-v\d+\.\d+\.\d+$');
final _file = RegExp(
  '^apps/[a-z]+/halkyone_[a-z]+_flutter/'
  r'(pubspec\.yaml|assets/whats_new/\d+\.\d+\.\d+\.[a-z]{2}\.txt)$',
);
final _versionLine = RegExp(r'^[+-]version: \d+\.\d+\.\d+\+\d+$');

/// Why [commit] isn't a release commit, or null when it is one: its subject
/// the release tool's, its files an app's pubspec and texts of what's new
/// alone, and [pubspecLines], the lines its pubspecs' diff adds and removes
/// (`+…`, `-…`), the version's alone.
String? releaseCommitProblem(Commit commit, List<String> pubspecLines) {
  if (!_subject.hasMatch(commit.subject)) {
    return "${commit.subject}: not the release tool's subject.";
  }
  if (commit.files.isEmpty) {
    return '${commit.subject}: changes no file.';
  }
  for (final file in commit.files) {
    if (!_file.hasMatch(file)) {
      return '${commit.subject}: changes $file.';
    }
  }
  for (final line in pubspecLines) {
    if (!_versionLine.hasMatch(line)) {
      return '${commit.subject}: changes a pubspec beyond its version: $line';
    }
  }
  return null;
}

/// Whether [commits], each with its pubspecs' changed lines, are some, and
/// every one of them a release commit.
bool onlyReleaseCommits(List<(Commit, List<String>)> commits) =>
    commits.isNotEmpty &&
    commits.every((entry) => releaseCommitProblem(entry.$1, entry.$2) == null);

/// The lines [diff] adds and removes (`+…`, `-…`), as `git show --unified=0`
/// writes it, without its files' headers (`+++`, `---`).
List<String> changedLines(String diff) => [
  for (final line in const LineSplitter().convert(diff))
    if ((line.startsWith('+') || line.startsWith('-')) &&
        !line.startsWith('+++') &&
        !line.startsWith('---'))
      line,
];

/// Why CI checks [commit] in full, or null when it passes it at once (ADR
/// 0086, D13): a release commit ([releaseCommitProblem]) whose one parent
/// ([parents]) is on main already ([parentOnMain]), so that what it builds on
/// passed the checks before main took it, as main's ruleset holds. The release
/// tool pushes such a commit to a branch, waits for this, then pushes it to
/// main, rather than waiting an hour for checks of what they checked already.
String? quickPassProblem(
  Commit commit,
  List<String> pubspecLines, {
  required int parents,
  required bool parentOnMain,
}) {
  if (parents != 1) {
    return '${commit.subject}: has $parents parents, not one.';
  }
  if (releaseCommitProblem(commit, pubspecLines) case final problem?) {
    return problem;
  }
  if (!parentOnMain) {
    return "${commit.subject}: its parent isn't on main.";
  }
  return null;
}
