import 'dart:js_interop';

import 'package:halkyone_vscode/src/js/vscode.dart';
import 'package:halkyone_vscode/src/practice_panel.dart';
import 'package:halkyone_vscode/src/scenario_runner.dart';

/// VS Code and VSCodium around the panel.
class VsCodeHost(final ExtensionContext _context) implements EditorHost {
  static const _view = 'halkyon.practice';
  static const _secret = 'pairing';
  static const _authority = 'ssh-remote+';
  static const _openRemote = 'jeanp413.open-remote-ssh';
  static const _microsofts = 'ms-vscode-remote.remote-ssh';

  Configuration get _settings => vscode.workspace.getConfiguration('halkyon');

  /// Where Multipass may be: as set, else on the `PATH` or where its
  /// installers put it, which an editor started from the desktop may not
  /// have on its `PATH`.
  List<String> multipassPlaces() =>
      switch (_settings.get('multipassPath').dartify()) {
        final String path when path.trim().isNotEmpty => [path.trim()],
        _ => const [
          'multipass',
          '/usr/local/bin/multipass',
          '/snap/bin/multipass',
          r'C:\Program Files\Multipass\bin\multipass.exe',
        ],
      };

  /// How many VMs are kept.
  int get vmsKept => switch (_settings.get('virtualMachinesKept').dartify()) {
    final num kept when kept >= 1 => kept.toInt(),
    _ => 3,
  };

  @override
  String get name => vscode.env.appName;

  @override
  String? get vm {
    for (final folder
        in vscode.workspace.workspaceFolders?.toDart ??
            const <WorkspaceFolder>[]) {
      final uri = folder.uri;
      if (uri.scheme == 'vscode-remote' &&
          uri.authority.startsWith(_authority)) {
        return uri.authority.substring(_authority.length);
      }
    }
    return null;
  }

  @override
  bool get opensRemotes =>
      vscode.extensions.getExtension(_openRemote) != null ||
      vscode.extensions.getExtension(_microsofts) != null;

  @override
  Future<void> openVm(String vm) async {
    final inVm = this.vm != null;
    await vscode.commands
        .executeCommand(
          'vscode.openFolder',
          vscode.uri.parse(
            'vscode-remote://$_authority$vm${ScenarioRunner.workFolder}',
          ),
          OpenFolderOptions(forceNewWindow: !inVm, forceReuseWindow: inVm),
        )
        .toDart;
  }

  @override
  Future<void> reload() =>
      vscode.commands.executeCommand('workbench.action.reloadWindow').toDart;

  @override
  Future<void> leaveVm() =>
      vscode.commands.executeCommand('workbench.action.remote.close').toDart;

  @override
  Future<void> showPanel() =>
      vscode.commands.executeCommand('$_view.focus').toDart;

  @override
  Future<bool> confirm(String title, String says, String button) async {
    final chosen = await vscode.window
        .showWarningMessage(
          title,
          MessageOptions(modal: true, detail: says),
          button,
        )
        .toDart;
    return chosen?.toDart == button;
  }

  @override
  Future<String?> ask(String prompt) async =>
      (await vscode.window
              .showInputBox(
                // the code is copied from another window
                InputBoxOptions(prompt: prompt, ignoreFocusOut: true),
              )
              .toDart)
          ?.toDart;

  @override
  Future<int?> pick(
    String title,
    List<({String label, String detail})> items,
  ) async =>
      (await vscode.window
              .showQuickPick(
                [
                  for (final (index, item) in items.indexed)
                    PickItem(
                      label: item.label,
                      detail: item.detail,
                      index: index,
                    ),
                ].toJS,
                PickOptions(title: title),
              )
              .toDart)
          ?.index;

  @override
  void say(String text) => vscode.window.showInformationMessage(text);

  @override
  Future<void> openWeb(String url) =>
      vscode.env.openExternal(vscode.uri.parse(url)).toDart;

  @override
  Future<void> showRemoteExtension() => vscode.commands
      .executeCommand(
        'extension.open',
        // Microsoft's runs in Microsoft's builds alone
        (name.startsWith('Visual Studio Code') ? _microsofts : _openRemote)
            .toJS,
      )
      .toDart;

  @override
  Future<String?> readCode() async =>
      (await _context.secrets.get(_secret).toDart)?.toDart;

  @override
  Future<void> keepCode(String? code) => code == null
      ? _context.secrets.delete(_secret).toDart
      : _context.secrets.store(_secret, code).toDart;

  /// Runs [work] for the command [id].
  void onCommand(String id, void Function() work) =>
      _keep(vscode.commands.registerCommand(id, work.toJS));

  /// Registers the panel's view. [follow] is called once it shows, with what
  /// posts content to it, and returns what shows the content there is.
  void showView(
    void Function() Function(void Function(String html) post) follow, {
    required void Function(String action, String? argument) onAct,
    required void Function() onShown,
  }) {
    // the view may be made anew; whoever follows posts to the latest
    Webview? webview;
    void Function()? refresh;
    _keep(
      vscode.window.registerWebviewViewProvider(
        _view,
        WebviewViewProvider(
          resolveWebviewView: ((WebviewView view) {
            webview = view.webview;
            view.webview
              ..options = WebviewOptions(
                enableScripts: true,
                localResourceRoots: [
                  vscode.uri.joinPath(_context.extensionUri, 'media', '.'),
                ].toJS,
              )
              ..onDidReceiveMessage(
                ((ActMessage message) {
                  switch ((message.action.dartify(), message.arg.dartify())) {
                    case ('ready', _):
                      refresh ??= follow(
                        (html) =>
                            webview?.postMessage(ShownMessage(html: html)),
                      );
                      refresh!();
                    case (final String action, final String? argument):
                      onAct(action, argument);
                    default:
                  }
                }).toJS,
              )
              ..html = _page(view.webview);
            view.onDidChangeVisibility(
              ((JSAny? _) {
                if (view.visible) {
                  onShown();
                }
              }).toJS,
            );
          }).toJS,
        ),
      ),
    );
  }

  /// The page around the content: nothing but the extension's own script and
  /// style runs in it.
  String _page(Webview webview) {
    String own(String file) => webview
        .asWebviewUri(vscode.uri.joinPath(_context.extensionUri, 'media', file))
        .asText;
    final source = webview.cspSource;
    return '''
<!DOCTYPE html>
<html lang="${vscode.env.language}">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy"
  content="default-src 'none'; style-src $source; script-src $source">
<link rel="stylesheet" href="${own('panel.css')}">
</head>
<body><main id="panel"></main><script src="${own('panel.js')}"></script></body>
</html>''';
  }

  void _keep(Disposable disposable) => _context.subscriptions.add(disposable);
}

extension on VsUri {
  String get asText => callToString();

  @JS('toString')
  external String callToString();
}
