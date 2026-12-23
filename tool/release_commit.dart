// Says whether CI may pass a commit at once (exit 0, and `quick=true` in
// $GITHUB_OUTPUT where that is set) or must check it in full (exit 1): a
// release commit alone on top of main, which the release tool pushes to a
// branch before main so that main's ruleset finds its check passed (ADR 0086,
// D13; tool/src/release/release_push.dart says why that is enough).
//
// `dart tool/release_commit.dart <commit> [<main>]`, main being origin/main
// unless named. CI runs it before fetching any package, so it imports none.
import 'dart:io';

import 'src/release/log.dart';
import 'src/release/release_push.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.isEmpty || arguments.length > 2) {
    stderr.writeln('dart tool/release_commit.dart <commit> [<main>]');
    exit(2);
  }
  final [commit, ...rest] = arguments;
  final main = rest.firstOrNull ?? 'origin/main';
  final [found] = parseLog(
    await _git(['log', '-1', '--format=$logFormat', '--name-only', commit]),
  );
  final parents =
      (await _git(['rev-list', '--parents', '-n', '1', commit]))
          .trim()
          .split(' ')
          .length -
      1;
  final parentOnMain =
      parents == 1 &&
      (await Process.run('git', [
            'merge-base',
            '--is-ancestor',
            '$commit^',
            main,
          ])).exitCode ==
          0;
  final diff = await _git([
    'show',
    '--format=',
    '--unified=0',
    commit,
    '--',
    '*pubspec.yaml',
  ]);
  final problem = quickPassProblem(
    found,
    changedLines(diff),
    parents: parents,
    parentOnMain: parentOnMain,
  );
  if (problem != null) {
    stdout.writeln('▸ Checked in full: $problem');
    exit(1);
  }
  stdout.writeln(
    '▸ ${found.subject}, a release commit on top of $main: passed at once.',
  );
  if (Platform.environment['GITHUB_OUTPUT'] case final output?
      when output.isNotEmpty) {
    File(output).writeAsStringSync('quick=true\n', mode: FileMode.append);
  }
  exit(0);
}

Future<String> _git(List<String> arguments) async {
  final result = await Process.run('git', arguments);
  if (result.exitCode != 0) {
    stderr.writeln('git ${arguments.join(' ')}: ${result.stderr}');
    exit(1);
  }
  return '${result.stdout}';
}
