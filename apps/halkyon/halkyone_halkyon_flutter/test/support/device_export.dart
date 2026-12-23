import 'dart:convert';
import 'dart:io';

/// The header of an export of JMdict, as the instance writes it.
Map<String, Object?> exportHeader({Object format = 1, String kind = 'words'}) =>
    {
      'format': format,
      'source': 'jmdict',
      'kind': kind,
      'language': 'ja',
      'glossLanguage': 'en',
      'sourceVersion': '3.6.2 (2026-10-05)',
      'license': 'CC-BY-SA-4.0',
      'credits': [
        {
          'name': 'JMdict',
          'by': 'EDRDG',
          'license': 'CC-BY-SA-4.0',
          'url': 'https://www.edrdg.org/edrdg/licence.html',
        },
      ],
      'entryCount': 0,
    };

/// An entry of an export, as the instance writes it.
Map<String, Object?> exportEntry(
  String id,
  String headword, {
  String? reading,
  int rank = 100000,
  List<String> labels = const [],
  List<String> keys = const [],
  List<String> glosses = const ['a gloss'],
  List<String> pos = const ['n'],
  String version = '0123456789abcdef',
}) => {
  'id': id,
  'headword': headword,
  'reading': ?reading,
  'rank': rank,
  'labels': labels,
  'entry': jsonEncode({
    'senses': [
      {'glosses': glosses, 'pos': pos},
    ],
  }),
  'version': version,
  'keys': keys.isEmpty ? [headword, ?reading] : keys,
};

/// The export of [entries] after [header], as the instance serves it:
/// gzipped JSON lines.
List<int> exportBytes(
  List<Map<String, Object?>> entries, {
  Map<String, Object?>? header,
}) => gzip.encode(
  utf8.encode(
    [
      jsonEncode(header ?? exportHeader()),
      for (final entry in entries) jsonEncode(entry),
    ].join('\n'),
  ),
);

/// Writes the export of [entries] into [file].
File writeExport(
  File file,
  List<Map<String, Object?>> entries, {
  Map<String, Object?>? header,
}) => file..writeAsBytesSync(exportBytes(entries, header: header));
