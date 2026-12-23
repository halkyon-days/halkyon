import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// What sits beside a list or a calendar and can be widened.
enum SidePaneKind() {
  /// The task open beside the list (ADR 0033, D2).
  task,

  /// Today's Plan (D30).
  plan,

  /// What the location picker says beside its map (D32).
  location,
}

/// How wide the device keeps its side panes (ADR 0033, D33): a window's
/// matter, so the device's, whoever is signed in, and neither sealed nor
/// synced. Each pane's width while one is dragged, written to [_document],
/// where there is one, as a drag ends.
class PaneWidths([final StoredDocument? _document]) extends ChangeNotifier {
  final _widths = <SidePaneKind, double>{};

  /// Opens what [document] holds; nothing where it can't be read.
  static Future<PaneWidths> open(StoredDocument document) async {
    final panes = PaneWidths(document);
    try {
      if (await document.read() case final text?) {
        final json = jsonDecode(text);
        if (json is Map<String, Object?>) {
          for (final kind in SidePaneKind.values) {
            if (json[kind.name] case final num width) {
              panes._widths[kind] = width.toDouble();
            }
          }
        }
      }
    } on Object catch (error) {
      log('Panes not read: ${error.runtimeType}', name: 'Panes');
    }
    return panes;
  }

  /// The width chosen for [kind]; null while none was.
  double? of(SidePaneKind kind) => _widths[kind];

  /// [width] as [kind]'s, as it is dragged.
  void drag(SidePaneKind kind, double width) {
    if (_widths[kind] != width) {
      _widths[kind] = width;
      notifyListeners();
    }
  }

  /// Keeps what was dragged.
  Future<void> save() async {
    try {
      await _document?.write(
        jsonEncode({
          for (final MapEntry(:key, :value) in _widths.entries) key.name: value,
        }),
      );
    } on Object catch (error) {
      log('Panes not kept: ${error.runtimeType}', name: 'Panes');
    }
  }
}
