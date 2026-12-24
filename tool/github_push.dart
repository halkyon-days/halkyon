// Says whether a push goes to GitHub (exit 0) or elsewhere (exit 1), for
// tool/pre-push, which then leaves the checks to GitHub's CI
// (tool/src/github_push.dart says why). Takes what git hands a pre-push hook:
// the remote's name and its URL.
import 'dart:io';

import 'src/github_push.dart';

void main(List<String> arguments) {
  if (arguments.length > 1 && checkedOnGitHub(arguments[1])) {
    stdout.writeln(
      "▸ A push to GitHub: its CI runs the checks, and main's ruleset waits "
      'for them.',
    );
    exit(0);
  }
  exit(1);
}
