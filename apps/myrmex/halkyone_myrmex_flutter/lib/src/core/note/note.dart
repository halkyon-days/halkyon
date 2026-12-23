import 'package:halkyone_editor/halkyone_editor.dart';

/// A note: what is written at length in Todo, a comment or a description,
/// as the editor's document (ADR 0033, D38); names and titles stay text.

/// A piece of text: the link it stands for, or plain text.
typedef TextPiece = ({String text, Uri? url});

final _link = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

/// [text] cut into plain pieces and links: http and https alone, so that a
/// note can never start anything else on the device, and without the
/// punctuation that ends a sentence after a link.
List<TextPiece> linkPieces(String text) {
  final pieces = <TextPiece>[];
  var at = 0;
  for (final match in _link.allMatches(text)) {
    final found = match[0]!.replaceFirst(RegExp(r'[.,;:!?)\]]+$'), '');
    final url = Uri.tryParse(found);
    if (url == null || url.host.isEmpty) {
      continue;
    }
    if (match.start > at) {
      pieces.add((text: text.substring(at, match.start), url: null));
    }
    pieces.add((text: found, url: url));
    at = match.start + found.length;
  }
  if (at < text.length) {
    pieces.add((text: text.substring(at), url: null));
  }
  return pieces;
}

/// [text] as a note, a paragraph per line, the addresses in it links.
RichContent noteOf(String text) => withLinks(RichContent.plain(text));

/// [note] with every address written in it a link, as a note written as
/// text had them; text already leading somewhere stays as it is.
RichContent withLinks(RichContent note) => RichContent(
  _linked(note.editorJson)! as Map<String, Object?>,
  formatVersion: note.formatVersion,
);

Object? _linked(Object? json) => switch (json) {
  final Map<String, Object?> map => {
    for (final MapEntry(:key, :value) in map.entries)
      key: key == 'delta' && value is List<Object?>
          ? value.expand(_linkedOperation).toList()
          : _linked(value),
  },
  final List<Object?> list => list.map(_linked).toList(),
  _ => json,
};

Iterable<Object?> _linkedOperation(Object? operation) sync* {
  if (operation case {'insert': final String text}
      when operation is Map<String, Object?> &&
          (operation['attributes'] as Map<String, Object?>?)?['href'] == null) {
    for (final piece in linkPieces(text)) {
      final attributes = {
        ...?operation['attributes'] as Map<String, Object?>?,
        'href': ?piece.url?.toString(),
      };
      yield {
        'insert': piece.text,
        if (attributes.isNotEmpty) 'attributes': attributes,
      };
    }
  } else {
    yield operation;
  }
}

/// The note a payload holds under a key: as the editor's document, or as
/// the text a row was written with before D38, which stays until it is
/// next saved; null for none. Throws for a document of a newer format, as
/// a row is never read half.
RichContent? readNote(Object? json) => switch (json) {
  final String text when text.isNotEmpty => noteOf(text),
  final Map<String, Object?> document => RichContent.fromJson(document),
  _ => null,
};

/// [note] for a payload; null for none, or one holding nothing.
Map<String, Object?>? writeNote(RichContent? note) =>
    note == null || note.isBlank ? null : note.toJson();

/// What a note, or none, says.
extension NoteText on RichContent? {
  /// Its text without formats; empty for none.
  String get text => this?.plainText ?? '';

  /// Its first line, for a row showing it on one.
  String get firstLine => text.split('\n').first;

  /// Whether there is nothing to show.
  bool get isNone => this?.isBlank ?? true;
}
