/// Whether a push goes to GitHub, for the pre-push hook (tool/pre-push), which
/// then leaves the checks to GitHub's CI (decided 24 Dec 2026): git connects to
/// the remote before it runs the hook, and GitHub closed the connection while
/// tool/check.dart ran, so the push sent nothing after the checks passed. CI
/// runs them on every push and pull request, and main's ruleset takes no commit
/// before they pass there.
library;

final _gitHub = RegExp(
  // scp-like (`[user@]github.com:owner/repo`) or a URL (`ssh://`, `https://`),
  // ssh.github.com being GitHub's SSH over port 443.
  r'^(?:(?:ssh|https)://(?:[^@/]+@)?(?:ssh\.)?github\.com(?::\d+)?/'
  r'|(?:[^@/:]+@)?github\.com:)',
);

/// Whether [url], a remote's URL as git hands it to a pre-push hook, is
/// GitHub's.
bool checkedOnGitHub(String url) => _gitHub.hasMatch(url);
