import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/src/editor/code_block.dart';

/// Opens [RichContent] in the editor.
extension RichContentToDocument on RichContent {
  /// A new editor document with this content.
  ///
  /// Content in an older format gets migrated here once there is a second
  /// format; until then, only the current one is accepted.
  Document toDocument() {
    if (formatVersion != RichContent.currentFormatVersion) {
      throw UnsupportedError(
        'No migration for rich content in format $formatVersion.',
      );
    }
    // A mutable deep copy: the editor keeps parts of the JSON it is given and
    // may change them in place, while RichContent's JSON is unmodifiable.
    final json = jsonDecode(jsonEncode(editorJson)) as Map<String, Object?>;
    _sizeTables(json['document']);
    _takeCodeWhole(json['document']);
    return Document.fromJson(json);
  }
}

/// The sizes a table keeps, with what it takes where it has none.
final _tableSizes = {
  TableBlockKeys.colDefaultWidth: TableDefaults.colWidth,
  TableBlockKeys.rowDefaultHeight: TableDefaults.rowHeight,
  TableBlockKeys.colMinimumWidth: TableDefaults.colMinimumWidth,
};

/// Gives the tables in [node] their sizes as the editor reads them, which
/// casts them to decimals and fails on whole numbers or none (checked with
/// our fork of v6.2): JSON written elsewhere, such as imports and archives,
/// may hold `40` where the editor itself writes `40.0`.
void _sizeTables(Object? node) {
  if (node is! Map<String, Object?>) {
    return;
  }
  double? decimal(Object? size) => switch (size) {
    final num size => size.toDouble(),
    final String size => double.tryParse(size),
    _ => null,
  };
  if (node['data'] case final Map<String, Object?> data) {
    switch (node['type']) {
      case TableBlockKeys.type:
        for (final MapEntry(:key, value: fallback) in _tableSizes.entries) {
          data[key] = decimal(data[key]) ?? fallback;
        }
        if (decimal(data[TableBlockKeys.colsHeight]) case final height?) {
          data[TableBlockKeys.colsHeight] = height;
        }
      case TableCellBlockKeys.type:
        for (final key in [
          TableCellBlockKeys.width,
          TableCellBlockKeys.height,
        ]) {
          if (decimal(data[key]) case final size?) {
            data[key] = size;
          }
        }
    }
  }
  if (node['children'] case final List<Object?> children) {
    children.forEach(_sizeTables);
  }
}

/// Moves the text of the code in [node] from its `delta`, where it is kept, to
/// [codeTextKey], as the editor takes code whole: with a `delta`, a line below
/// would join it by Backspace, and typing would go into it.
void _takeCodeWhole(Object? node) {
  if (node is! Map<String, Object?>) {
    return;
  }
  if (node['type'] == codeBlockType) {
    final data = node['data'] as Map<String, Object?>? ?? {};
    node['data'] = {
      for (final MapEntry(:key, :value) in data.entries)
        if (key != 'delta') key: value,
      codeTextKey: switch (data['delta']) {
        final List<Object?> delta => [
          for (final operation in delta)
            if (operation case {'insert': final String text}) text,
        ].join(),
        _ => '',
      },
    };
  }
  if (node['children'] case final List<Object?> children) {
    children.forEach(_takeCodeWhole);
  }
}

/// [json] with the text of its code in the `delta`s it is kept in; a copy, as
/// the editor's JSON shares what its document holds.
Object? _withCodeAsText(Object? json) => switch (json) {
  {'type': codeBlockType, 'data': final Map<String, Object?> data} => {
    ...json as Map<String, Object?>,
    'data': {
      for (final MapEntry(:key, :value) in data.entries)
        if (key != codeTextKey && key != 'delta' && value != null) key: value,
      'delta': [
        if (data[codeTextKey] case final String text when text.isNotEmpty)
          {'insert': text},
      ],
    },
  },
  final Map<String, Object?> node => {
    for (final MapEntry(:key, :value) in node.entries)
      key: key == 'document' || key == 'children'
          ? _withCodeAsText(value)
          : value,
  },
  final List<Object?> nodes => nodes.map(_withCodeAsText).toList(),
  _ => json,
};

/// Stores the editor's document as [RichContent].
extension DocumentToRichContent on Document {
  /// This document's content, in the current format.
  RichContent toRichContent() =>
      RichContent(_withCodeAsText(toJson())! as Map<String, Object?>);
}
