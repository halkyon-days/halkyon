# Halkyon

Halkyon is for creating, sharing and collaborating on study material. It schedules
flashcards with [FSRS](https://github.com/open-spaced-repetition) to strengthen
retention, and organises study material together with the external references it draws
on. It is offline-first: everything works on the device, without a connection. And the
whole stack is transparent: the app, the server and everything needed to host an
instance are published, so anyone can see how an instance works and run their own.

- **Offline first.** Each device keeps its own database and syncs in the background
  (`serverpod_offline_sync`). Edits made on two devices while offline are never lost:
  card content is stored as append-only revisions, and a side changed differently on two
  devices is shown as a conflict until the person picks a version
  (ADR 0001, ADR 0003).
- **Every account has a way in**: an email address with a password and an
  authenticator, the password never leaving the device, or a passkey
  (ADR 0017,
  ADR 0055,
  ADR 0084, D15).
- **Private studysets are end-to-end encrypted.** A private studyset's content is sealed
  on the device with the account's keys; what isn't private, and what is published, the
  operator of the instance can read, as on Mastodon
  (ADR 0019,
  ADR 0002).

Targets: Linux, Windows, macOS, Android, iOS and the browser (Halkyon's
ADR 0046).

## Packages

Halkyon lives in `apps/halkyon/` of the Halkyon repository, one workspace with Halkyon's
other apps and the packages they share ([the repository's README](../../README.md)).

| Package | What it is | Licence |
|---|---|---|
| `halkyone_halkyon_server` | The [Serverpod](https://serverpod.dev) server: endpoints, models, migrations | SSPL-1.0 |
| `halkyone_halkyon_client` | The client, generated from the server's models | AGPL-3.0-or-later |
| `halkyone_halkyon_flutter` | The app (`one.halky.halkyon`) | AGPL-3.0-or-later |
| `halkyone_halkyon_core` | Halkyon's content in pure Dart, shared by the app and the agent | AGPL-3.0-or-later |
| `halkyone_halkyon_agent` | Halkyon's agent, which reads and suggests through MCP | AGPL-3.0-or-later |
| `halkyone_halkyon_companion` | The reading companion, an extension for Chrome and Firefox | AGPL-3.0-or-later |
| `halkyone_halkyon_curator` | Turns dictionary sources into the files the server loads | AGPL-3.0-or-later |

It builds on the shared packages in `packages/`: `halkyone_base` (sign-in, accounts, the
instance's basics; a Serverpod module), `halkyone_app` (instances, sign-in, sync),
`halkyone_editor` (rich text) and `halkyone_ui` (the look).

## Setting up

- **Flutter v3.47.8**, the version CI uses (`FLUTTER_VERSION` in
  `.github/workflows/ci.yaml`). Set up each platform you build for with Flutter's own
  guides: [Linux](https://docs.flutter.dev/platform-integration/linux/setup),
  [Windows](https://docs.flutter.dev/platform-integration/windows/setup),
  [Android](https://docs.flutter.dev/platform-integration/android/setup),
  [macOS](https://docs.flutter.dev/platform-integration/macos/setup),
  [iOS](https://docs.flutter.dev/platform-integration/ios/setup).
- **A C compiler and `make`**: building compiles libsodium.
- **The Serverpod CLI v4.2.0**: `dart install serverpod_cli@4.2.0`. Pass `--no-analytics`
  to every call; otherwise it reports the commands run to Serverpod.
- **Linux**, on top of Flutter's packages, the libraries of three plugins: libsecret
  (keeps the session), GStreamer (plays sounds) and libmpv (plays videos from Jellyfin;
  the app doesn't start without it). On Debian or Ubuntu, Flutter's and these together:

  ```sh
  sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libstdc++-12-dev \
    libsecret-1-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libmpv-dev
  ```

- **Windows** needs Developer Mode (Settings › System › For developers): building makes
  symbolic links, as Flutter links each plugin's native code into the build and the PDF
  engine's build does too, and Windows lets ordinary users make them only in Developer
  Mode.
- **No Docker** for development: `serverpod start` and the server's tests run an embedded
  PostgreSQL. Docker Compose is only for running an instance (below).
- **For Halkyon's scripts in `apps/halkyon/tool/`**, run from `apps/halkyon`: Python 3; for
  the apps' icons (the repository's `tool/app_icons.py`, run from the root) also Pillow,
  PyGObject with librsvg and pycairo (`python3-pil`, `python3-gi`, `gir1.2-rsvg-2.0`,
  `python3-cairo`); for releases what [Releases](#releases) lists.

The rich-text editor comes from our fork of AppFlowy Editor
([halkyon-days/appflowy-editor](https://code.halkyon.app/halkyon-days/appflowy-editor)),
which `flutter pub get` fetches by itself.

## Running it locally

The server's secrets live in `apps/halkyon/halkyone_halkyon_server/config/passwords.yaml`,
which is never committed. In a fresh clone, create it with a `development` and a `test`
section, each holding `database`, `serverSideSessionKeyHashPepper` and `serviceSecret`
(for example from `openssl rand -base64 32`).

Then start the server, its embedded database and the app:

```sh
cd apps/halkyon/halkyone_halkyon_server
serverpod --no-analytics start
```

`serverpod start` applies pending migrations and reloads on changes. The app talks to the
server named by `--dart-define=SERVER_URL=…`, or else to the one in
`apps/halkyon/halkyone_halkyon_flutter/assets/config.json` (`http://localhost:8080`). Without
`--no-analytics`, the Serverpod CLI reports usage to Serverpod.

## Tests

From the repository's root,

```sh
dart run tool/check.dart
```

runs the format check, the analyzer with the strict lints of `leancode_lint` and every
package's tests, Halkyon's server's (against an embedded PostgreSQL, no Docker needed), its
curator's and its app's among them; `dart run melos run test:flutter
--scope=halkyone_halkyon_flutter` runs the app's alone. To run the checks before every push:
`ln -s ../../tool/pre-push .git/hooks/pre-push`. CI runs them on every push too
(`.github/workflows/ci.yaml`).

The sync tests need a running server (`serverpod start`); run them in
`apps/halkyon/halkyone_halkyon_flutter` with `flutter test -t requires-server`.

## Running an instance

`instance/`, at the repository's root, is the kit anyone runs an instance with, on the
released images: Halkyon's server, PostgreSQL, the dictionaries, Caddy (HTTPS) and the
sidecars chosen. Every release packs it; [its README](../../instance/README.md)
says how to set it up, update it and back it up. The licences require offering the source
of what the instance runs to the people who use it.

halkyon.li runs the kit too (for now a release from before Serverpod's return: ADR 0084,
D11), updated by its `./update.sh`, and backs up every hour,
off-site and encrypted, through the kit's `backup.sh`.

## Releases

Releases are published on [GitHub](https://github.com/halkyon-days/halkyon/releases),
with the APK and the snap, and the APK also in the project's F-Droid repository
(`https://halkyon.app/fdroid/repo?fingerprint=E8082788756F6B7E682AA22FCEAD24B53E2A8B0912AD66D65E8C2D4F07BB94B0`,
added in the F-Droid app as a repository). The Snap Store (`halkyon`) follows.
Their builds offer halkyon.li, the project's instance, at first start; people
may choose another there, and keep accounts on several.

- **Checking a download:** `SHA256SUMS` lists the checksum of every file, signed with the
  maintainer's GPG key (`SHA256SUMS.asc`). The APK is signed with the app's key, whose
  certificate has the SHA-256
  `27:E2:43:FC:BD:C8:26:FF:98:AB:7D:BB:10:43:6C:98:C3:BE:A2:4B:2A:01:5E:94:E4:CF:C7:D1:FC:2A:00:6C`
  (`apksigner verify --print-certs` shows it).
- **Versions** follow [semantic versioning](https://semver.org): `version` in
  `apps/halkyon/halkyone_halkyon_flutter/pubspec.yaml`, `<major>.<minor>.<patch>+<build>`.
  Since the last release, a commit typed `feat` raises the minor number, `fix` or `perf` the patch
  number, and a breaking one (`feat!:` or a `BREAKING CHANGE:` line) the major number from
  1.0 on, the minor one before; other commits release nothing by themselves. Every
  release raises the build number: Android only installs a higher one over an older, and
  the server tells apps below the build it supports to update.
- **Making one** is for maintainers, on their own machine and never in CI, from the
  repository's root: `dart run tool/release.dart halkyon`, or with `minor` (or `major`,
  `patch`) after `halkyon` to choose; `--dry-run` shows what it would do and changes
  nothing. It is the apps' shared release tool (ADR 0015),
  configured in `apps/halkyon/release.dart`. It needs `main` clean, pushed and passed in CI, the app's key, the
  F-Droid repository's key and a GitHub token; its header says more. Tags are
  `halkyon-vX.Y.Z` (`v…` and `learn-v…` before), and only commits touching Halkyon count for its version. It shows the version and its commits and asks
  first, then writes the version into the pubspec in a signed release commit with a
  signed tag, pushes the commit to `main`, and has GitHub's release workflow
  (`.github/workflows/release.yaml`) build the APK without a key, the web app, the images and
  the snap (`apps/halkyon/snap/snapcraft.yaml`; its icon comes from the repository's
  `tool/app_icons.py`). It checks each file's attestation, signs the APK with the app's key
  and the checksums with GPG, pushes the tag, and publishes on GitHub and in the F-Droid
  repository; the snap goes to the Snap Store's edge channel once the maintainer approves
  the workflow's upload. On the laptop it uses gh, the Android SDK's build tools, a JDK
  (keytool), GnuPG, curl, jq, unzip, rsync and fdroidserver. Release builds made without
  the app's key are signed with the debug key (or with none, in the release workflow) and
  can't update a released app.
- **The F-Droid repository** is kept by `tool/fdroid_repo.sh` (fdroidserver v2.4.5,
  e.g. `pipx install fdroidserver==2.4.5`); its settings and the app's listing are in
  `tool/release/fdroid/`.

## More

- [`AGENTS.md`](AGENTS.md): how Halkyon's code is organised and the rules it follows; the
  [repository's](../../AGENTS.md) for what holds for every app.
- [`CONTRIBUTING.md`](../../CONTRIBUTING.md): licences of contributions and the sign-off.
- [`LICENSE.md`](../../LICENSE.md): which licence covers what.
