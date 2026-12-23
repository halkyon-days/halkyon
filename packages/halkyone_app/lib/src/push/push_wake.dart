import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/widgets.dart';
import 'package:halkyone_app/src/push/push_distributor.dart';
import 'package:halkyone_core/halkyone_core.dart';

/// Whether this device is woken to sync while the app is closed (Halkyon's
/// ADR 0054, D6, D9): on at first, kept in [_document] for the device alone,
/// neither sealed nor synced; through the distributor the person chose, or
/// the one installed where there is one alone. The device's, whoever is
/// signed in; offered where the device has a distributor library
/// ([source]), on Android.
class PushWake({
  /// The device's push distributors; none off Android.
  final PushDistributor? source,
  final StoredDocument? _document,
}) extends ChangeNotifier {
  var _on = true;
  var _installed = const <String>[];
  String? _distributor;
  AppLifecycleListener? _lifecycle;

  /// Opens the setting [document] holds, on at first, and finds the
  /// distributors installed again as the app comes back, one may have been
  /// installed meanwhile.
  static Future<PushWake> open(
    StoredDocument document, {
    required PushDistributor? distributor,
  }) async {
    final wake = PushWake(source: distributor, document: document);
    try {
      if (await document.read() case final text?) {
        if (jsonDecode(text) case {'on': final bool on}) {
          wake._on = on;
        }
      }
    } on Object catch (error) {
      log('Push setting not read: ${error.runtimeType}', name: 'Push');
    }
    if (distributor != null) {
      await wake.refresh();
      wake._lifecycle = AppLifecycleListener(
        onResume: () => unawaited(wake.refresh()),
      );
    }
    return wake;
  }

  /// Whether Settings offers it: the device has a distributor library.
  bool get offered => source != null;

  /// Whether the person wants the device woken.
  bool get on => _on;

  /// The distributors installed.
  List<String> get installed => _installed;

  /// The distributor in use: the one chosen, while it is installed.
  String? get distributor => _distributor;

  /// Whether the device registers with its instances now.
  bool get ready => offered && _on && _distributor != null;

  /// Finds the distributors installed, and the one in use, again.
  Future<void> refresh() async {
    final source = this.source;
    if (source == null) {
      return;
    }
    final installed = await source.installed();
    final chosen = await source.chosen();
    String? distributor;
    if (chosen != null && installed.contains(chosen)) {
      distributor = chosen;
    } else if (installed.length == 1) {
      distributor = installed.single;
      await source.choose(distributor);
    }
    _installed = List.unmodifiable(installed);
    _distributor = distributor;
    notifyListeners();
  }

  /// Uses [distributor] from now on: the person chose it of several.
  Future<void> choose(String distributor) async {
    await source?.choose(distributor);
    _distributor = distributor;
    notifyListeners();
  }

  /// Switches waking the device [on] or off, for this device.
  Future<void> switchTo({required bool on}) async {
    _on = on;
    notifyListeners();
    try {
      await _document?.write(jsonEncode({'on': on}));
    } on Object catch (error) {
      log('Push setting not kept: ${error.runtimeType}', name: 'Push');
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  /// [distributor]'s name as people know it: its package's otherwise.
  static String nameOf(String distributor) => switch (distributor) {
    'io.heckel.ntfy' => 'ntfy',
    'org.unifiedpush.distributor.nextpush' => 'NextPush',
    'org.unifiedpush.distributor.sunup' => 'Sunup',
    _ => distributor,
  };
}
