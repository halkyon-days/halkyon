/// The companion's background script (Halkyon's ADR 0047), compiled by
/// dart2js into `background.js`: Chromium's service worker, Firefox's event
/// page. It opens the sidebar from the toolbar button, and offers the
/// right-click menu on selected text (D6, step 4a): *Send to question /
/// answer / note* opens the sidebar and hands it the text with the page's
/// address and title, as the browser gives them with the click, through
/// the session storage (`sent_passage.dart`). It reads no page (D4) and
/// keeps no state of its own, as either browser stops it when idle.
library;

import 'dart:js_interop';

import 'package:halkyone_halkyon_companion/sent_passage.dart';

void main() {
  final chrome = _chrome;
  final browser = _browser;
  // Firefox has both `browser` and `chrome`; its own comes first.
  final api = browser ?? chrome;
  if (api == null) {
    return;
  }
  final sidePanel = chrome?.sidePanel;
  if (sidePanel != null) {
    // Chromium: the button opens the side panel by itself.
    sidePanel.setPanelBehavior(_PanelBehavior(openPanelOnActionClick: true));
  } else if (browser?.sidebarAction case final sidebar?) {
    // Firefox: toggled within the click, as it must be.
    browser!.action.onClicked.addListener(
      // The button's click gives its tab, which toggling needs not.
      ((JSAny? _) {
        sidebar.toggle();
      }).toJS,
    );
  }
  final menus = api.contextMenus;
  if (menus == null) {
    return;
  }
  // Made anew each time the script starts, as neither browser promises to
  // keep them for a script that stops when idle; removed first, as an item
  // made twice is refused.
  final titles = menuTitles(_navigator.language);
  menus.removeAll().toDart.then((_) {
    for (final target in SentTarget.values) {
      menus.create(
        _MenuItem(
          id: target.name,
          title: titles[target]!,
          contexts: ['selection'.toJS].toJS,
        ),
      );
    }
  });
  menus.onClicked.addListener(
    ((_ClickInfo info, _Tab? tab) {
      final target = SentTarget.values
          .where((each) => each.name == info.menuItemId.toString())
          .firstOrNull;
      final text = info.selectionText;
      final address = info.pageUrl ?? tab?.url;
      if (target == null || text == null || address == null) {
        return;
      }
      // Opened first, within the click, as both browsers allow it only
      // then; the sidebar takes the passage as it starts, or at once when
      // it was open already.
      if (sidePanel != null && tab != null) {
        sidePanel.open(_OpenOptions(windowId: tab.windowId));
      } else {
        browser?.sidebarAction?.open();
      }
      final passage = SentPassage(
        id: '${DateTime.now().microsecondsSinceEpoch}',
        target: target,
        text: text,
        address: address,
        title: tab?.title,
      );
      api.storage.session.set(
        {sentPassageKey: passage.toJson()}.jsify()! as JSObject,
      );
    }).toJS,
  );
}

@JS('chrome')
external _Api? get _chrome;

@JS('browser')
external _Api? get _browser;

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator._(JSObject _) implements JSObject {
  external String get language;
}

extension type _Api._(JSObject _) implements JSObject {
  external _SidePanel? get sidePanel;
  external _Action get action;
  external _SidebarAction? get sidebarAction;
  external _ContextMenus? get contextMenus;
  external _Storage get storage;
}

extension type _SidePanel._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> setPanelBehavior(_PanelBehavior behavior);
  external JSPromise<JSAny?> open(_OpenOptions options);
}

extension type _PanelBehavior._(JSObject _) implements JSObject {
  external factory({bool openPanelOnActionClick});
}

extension type _OpenOptions._(JSObject _) implements JSObject {
  external factory({int windowId});
}

extension type _Action._(JSObject _) implements JSObject {
  external _Event get onClicked;
}

extension type _Event._(JSObject _) implements JSObject {
  external void addListener(JSFunction listener);
}

extension type _SidebarAction._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> toggle();
  external JSPromise<JSAny?> open();
}

extension type _ContextMenus._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> removeAll();
  external JSAny? create(_MenuItem item);
  external _Event get onClicked;
}

extension type _MenuItem._(JSObject _) implements JSObject {
  external factory({String id, String title, JSArray<JSString> contexts});
}

extension type _ClickInfo._(JSObject _) implements JSObject {
  external JSAny get menuItemId;
  external String? get selectionText;
  external String? get pageUrl;
}

extension type _Tab._(JSObject _) implements JSObject {
  external int get windowId;
  external String? get url;
  external String? get title;
}

extension type _Storage._(JSObject _) implements JSObject {
  external _StorageArea get session;
}

extension type _StorageArea._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> set(JSObject items);
}
