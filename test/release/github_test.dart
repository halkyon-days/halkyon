import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

import '../../tool/src/release/failure.dart';
import '../../tool/src/release/github.dart';

void main() {
  const repository = 'halkyon-days/halkyon';
  const commit = '0123456789abcdef0123456789abcdef01234567';

  group('the remote the release pushes to', () {
    test('is the one that is the repository on GitHub, by SSH or HTTPS', () {
      const remotes =
          'balthasar\tbalthasar:project-halkyon/halkyon (fetch)\n'
          'balthasar\tbalthasar:project-halkyon/halkyon (push)\n'
          'github\tgit@github.com:halkyon-days/halkyon.git (fetch)\n'
          'github\tgit@github.com:halkyon-days/halkyon.git (push)\n';
      expect(githubRemote(remotes, repository), 'github');
      expect(
        githubRemote(
          'origin\thttps://github.com/halkyon-days/halkyon (push)\n',
          repository,
        ),
        'origin',
      );
      expect(
        githubRemote(
          'origin\tssh://git@github.com/halkyon-days/halkyon.git (push)\n',
          repository,
        ),
        'origin',
      );
    });

    test('is none where no remote is that repository: not another owner, '
        "another repository, another host, or one it can't push to", () {
      for (final remotes in [
        '',
        'origin\tgit@github.com:someone-else/halkyon.git (push)\n',
        'origin\tgit@github.com:halkyon-days/halkyon-private.git (push)\n',
        'origin\tssh://git@code.halkyon.app/halkyon-days/halkyon.git (push)\n',
        'origin\tgit@github.com.example.org:halkyon-days/halkyon.git (push)\n',
        'origin\tgit@github.com:halkyon-days/halkyon.git (fetch)\n',
      ]) {
        expect(githubRemote(remotes, repository), isNull, reason: remotes);
      }
    });
  });

  test("GitHub's refusals are said by status and message", () {
    expect(
      githubRefusal(403, '{"message": "Resource not accessible by token"}'),
      'HTTP 403: Resource not accessible by token',
    );
    expect(githubRefusal(502, '<html>Bad Gateway</html>'), 'HTTP 502');
  });

  group("the release workflow's run", () {
    String runs(List<Map<String, Object?>> list) =>
        jsonEncode({'total_count': list.length, 'workflow_runs': list});
    Map<String, Object?> run(int id, String title, String created) => {
      'id': id,
      'display_title': title,
      'html_url': 'https://github.com/$repository/actions/runs/$id',
      'head_sha': commit,
      'created_at': created,
    };
    final title = releaseRunTitle('taygete', commit);

    test('is titled by the app and the commit, as the workflow names it', () {
      expect(title, 'Release build of taygete at $commit');
    });

    test('is the newest of that title started after the dispatch', () {
      final found = findRun(
        runs([
          run(3, title, '2026-12-23T20:05:00Z'),
          run(2, title, '2026-12-23T19:00:00Z'),
          run(1, releaseRunTitle('myrmex', commit), '2026-12-23T20:06:00Z'),
        ]),
        title,
        newerThan: 2,
      );
      expect(found?.id, 3);
      expect(found?.url, 'https://github.com/$repository/actions/runs/3');
      expect(
        findRun(
          runs([
            run(2, title, '2026-12-23T19:00:00Z'),
            run(4, title, '2026-12-23T21:00:00Z'),
          ]),
          title,
        )?.id,
        4,
        reason: 'the newest, however GitHub orders them',
      );
    });

    test("is none before it shows, nor another app's or an older one", () {
      expect(findRun(runs([]), title), isNull);
      expect(
        findRun(
          runs([
            run(2, title, '2026-12-23T19:00:00Z'),
            run(1, releaseRunTitle('myrmex', commit), '2026-12-23T20:06:00Z'),
          ]),
          title,
          newerThan: 2,
        ),
        isNull,
      );
      expect(findRun('not json', title), isNull);
    });
  });

  group("the builds' jobs", () {
    String jobs(Map<String, (String, String?)> states) => jsonEncode({
      'jobs': [
        for (final MapEntry(key: name, value: (status, conclusion))
            in states.entries)
          {'name': name, 'status': status, 'conclusion': conclusion},
      ],
    });

    test('are done once both builds succeeded, whatever the upload waits '
        'for', () {
      expect(
        jobsState(
          jobs({
            'build': ('completed', 'success'),
            'snap': ('completed', 'success'),
            'snap-store': ('waiting', null),
          }),
          ['build', 'snap'],
        ),
        isA<JobsDone>(),
      );
    });

    test('are running while either is, or not listed yet', () {
      expect(
        jobsState(
          jobs({
            'build': ('in_progress', null),
            'snap': ('completed', 'success'),
          }),
          ['build', 'snap'],
        ),
        isA<JobsRunning>(),
      );
      expect(
        jobsState(jobs({'build': ('completed', 'success')}), ['build', 'snap']),
        isA<JobsRunning>(),
      );
    });

    test('failed once either ended otherwise, named', () {
      final state = jobsState(
        jobs({
          'build': ('completed', 'success'),
          'snap': ('completed', 'cancelled'),
        }),
        ['build', 'snap'],
      );
      expect(state, isA<JobsFailed>());
      expect((state as JobsFailed).job, 'snap');
      expect(state.conclusion, 'cancelled');
    });
  });

  group("a commit's check", () {
    String checkRuns(List<(String, String, String?)> runs) => jsonEncode({
      'check_runs': [
        for (final (name, status, conclusion) in runs)
          {'name': name, 'status': status, 'conclusion': conclusion},
      ],
    });

    test('passed when a run of it succeeded', () {
      expect(
        checkState(checkRuns([('check', 'completed', 'success')]), 'check'),
        CheckState.passed,
      );
    });

    test('failed when its runs ended otherwise, pending while one runs or '
        'none is there yet', () {
      expect(
        checkState(checkRuns([('check', 'completed', 'failure')]), 'check'),
        CheckState.failed,
      );
      expect(
        checkState(checkRuns([('check', 'in_progress', null)]), 'check'),
        CheckState.pending,
      );
      expect(checkState(checkRuns([]), 'check'), CheckState.pending);
      expect(
        checkState(checkRuns([('other', 'completed', 'success')]), 'check'),
        CheckState.pending,
      );
    });
  });

  test("an artifact's download, by name, none where it expired", () {
    final json = jsonEncode({
      'artifacts': [
        {
          'name': 'release-taygete',
          'expired': false,
          'archive_download_url': 'https://api.github.com/a/1/zip',
        },
        {
          'name': 'snap-taygete',
          'expired': true,
          'archive_download_url': 'https://api.github.com/a/2/zip',
        },
      ],
    });
    expect(
      artifactDownload(json, 'release-taygete'),
      'https://api.github.com/a/1/zip',
    );
    expect(artifactDownload(json, 'snap-taygete'), isNull);
    expect(artifactDownload(json, 'release-myrmex'), isNull);
  });

  group('the API', () {
    test('takes a token only where it may push to the repository', () async {
      for (final (status, body) in [
        (401, '{"message": "Bad credentials"}'),
        (404, '{"message": "Not Found"}'),
        (200, '{"permissions": {"pull": true, "push": false}}'),
      ]) {
        final api = GitHubApi(
          repository,
          'token',
          client: MockClient((request) async => http.Response(body, status)),
        );
        await expectLater(
          api.checkAccess(),
          throwsA(isA<ReleaseFailure>()),
          reason: '$status $body',
        );
      }
      final api = GitHubApi(
        repository,
        'token',
        client: MockClient((request) async {
          expect(request.url.path, '/repos/$repository');
          expect(request.headers['Authorization'], 'Bearer token');
          return http.Response(
            '{"permissions": {"pull": true, "push": true}}',
            200,
          );
        }),
      );
      await api.checkAccess();
    });

    test(
      'starts the release workflow on main for the app and the commit',
      () async {
        late http.Request sent;
        final api = GitHubApi(
          repository,
          'token',
          client: MockClient((request) async {
            sent = request;
            return http.Response('', 204);
          }),
        );
        await api.dispatch(app: 'taygete', commit: commit);
        expect(sent.method, 'POST');
        expect(
          sent.url.path,
          '/repos/$repository/actions/workflows/release.yaml/dispatches',
        );
        expect(jsonDecode(sent.body), {
          'ref': 'main',
          'inputs': {'app': 'taygete', 'commit': commit, 'trial': false},
        });
      },
    );

    test("never sends the token on to the storage an artifact's download "
        'is redirected to', () async {
      final asked = <Uri, String?>{};
      final api = GitHubApi(
        repository,
        'token',
        client: MockClient((request) async {
          asked[request.url] = request.headers['Authorization'];
          if (request.url.host == 'api.github.com') {
            return http.Response(
              '',
              302,
              headers: {'location': 'https://storage.example.net/zip?sig=1'},
            );
          }
          return http.Response('the zip', 200);
        }),
      );
      final file = File(
        '${Directory.systemTemp.createTempSync('halkyon-github').path}/a.zip',
      );
      addTearDown(() => file.parent.deleteSync(recursive: true));
      await api.download('https://api.github.com/a/1/zip', file);
      expect(file.readAsStringSync(), 'the zip');
      expect(asked, {
        Uri.parse('https://api.github.com/a/1/zip'): 'Bearer token',
        Uri.parse('https://storage.example.net/zip?sig=1'): null,
      });
    });

    test('a release of a tag is there unless GitHub says it is not', () async {
      for (final (status, expected) in [(404, false), (200, true)]) {
        final api = GitHubApi(
          repository,
          'token',
          client: MockClient((request) async {
            expect(request.url.path, '/repos/$repository/releases/tags/t-v1');
            return http.Response('{}', status);
          }),
        );
        expect(await api.hasRelease('t-v1'), expected);
      }
    });
  });
}
