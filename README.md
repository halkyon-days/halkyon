# Halkyon Days

Halkyon Days' apps and the packages they share, in one repository. Each app is a Flutter app
for Linux, Windows, macOS, Android and iOS with a [Serverpod](https://serverpod.dev)
server of its own, offline-first, and anyone may run an instance of it: the apps, the
servers and everything needed to host an instance are published.

| App | What it is | Where |
|---|---|---|
| Halkyon | Creating, sharing and studying study material, flashcards scheduled with FSRS | [`apps/halkyon/`](apps/halkyon/README.md), at halkyon.li |
| Myrmex | Tasks and projects, with reminders by time and by place | [`apps/myrmex/`](apps/myrmex/), at myrmex.li |
| Taygete | Running, cycling and rowing (ADR 0030) | [`apps/taygete/`](apps/taygete/) |
| Enhydra | Meditation (ADR 0038) | [`apps/enhydra/`](apps/enhydra/) |

## Layout

- `apps/<app>/`: each app's server, generated client and Flutter app, Halkyon's curator,
  core, agent and reading companion beside them.
- `packages/`: what the apps share, taken by path:
  [`halkyone_ui`](packages/halkyone_ui/README.md) (the look: theme, bundled Noto Sans,
  layout, shared widgets), [`halkyone_app`](packages/halkyone_app/README.md) (instances,
  signing in, each person's data and its sync),
  [`halkyone_base`](packages/halkyone_base_server/README.md) (what every server has, as a
  Serverpod module with its generated client `halkyone_base_client`: signing in, the
  account and its deletion, the pruning, the instance's basics),
  [`halkyone_editor`](packages/halkyone_editor/README.md) (rich text: the editor, its view
  and the document they keep),
  [`halkyone_core`](packages/halkyone_core/README.md) (low-level primitives) and
  [`halkyone_interop`](packages/halkyone_interop/README.md) (contracts between apps).
- `instance/`: the kit that runs an instance on the released images (Docker Compose:
  Caddy, the servers, PostgreSQL).
- `tool/`: the checks, the pre-push hook and the release scripts.

The code names its design decisions by number (ADR 0084 and the like). Their records are
kept privately by the developer.

One pub workspace holds every package: one `pubspec.lock`, one version of each dependency.
[Melos](https://melos.invertase.dev) runs scripts across them.

## Getting started

- **Flutter v3.47.8**, the version CI uses (`FLUTTER_VERSION` in
  `.github/workflows/ci.yaml`), with each platform you build for set up by Flutter's own
  guides; what an app needs beyond that is in its README.
- **The Serverpod CLI v4.2.0**: `dart install serverpod_cli@4.2.0`. Pass
  `--no-analytics` to every call; otherwise it reports the commands run to Serverpod.
- **A C++ compiler**, for `flutter test` too: a dependency of Halkyon's compiles MeCab as
  it builds.
- **A C compiler and `make`**: libsodium is compiled as the apps and their tests build.

```sh
flutter pub get                               # every package of the workspace
dart run melos list                           # the packages
ln -s ../../tool/pre-push .git/hooks/pre-push # the checks before a push, but to GitHub
dart run tool/check.dart                      # format, analysis, every package's tests
```

`dart run tool/check.dart --changed-since=origin/main` tests only what changed since
`main` and what depends on it; `dart run melos run test:flutter --scope=<package>` one
package's Flutter tests. Each server's tests start an embedded PostgreSQL (no Docker) and
need test passwords in the server's git-ignored `config/passwords.yaml` (the module's
README and each app's say which). How the code is organised and the rules it follows are
in [`AGENTS.md`](AGENTS.md) and each app's own.

## Licences

The servers and the server module are under the Server Side Public License 1.0, the apps,
the client packages and the other shared packages under the GNU Affero General Public
License 3.0 or later. [`LICENSE.md`](LICENSE.md) says
which covers what, [`CONTRIBUTING.md`](CONTRIBUTING.md) how to contribute.
