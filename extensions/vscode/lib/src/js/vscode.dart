import 'dart:js_interop';

import 'package:halkyone_vscode/src/js/node.dart';

/// What `extension.js` hands over, and what it takes.
@JS('halkyon')
external Bridge get bridge;

/// The editor's API, the parts used.
VsCode get vscode => bridge.vscode;

extension type Bridge(JSObject _) implements JSObject {
  external VsCode get vscode;
  external NodeModules get node;
  external set activate(JSFunction function);
  external set deactivate(JSFunction function);
}

extension type VsCode(JSObject _) implements JSObject {
  external Env get env;
  external Commands get commands;
  external Window get window;
  external Workspace get workspace;
  external Extensions get extensions;
  @JS('Uri')
  external UriStatic get uri;
}

extension type Env(JSObject _) implements JSObject {
  external String get language;
  external String get appName;
  external JSPromise<JSBoolean> openExternal(VsUri uri);
}

extension type Commands(JSObject _) implements JSObject {
  external Disposable registerCommand(String id, JSFunction function);
  external JSPromise<JSAny?> executeCommand(
    String id, [
    JSAny? first,
    JSAny? second,
  ]);
}

extension type Window(JSObject _) implements JSObject {
  external Disposable registerWebviewViewProvider(
    String id,
    WebviewViewProvider provider,
  );
  external JSPromise<JSString?> showInputBox(InputBoxOptions options);
  external JSPromise<PickItem?> showQuickPick(
    JSArray<PickItem> items,
    PickOptions options,
  );
  external JSPromise<JSString?> showInformationMessage(String text);
  external JSPromise<JSString?> showWarningMessage(
    String text,
    MessageOptions options,
    String button,
  );
}

extension type Workspace(JSObject _) implements JSObject {
  external JSArray<WorkspaceFolder>? get workspaceFolders;
  external Configuration getConfiguration(String section);
}

extension type WorkspaceFolder(JSObject _) implements JSObject {
  external VsUri get uri;
}

extension type Configuration(JSObject _) implements JSObject {
  external JSAny? get(String key);
}

extension type Extensions(JSObject _) implements JSObject {
  external JSObject? getExtension(String id);
}

extension type UriStatic(JSObject _) implements JSObject {
  external VsUri parse(String text);
  external VsUri joinPath(VsUri base, String first, String second);
}

extension type VsUri(JSObject _) implements JSObject {
  external String get scheme;
  external String get authority;
  external String get fsPath;
}

extension type Disposable(JSObject _) implements JSObject;

extension type ExtensionContext(JSObject _) implements JSObject {
  external JSArray<Disposable> get subscriptions;
  external SecretStorage get secrets;
  external VsUri get globalStorageUri;
  external VsUri get extensionUri;
}

extension type SecretStorage(JSObject _) implements JSObject {
  external JSPromise<JSString?> get(String key);
  external JSPromise<JSAny?> store(String key, String value);
  external JSPromise<JSAny?> delete(String key);
}

extension type WebviewViewProvider._(JSObject _) implements JSObject {
  external factory({JSFunction resolveWebviewView});
}

extension type WebviewView(JSObject _) implements JSObject {
  external Webview get webview;
  external bool get visible;
  external Disposable onDidChangeVisibility(JSFunction listener);
}

extension type Webview(JSObject _) implements JSObject {
  external set options(WebviewOptions options);
  external set html(String html);
  external String get cspSource;
  external VsUri asWebviewUri(VsUri uri);
  external JSPromise<JSBoolean> postMessage(ShownMessage message);
  external Disposable onDidReceiveMessage(JSFunction listener);
}

extension type WebviewOptions._(JSObject _) implements JSObject {
  external factory({
    bool enableScripts,
    JSArray<VsUri> localResourceRoots,
  });
}

/// The panel's content, for `media/panel.js`.
extension type ShownMessage._(JSObject _) implements JSObject {
  external factory({String html});
}

/// A button pressed, from `media/panel.js`.
extension type ActMessage(JSObject _) implements JSObject {
  @JS('do')
  external JSAny? get action;
  external JSAny? get arg;
}

extension type InputBoxOptions._(JSObject _) implements JSObject {
  external factory({String prompt, bool ignoreFocusOut});
}

extension type PickOptions._(JSObject _) implements JSObject {
  external factory({String title});
}

extension type PickItem._(JSObject _) implements JSObject {
  external factory({String label, String detail, int index});
  external int get index;
}

extension type MessageOptions._(JSObject _) implements JSObject {
  external factory({bool modal, String detail});
}

extension type OpenFolderOptions._(JSObject _) implements JSObject {
  external factory({
    bool forceNewWindow,
    bool forceReuseWindow,
  });
}
