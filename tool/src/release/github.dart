/// GitHub as a release uses it (ADR 0086, D12, D15): its API, with a token
/// that leaves this process only for `gh attestation verify`, through its
/// environment, and what the release reads of its answers.
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'failure.dart';

/// The workflow building a release (`.github/workflows/release.yaml`).
const releaseWorkflow = 'release.yaml';

/// The jobs of [releaseWorkflow] a release waits for; the Snap Store's upload
/// waits for the developer's approval, after the release.
const releaseBuildJobs = ['build', 'snap'];

/// The check main's ruleset asks of every commit (CI's job).
const ciCheck = 'check';

/// What GitHub answered a request it refused: the HTTP [status] and, where
/// its [body] holds one, its message.
String githubRefusal(int status, String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    decoded = null;
  }
  final message = decoded is Map<String, Object?> ? decoded['message'] : null;
  return message is String && message.trim().isNotEmpty
      ? 'HTTP $status: ${message.trim()}'
      : 'HTTP $status';
}

/// The name of the remote in [remotes] (`git remote -v`) that pushes to
/// [repository] on GitHub, by SSH or HTTPS; null where none does.
String? githubRemote(String remotes, String repository) {
  final escaped = RegExp.escape(repository);
  final url = RegExp(
    r'^(?:git@github\.com:|ssh://git@github\.com/|https://github\.com/)'
    '$escaped'
    r'(?:\.git)?$',
  );
  for (final line in const LineSplitter().convert(remotes)) {
    final fields = line.trim().split(RegExp(r'\s+'));
    if (fields.length == 3 &&
        fields[2] == '(push)' &&
        url.hasMatch(fields[1])) {
      return fields[0];
    }
  }
  return null;
}

/// The title [releaseWorkflow] gives its run of [app] at [commit]
/// (`run-name`), by which the release finds the run it started.
String releaseRunTitle(String app, String commit) =>
    'Release build of $app at $commit';

/// From [runsJson] (a workflow's runs, as GitHub lists them), the newest run
/// titled [title], newer than the run [newerThan] where given (GitHub's run
/// ids grow); null where none is.
({int id, String url})? findRun(
  String runsJson,
  String title, {
  int newerThan = 0,
}) {
  final runs = switch (_decode(runsJson)) {
    {'workflow_runs': final List<Object?> runs} => runs,
    _ => const <Object?>[],
  };
  ({int id, String url})? newest;
  for (final run in runs) {
    if (run
        case {
          'id': final int id,
          'display_title': final String runTitle,
          'html_url': final String url,
        }
        when runTitle == title &&
            id > newerThan &&
            (newest == null || id > newest.id)) {
      newest = (id: id, url: url);
    }
  }
  return newest;
}

/// Where a run's jobs are.
sealed class const JobsState();

/// Every job waited for succeeded.
final class const JobsDone() extends JobsState;

/// A job waited for runs, or isn't listed yet.
final class const JobsRunning() extends JobsState;

/// The [job] ended otherwise than in success: its [conclusion].
final class const JobsFailed(final String job, final String conclusion)
    extends JobsState;

/// What [jobsJson] (a run's jobs, as GitHub lists them) says of the jobs
/// named [names].
JobsState jobsState(String jobsJson, List<String> names) {
  final jobs = switch (_decode(jobsJson)) {
    {'jobs': final List<Object?> jobs} => jobs,
    _ => const <Object?>[],
  };
  var running = false;
  for (final name in names) {
    final job = jobs.whereType<Map<String, Object?>>().where(
      (job) => job['name'] == name,
    );
    if (job.isEmpty) {
      running = true;
      continue;
    }
    final {'status': status, 'conclusion': conclusion} = job.first;
    if (status != 'completed') {
      running = true;
    } else if (conclusion != 'success') {
      return JobsFailed(name, '$conclusion');
    }
  }
  return running ? const JobsRunning() : const JobsDone();
}

/// Where a commit's check is.
enum CheckState() {
  passed,
  failed,
  pending,
}

/// What [checkRunsJson] (a commit's check runs, as GitHub lists them) says of
/// the check named [name]: passed once a run of it succeeded, failed once
/// every run of it ended otherwise, pending before.
CheckState checkState(String checkRunsJson, String name) {
  final runs = switch (_decode(checkRunsJson)) {
    {'check_runs': final List<Object?> runs} =>
      runs.whereType<Map<String, Object?>>().where(
        (run) => run['name'] == name,
      ),
    _ => const <Map<String, Object?>>[],
  };
  if (runs.any((run) => run['conclusion'] == 'success')) {
    return CheckState.passed;
  }
  if (runs.isNotEmpty && runs.every((run) => run['status'] == 'completed')) {
    return CheckState.failed;
  }
  return CheckState.pending;
}

/// The download address of the artifact named [name] in [artifactsJson] (a
/// run's artifacts, as GitHub lists them); null where there is none, or it
/// expired.
String? artifactDownload(String artifactsJson, String name) {
  final artifacts = switch (_decode(artifactsJson)) {
    {'artifacts': final List<Object?> artifacts} => artifacts,
    _ => const <Object?>[],
  };
  for (final artifact in artifacts) {
    if (artifact
        case {
          'name': final String artifactName,
          'expired': false,
          'archive_download_url': final String url,
        }
        when artifactName == name) {
      return url;
    }
  }
  return null;
}

Object? _decode(String json) {
  try {
    return jsonDecode(json);
  } on FormatException {
    return null;
  }
}

