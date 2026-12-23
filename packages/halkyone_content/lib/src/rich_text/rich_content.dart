import 'package:equatable/equatable.dart';
import 'package:halkyone_content/src/rich_text/content_blocks.dart';

/// Rich text as the editor stores it: the editor's document JSON plus the
/// version of that format, so stored content can be migrated when it changes.
///
/// Pure Dart on purpose: models hold it, the data layer encodes it into the
/// content payload, and the server can read it without Flutter. The editor
/// converts it to and from its own document type in `rich_content_document.dart`.
///
/// Made from the JSON the editor writes for a document, which it keeps as a
/// deeply unmodifiable copy.
final class RichContent(
  Map<String, Object?> editorJson, {

  /// The version of the format [editorJson] is in.
  final int formatVersion = currentFormatVersion,
}) with Equatable {
  /// A document without any blocks.
  factory empty() => RichContent(const {
    'document': {'type': 'page'},
  });

  /// [text] as a document, a paragraph per line.
  factory plain(String text) => RichContent({
    'document': {
      'type': 'page',
      'children': [
        for (final line in text.split('\n'))
          {
            'type': 'paragraph',
            'data': {
              'delta': [
                if (line.isNotEmpty) {'insert': line},
              ],
            },
          },
      ],
    },
  });

  /// Reads the JSON written by [toJson].
  ///
  /// Throws a [FormatException] for anything else, including content in a
  /// newer format than this app knows.
  factory fromJson(Map<String, Object?> json) {
    final formatVersion = json['formatVersion'];
    final editorJson = json['editor'];
    if (formatVersion is! int || editorJson is! Map<String, Object?>) {
      throw FormatException('Not rich content.', json);
    }
    if (formatVersion > currentFormatVersion) {
      throw FormatException(
        'Rich content in format $formatVersion, but this app only knows '
        'formats up to $currentFormatVersion.',
        json,
      );
    }
    return RichContent(editorJson, formatVersion: formatVersion);
  }

  /// The format this app writes.
  static const currentFormatVersion = 1;

  /// The editor's document JSON, deeply unmodifiable.
  final Map<String, Object?> editorJson = _unmodifiableMap(editorJson);

  @override
  List<Object?> get props => [formatVersion, editorJson];

  /// The text without its formatting, one line per block; for previews.
  /// A block's text kept beside its blocks counts too: a formula, a
  /// callout's title, a video's caption, a study button's label.
  String get plainText {
    final blocks = <String>[];
    void visit(Object? node) {
      if (node case {'data': final Map<String, Object?> data}) {
        if (data[_textKeys[node['type']]] case final String text) {
          blocks.add(text);
        }
        if (data case {'delta': final List<Object?> delta}) {
          blocks.add(
            [
              for (final operation in delta)
                if (operation case {'insert': final String text}) text,
            ].join(),
          );
        }
      }
      if (node case {'children': final List<Object?> children}) {
        children.forEach(visit);
      }
    }

    visit(editorJson['document']);
    return blocks.where((block) => block.isNotEmpty).join('\n');
  }

  /// Whether it holds nothing: no text, and no block that shows something
  /// without text (an image, a sound, a video, a study button).
  bool get isBlank =>
      plainText.trim().isEmpty &&
      !_nodes.any((node) => _somethingWithoutText.contains(node['type']));

  /// Whether it shows an image, the person's or another.
  bool get hasImages => _hasBlock('image');

  /// Whether it plays a sound.
  bool get hasSounds => _hasBlock(audioBlockType);

  /// Whether it plays a video.
  bool get hasVideos => _hasBlock(youtubeBlockType);

  /// The person's files it shows or plays, by their asset rows' ids.
  Set<String> get assetIds => {
    for (final node in _nodes)
      if (node case {'data': {'url': final url}}) ?assetIdOf(url),
  };

  /// The person's images it shows, by their asset rows' ids, in order and
  /// each once: what an assistant that reads images may be sent of it (ADR
  /// 0021, D12).
  List<String> get imageIds => {
    for (final node in _nodes)
      if (node case {'type': 'image', 'data': {'url': final url}})
        ?assetIdOf(url),
  }.toList();

  bool _hasBlock(String type) => _nodes.any((node) => node['type'] == type);

  /// This content without its first block when that is a heading reading
  /// [text], whatever its case and spaces (decided 2026-10-16): a heading
  /// that repeats the title shown above it, as imported lessons often
  /// open. Unchanged otherwise.
  RichContent withoutHeading(String text) {
    String tidy(String text) =>
        text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    if (editorJson['document']
        case {
              'children': [
                {
                  'type': 'heading',
                  'data': {'delta': final List<Object?> delta},
                },
                ...final rest,
              ],
            } &&
            final Map<String, Object?> document
        when tidy(text).isNotEmpty) {
      final heading = [
        for (final operation in delta)
          if (operation case {'insert': final String text}) text,
      ].join();
      if (tidy(heading) == tidy(text)) {
        return RichContent({
          ...editorJson,
          'document': {...document, 'children': rest},
        }, formatVersion: formatVersion);
      }
    }
    return this;
  }

  /// Every block, depth first.
  Iterable<Map<String, Object?>> get _nodes sync* {
    Iterable<Map<String, Object?>> visit(Object? node) sync* {
      if (node is Map<String, Object?>) {
        yield node;
        if (node case {'children': final List<Object?> children}) {
          for (final child in children) {
            yield* visit(child);
          }
        }
      }
    }

    yield* visit(editorJson['document']);
  }

  /// This content with [text] after it, a paragraph per line: as text
  /// taken from a PDF joins what is written. An empty last line takes the
  /// text rather than staying above it.
  RichContent withParagraphs(String text) {
    final document =
        editorJson['document'] as Map<String, Object?>? ??
        const {'type': 'page'};
    final children = [...?document['children'] as List<Object?>?];
    if (children.lastOrNull
        case {
          'type': 'paragraph',
          'data': {'delta': final List<Object?> delta},
        }
        when delta.isEmpty) {
      children.removeLast();
    }
    return RichContent({
      'document': {
        ...document,
        'children': [
          ...children,
          for (final line in text.split('\n'))
            {
              'type': 'paragraph',
              'data': {
                'delta': [
                  if (line.isNotEmpty) {'insert': line},
                ],
              },
            },
        ],
      },
    }, formatVersion: formatVersion);
  }

  /// The JSON stored in the content payload.
  Map<String, Object?> toJson() => {
    'formatVersion': formatVersion,
    'editor': editorJson,
  };
}

