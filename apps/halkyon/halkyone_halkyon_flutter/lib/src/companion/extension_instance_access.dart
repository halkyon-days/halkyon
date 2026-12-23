import 'dart:js_interop';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_companion/companion_manifest.dart';

/// The reading companion's [InstanceAccess] (Halkyon's ADR 0047, D12): an
/// instance other than the build's is an optional host permission, asked
/// for from the browser (`permissions.request`) as it is chosen; one
/// granted before is granted again without asking. The request is made
/// before anything is awaited, within the press, as both browsers ask the
/// person only then.
final class const ExtensionInstanceAccess() implements InstanceAccess {
  @override
  Future<bool> ask(Instance instance) async {
    final permissions = (_browser ?? _chrome)?.permissions;
    if (permissions == null) {
      return false;
    }
    final asked = permissions.request(
      _Permissions(origins: [hostPermissionOf(instance.url).toJS].toJS),
    );
    try {
      return (await asked.toDart).toDart;
    } on Object {
      // Refused outside a press, or a pattern the manifest doesn't allow.
      return false;
    }
  }
}

@JS('browser')
external _Extension? get _browser;

@JS('chrome')
external _Extension? get _chrome;

extension type _Extension._(JSObject _) implements JSObject {
  external _PermissionsApi? get permissions;
}

extension type _PermissionsApi._(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> request(_Permissions permissions);
}

extension type _Permissions._(JSObject _) implements JSObject {
  external factory({JSArray<JSString> origins});
}