/// GitHub's API for [repository], with a fine-grained token ([_token]:
/// Contents and Actions, read and write, for the repository alone; ADR 0086,
/// D15) that this sends to api.github.com and uploads.github.com alone.
final class GitHubApi(
  final String repository,
  final String _token, {
  http.Client? client,
}) {
  final http.Client _client = client ?? http.Client();

  Uri _api(String path, [Map<String, String>? query]) =>
      Uri.https('api.github.com', '/repos/$repository$path', query);

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $_token',
    'Accept': 'application/vnd.github+json',
    'X-GitHub-Api-Version': '2022-11-28',
  };

  /// What [response] says, or a failure saying what [what] was refused.
  String _body(http.Response response, String what, {int expected = 200}) {
    if (response.statusCode != expected) {
      throw ReleaseFailure(
        'GitHub refused $what '
        '(${githubRefusal(response.statusCode, response.body)}).',
      );
    }
    return response.body;
  }

  /// Fails unless the token may push to [repository].
  Future<void> checkAccess() async {
    final response = await _client.get(_api(''), headers: _headers);
    final push = switch (_decode(response.body)) {
      {'permissions': {'push': final bool push}} => push,
      _ => false,
    };
    if (response.statusCode != 200 || !push) {
      throw ReleaseFailure(
        "GitHub doesn't let the token write to $repository "
        '(${githubRefusal(response.statusCode, response.body)}). It needs '
        'Contents and Actions, read and write, for this repository.',
      );
    }
  }

  /// Whether a release of [tag] exists already.
  Future<bool> hasRelease(String tag) async {
    final response = await _client.get(
      _api('/releases/tags/$tag'),
      headers: _headers,
    );
    return response.statusCode != 404;
  }

  /// Where [commit]'s [ciCheck] is.
  Future<CheckState> ciState(String commit) async => checkState(
    _body(
      await _client.get(
        _api('/commits/$commit/check-runs', {'check_name': ciCheck}),
        headers: _headers,
      ),
      'the check runs of $commit',
    ),
    ciCheck,
  );

  /// Starts [releaseWorkflow] on main for [app]'s release [commit].
  Future<void> dispatch({required String app, required String commit}) async {
    _body(
      await _client.post(
        _api('/actions/workflows/$releaseWorkflow/dispatches'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'ref': 'main',
          'inputs': {'app': app, 'commit': commit, 'trial': false},
        }),
      ),
      'to start the release workflow',
      expected: 204,
    );
  }

  /// [releaseWorkflow]'s runs started by hand at [commit], as GitHub lists
  /// them ([findRun] reads them).
  Future<String> runs(String commit) async => _body(
    await _client.get(
      _api('/actions/workflows/$releaseWorkflow/runs', {
        'event': 'workflow_dispatch',
        'head_sha': commit,
        'per_page': '30',
      }),
      headers: _headers,
    ),
    "the release workflow's runs",
  );

  /// Run [run]'s jobs, as GitHub lists them ([jobsState] reads them).
  Future<String> jobs(int run) async => _body(
    await _client.get(_api('/actions/runs/$run/jobs'), headers: _headers),
    "run $run's jobs",
  );

  /// Run [run]'s artifacts, as GitHub lists them ([artifactDownload] reads
  /// them).
  Future<String> artifacts(int run) async => _body(
    await _client.get(_api('/actions/runs/$run/artifacts'), headers: _headers),
    "run $run's artifacts",
  );

  /// Downloads [url], an artifact's, into [file]. GitHub answers with a
  /// redirect to its storage, which is asked without the token.
  Future<void> download(String url, File file) async {
    final request = http.Request('GET', Uri.parse(url))
      ..followRedirects = false
      ..headers.addAll(_headers);
    var response = await _client.send(request);
    if (response.isRedirect ||
        {301, 302, 303, 307, 308}.contains(response.statusCode)) {
      final location = response.headers['location'];
      await response.stream.drain<void>();
      if (location == null) {
        throw ReleaseFailure('GitHub redirected $url nowhere.');
      }
      response = await _client.send(http.Request('GET', Uri.parse(location)));
    }
    if (response.statusCode != 200) {
      throw ReleaseFailure(
        "Couldn't download $url (HTTP ${response.statusCode}).",
      );
    }
    await response.stream.pipe(file.openWrite());
  }

  /// Makes the release of [tag], published, and returns its id.
  Future<int> createRelease({
    required String tag,
    required String name,
    required String body,
  }) async {
    final json = _decode(
      _body(
        await _client.post(
          _api('/releases'),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode({'tag_name': tag, 'name': name, 'body': body}),
        ),
        'to make the release of $tag',
        expected: 201,
      ),
    );
    if (json case {'id': final int id}) {
      return id;
    }
    throw ReleaseFailure('GitHub made the release of $tag, but named no id.');
  }

  /// Attaches the file at [path] to [release] as [name].
  Future<void> upload(int release, String path, String name) async {
    final file = File(path);
    final request =
        http.StreamedRequest(
            'POST',
            Uri.https(
              'uploads.github.com',
              '/repos/$repository/releases/$release/assets',
              {'name': name},
            ),
          )
          ..headers.addAll({
            ..._headers,
            'Content-Type': 'application/octet-stream',
          })
          ..contentLength = file.lengthSync();
    final sent = _client.send(request);
    await request.sink.addStream(file.openRead());
    await request.sink.close();
    final response = await sent;
    if (response.statusCode != 201) {
      throw ReleaseFailure(
        "GitHub didn't take $name (${githubRefusal(response.statusCode, await response.stream.bytesToString())}).",
      );
    }
  }

  void close() => _client.close();
}