/// The URL naming the person's file [assetId] in content: an image's or a
/// sound's (ADR 0004, rule 5).
String assetUrl(String assetId) => '$_assetScheme$assetId';

/// The asset row [url] names, if it names one.
String? assetIdOf(Object? url) =>
    url is String &&
        url.startsWith(_assetScheme) &&
        url.length > _assetScheme.length
    ? url.substring(_assetScheme.length)
    : null;

const _assetScheme = 'asset:';

/// The person's files [json] (a payload's JSON, or a part of it) names: the
/// `url` of every block that shows or plays one, as [RichContent.assetIds]
/// finds them, at any depth.
Set<String> assetIdsIn(Object? json) => switch (json) {
  final Map<String, Object?> map => {
    ?assetIdOf(map['url']),
    for (final value in map.values) ...assetIdsIn(value),
  },
  final List<Object?> list => {for (final value in list) ...assetIdsIn(value)},
  _ => const {},
};

/// The attribute holding the text of a block that keeps it beside its
/// blocks, by the block's type.
const _textKeys = {
  mathBlockType: mathFormulaKey,
  calloutBlockType: calloutTitleKey,
  youtubeBlockType: youtubeCaptionKey,
  studyButtonBlockType: studyButtonLabelKey,
};

/// The blocks that show something without any text.
const _somethingWithoutText = {
  'image',
  audioBlockType,
  youtubeBlockType,
  studyButtonBlockType,
};

Map<String, Object?> _unmodifiableMap(Map<String, Object?> map) =>
    Map.unmodifiable({
      for (final MapEntry(:key, :value) in map.entries)
        key: _unmodifiableValue(value),
    });

Object? _unmodifiableValue(Object? value) => switch (value) {
  Map<String, Object?>() => _unmodifiableMap(value),
  List<Object?>() => List<Object?>.unmodifiable(value.map(_unmodifiableValue)),
  _ => value,
};
