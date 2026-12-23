// GitHub's release workflow (ADR 0086, D12, D14): what it may do, held here
// since a mistake in it shows only once a release runs.
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/src/release/apps.dart';

void main() {
  final workflow = loadYaml(
    File('.github/workflows/release.yaml').readAsStringSync(),
  ) as Map<dynamic, dynamic>;
  final jobs = workflow['jobs'] as Map<dynamic, dynamic>;
  Map<dynamic, dynamic> job(String name) => jobs[name] as Map<dynamic, dynamic>;
  List<Map<dynamic, dynamic>> steps(String name) =>
      (job(name)['steps'] as List).cast<Map<dynamic, dynamic>>();
  Map<dynamic, dynamic> step(String jobName, String name) =>
      steps(jobName).singleWhere((step) => step['name'] == name);

  test('it starts only by hand or by the release tool, for a released app '
      'and a commit: no push and no pull request starts it', () {
    final on = workflow[true] ?? workflow['on'];
    expect((on as Map).keys, ['workflow_dispatch']);
    final inputs = (on['workflow_dispatch'] as Map)['inputs'] as Map;
    expect(inputs.keys.toSet(), {'app', 'commit', 'trial'});
    expect(
      ((inputs['app'] as Map)['options'] as List).toSet(),
      releasedApps.keys.toSet(),
    );
    expect(
      workflow['run-name'],
      r'Release build of ${{ inputs.app }} at ${{ inputs.commit }}',
      reason: 'the release tool finds its run by this title',
    );
  });

  test('it builds three jobs, the Store upload last, after both builds', () {
    expect(jobs.keys.toSet(), {'build', 'snap', 'snap-store'});
    expect(job('snap-store')['needs'], ['build', 'snap']);
  });

  test(
    'no job may more than it needs: the workflow none, the build the '
    'registry and attestations, the snap attestations, the upload nothing',
    () {
      expect(workflow['permissions'], <dynamic, dynamic>{});
      expect(job('build')['permissions'], {
        'contents': 'read',
        'packages': 'write',
        'id-token': 'write',
        'attestations': 'write',
      });
      expect(job('snap')['permissions'], {
        'contents': 'read',
        'id-token': 'write',
        'attestations': 'write',
      });
      expect(job('snap-store')['permissions'], <dynamic, dynamic>{});
    },
  );

  test("the Snap Store's credential reaches the upload alone, which waits "
      "for the developer's approval in its environment, and never a trial "
      '(ADR 0086, D7)', () {
    final text = File('.github/workflows/release.yaml').readAsStringSync();
    expect(
      RegExp(r'secrets\.SNAPCRAFT_STORE_CREDENTIALS').allMatches(text),
      hasLength(1),
    );
    expect(job('snap-store')['environment'], 'snap-store');
    expect(
      '${step('snap-store', 'Upload')['env']}',
      contains(r'${{ secrets.SNAPCRAFT_STORE_CREDENTIALS }}'),
    );
    expect(job('snap-store')['if'], contains('!inputs.trial'));
    for (final name in ['build', 'snap']) {
      expect('${job(name)}', isNot(contains('SNAPCRAFT_STORE_CREDENTIALS')));
    }
  });

  test('the inputs reach the scripts through the environment, never written '
      'into them, so no input becomes a command', () {
    for (final name in jobs.keys) {
      for (final step in steps('$name')) {
        if (step['run'] case final String script) {
          expect(script, isNot(contains(r'${{')), reason: '${step['name']}');
        }
      }
    }
  });

  test('every action is pinned by its commit', () {
    for (final name in jobs.keys) {
      for (final step in steps('$name')) {
        if (step['uses'] case final String uses) {
          expect(uses, matches(RegExp(r'^actions/[a-z-]+@[0-9a-f]{40}$')));
        }
      }
    }
  });

  test('both builds check out the commit asked for, keep no credential, and '
      'refuse a commit main has not taken', () {
    for (final name in ['build', 'snap']) {
      final checkout = steps(name).first;
      expect(checkout['with'], {
        'ref': r'${{ inputs.commit }}',
        'fetch-depth': 0,
        'persist-credentials': false,
      });
      final onMain = step(name, 'On main');
      expect(onMain['run'], contains('git merge-base --is-ancestor HEAD'));
      expect(onMain['run'], contains(r'"$(git rev-parse HEAD)" = "$COMMIT"'));
    }
  });

  test('the build pushes no image in a trial, and attests and keeps '
      'everything it made', () {
    final build = step('build', 'Build')['run'] as String;
    expect(build, contains('dart run tool/release_build.dart'));
    expect(build, contains('--no-push'));
    expect(step('build', 'Registry login')['if'], '!inputs.trial');
    for (final (name, folder) in [('build', 'release'), ('snap', 'snap')]) {
      expect(
        (step(name, 'Attest')['with'] as Map)['subject-path'],
        '\${{ runner.temp }}/$folder/*',
      );
      final keep = step(name, 'Keep')['with'] as Map;
      expect(keep['path'], '\${{ runner.temp }}/$folder/');
    }
  });

  test('its Flutter is the one CI pins', () {
    String pinned(String file) => RegExp(
      r'^\s*FLUTTER_VERSION:\s*(\S+)',
      multiLine: true,
    ).firstMatch(File(file).readAsStringSync())![1]!;
    expect(
      pinned('.github/workflows/release.yaml'),
      pinned('.github/workflows/ci.yaml'),
    );
  });
}
