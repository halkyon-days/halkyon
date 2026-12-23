import 'package:equatable/equatable.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/src/multipass.dart';

/// How a script of a scenario's ended.
enum ScriptOutcome() {
  /// With 0: set up, or solved.
  passed,

  /// With anything else.
  failed,

  /// Not within [ScenarioRunner.limit], and so stopped.
  timedOut,
}

/// How a script ended and the last of what it [said].
final class const ScriptRun(final ScriptOutcome outcome, final String said)
    with Equatable {
  @override
  List<Object?> get props => [outcome, said];
}

/// Runs a scenario's scripts in its VM (ADR 0082, D4, D8), as the user
/// `ubuntu`, in [workFolder], with the seed as `HALKYON_SEED`.
class ScenarioRunner(final Multipass _multipass) {
  /// The folder scenarios are set up in and the editor opens.
  static const workFolder = '/home/ubuntu/work';

  /// How long a script may run.
  static const limit = Duration(minutes: 10);

  static const _longest = 20000;

  /// Runs the script on its input, after [setUp]'s or [check]'s first steps.
  static final _runScript = [
    r'file=$(mktemp) && cat > "$file"',
    '&& cd $workFolder || exit 1;',
    'timeout --kill-after=10 ${limit.inSeconds}',
    r'bash -l "$file" </dev/null 2>&1;',
    r'code=$?; rm -f "$file";',
    r'exit "$code"',
  ].join(' ');

  /// Empties the work folder, what a script made as root too, but keeps the
  /// folder itself, which the editor has open, and runs [scenario]'s setup.
  Future<ScriptRun> setUp(String vm, LinkScenario scenario, int seed) =>
      _script(
        vm,
        scenario.setup,
        seed,
        first:
            'mkdir -p $workFolder && '
            'sudo find $workFolder -mindepth 1 -delete || exit 1; ',
      );

  /// Runs [scenario]'s check on what the learner made.
  Future<ScriptRun> check(String vm, LinkScenario scenario, int seed) =>
      _script(vm, scenario.check, seed, first: 'mkdir -p $workFolder; ');

  Future<ScriptRun> _script(
    String vm,
    String script,
    int seed, {
    required String first,
  }) async {
    // From a file, so that a command of the script reading its input doesn't
    // read the script's next lines; a login shell, whose PATH is the
    // terminal's.
    final result = await _multipass.exec(vm, [
      'env',
      'HALKYON_SEED=$seed',
      'bash',
      '-c',
      first + _runScript,
    ], input: script.replaceAll('\r\n', '\n'));
    final said = '${result.out}${result.err}'.trim();
    return ScriptRun(
      switch (result.exitCode) {
        0 => ScriptOutcome.passed,
        // what `timeout` says, of its own and of a process it had to kill
        124 || 137 => ScriptOutcome.timedOut,
        _ => ScriptOutcome.failed,
      },
      said.length > _longest
          ? '…${said.substring(said.length - _longest)}'
          : said,
    );
  }
}
