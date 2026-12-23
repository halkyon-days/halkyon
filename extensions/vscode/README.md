# halkyone_vscode

Halkyon's extension for VS Code and VSCodium (ADR 0082, D7 and D10): it sets today's
practice scenarios up in a Multipass VM on the learner's computer, runs their checks and
sends the ratings to Halkyon, which keeps the content and the schedule.

It isn't released yet; it was tried with VSCodium and Multipass on macOS. `marketplace.md` is what the
registries show of it.

## How it is made

Everything but the edges is pure Dart behind interfaces, tested on the Dart VM without a
VM, an editor or Halkyon (`dart test`):

- `Multipass` (`lib/src/multipass.dart`): the `multipass` commands used, over a
  `CommandRunner`.
- `VmKeeper` (`lib/src/vm_keeper.dart`): a VM per environment. `plan` says what
  practising in one takes, to be agreed to before `prepare` does it.
- `SshAccess` (`lib/src/ssh_access.dart`): the key and the hosts in `~/.ssh/halkyon`, and
  the line including them.
- `ScenarioRunner` (`lib/src/scenario_runner.dart`): a scenario's setup and check in its
  VM, never on the learner's machine (D8).
- `HalkyonClient` (`lib/src/halkyon_client.dart`): asks Halkyon, over a `LinkTransport`.
- `PracticeSession` (`lib/src/practice_session.dart`): a session through today's practice,
  a state at a time; its `snapshot` is what another window goes on with.
- `PracticePanel` (`lib/src/practice_panel.dart`): what the panel shows and what its
  buttons do, the editor behind `EditorHost`. `panelHtml` writes it, `Texts` words it.

`lib/src/js/` binds VS Code's API and Node's modules, `web/extension.dart` joins it all,
and `media/` is the panel's page. Nothing in `lib/` takes `dart:io`.

## Building it

At the repository's root, with neither Node nor npm:

    dart run tool/vscode_extension.dart
    codium --install-extension build/vscode/halkyon-0.1.0.vsix

What dart2js makes of it shows only in an editor's Node: `test/vscode_extension_test.dart`
at the root compiles it and, where a Node, VSCodium or VS Code is installed, runs it
against a stand-in for the editor.

Licence: AGPL-3.0-or-later (`LICENSE`).
