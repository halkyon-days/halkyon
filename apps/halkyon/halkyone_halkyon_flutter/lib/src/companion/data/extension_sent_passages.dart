import 'dart:async';
import 'dart:js_interop';

import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/sent_passages.dart';

/// The passages the background script keeps in the browser's session
/// storage under [sentPassageKey] (Halkyon's ADR 0047, step 4a): the one
/// waiting as the sidebar starts (it may open with the click that sent it),
/// then each one as it is kept. Each is taken: removed once read, so the
/// sidebar opened again applies none twice.
final class const ExtensionSentPassages() implements SentPassages {
  @override
  Stream<SentPassage> get sent {
    final api = _browser ?? _chrome;
    if (api == null) {
      return const Stream.empty();
    }
    final storage = api.storage;
    final taken = <String>{};
    late final StreamController<SentPassage> controller;

    Future<void> take() async {
      final items = (await storage.session.get(sentPassageKey.toJS).toDart)
          .dartify();
      if (items case {sentPassageKey: final Object json}) {
        await storage.session.remove(sentPassageKey.toJS).toDart;
        // Read twice at once (a change while starting), it goes once.
        if (SentPassage.fromJson(json) case final passage?
            when taken.add(passage.id) && !controller.isClosed) {
          controller.add(passage);
        }
      }
    }

    final listener = ((JSAny? changes, JSString area) {
      if (area.toDart == 'session') {
        unawaited(take());
      }
    }).toJS;
    controller = StreamController<SentPassage>(
      onListen: () {
        storage.onChanged.addListener(listener);
        unawaited(take());
      },
      onCancel: () => storage.onChanged.removeListener(listener),
    );
    return controller.stream;
  }
}

@JS('browser')
external _Api? get _browser;

@JS('chrome')
external _Api? get _chrome;

extension type _Api._(JSObject _) implements JSObject {
  external _Storage get storage;
}

extension type _Storage._(JSObject _) implements JSObject {
  external _StorageArea get session;
  external _Event get onChanged;
}

extension type _StorageArea._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> get(JSString key);
  external JSPromise<JSAny?> remove(JSString key);
}

extension type _Event._(JSObject _) implements JSObject {
  external void addListener(JSFunction listener);
  external void removeListener(JSFunction listener);
}
