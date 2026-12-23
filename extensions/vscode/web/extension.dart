import 'dart:async';
import 'dart:js_interop';

import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:halkyone_vscode/src/js/editor.dart';
import 'package:halkyone_vscode/src/js/node.dart';
import 'package:halkyone_vscode/src/js/vscode.dart';

/// Hands the editor what it calls (ADR 0082, D10); compiled by
/// `tool/vscode_extension.dart`, whose `extension.js` hands over `vscode` and
/// Node's modules.
void main() {
  PracticePanel? panel;
  bridge.activate = ((ExtensionContext context) {
    panel = _activate(context);
  }).toJS;
  // the editor waits for it, a few seconds at most
  bridge.deactivate =
      (() => (panel?.close() ?? Future<void>.value()).toJS).toJS;
}

PracticePanel _activate(ExtensionContext context) {
  final texts = Texts.of(vscode.env.language);
  final host = VsCodeHost(context);
  const runner = NodeCommandRunner();
  final multipass = Multipass(runner, places: host.multipassPlaces);
  final ssh = SshAccess(NodeSshFolder(), runner);
  final store = NodeStore(context.globalStorageUri.fsPath);
  final panel = PracticePanel(
    host: host,
    store: store,
    transport: const NodeLinkTransport(),
    multipass: multipass,
    ssh: ssh,
    vms: VmKeeper(multipass, store, ssh: ssh, atMost: () => host.vmsKept),
    texts: texts,
  );
  void run(Future<void> Function() work) => unawaited(
    work().onError<Object>((error, _) => host.say(problemText(error, texts))),
  );

  Future<void>? started;
  Future<void> start() => started ??= panel.start();
  host
    ..showView(
      (post) {
        void show(PanelState state) =>
            post(panelHtml(state, texts, vm: host.vm));
        panel.states.listen(show);
        run(start);
        return () => show(panel.state);
      },
      onAct: (action, argument) => run(() => panel.act(action, argument)),
      onShown: () {
        // what is due may have changed since it was last in view
        if (panel.state is PanelToday) {
          run(panel.today);
        }
      },
    )
    ..onCommand('halkyon.pair', () => run(panel.pair))
    ..onCommand('halkyon.virtualMachines', () => run(panel.manageVms));
  if (host.vm != null) {
    // a scenario goes on here, whether its panel is in view or not
    run(start);
  }
  return panel;
}
