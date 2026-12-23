import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/sources/jlpt.dart';
import 'package:halkyone_halkyon_curator/src/sources/jmdict.dart';
import 'package:xml/xml.dart';
import 'package:xml/xml_events.dart';

/// EDRDG's JMdict in English as EDRDG publishes it (`chunks` of
/// `JMdict_e_examp.gz`, or `JMdict_e.gz`, unpacked), as the lines of a
/// dictionary file: each entry read into the shape jmdict-simplified gives
/// it, then made an entry as [jmdictDictionary] makes one, with its JLPT
/// level from [jlpt]. EDRDG's examples edition ([examples]) brings
/// Tatoeba's sentences on the meanings, credited; the file doesn't say
/// which it is, so the caller does. Read as it streams: 72 MB of XML.
Stream<String> jmdictXmlDictionary(
  Stream<String> chunks, {
  Map<String, JlptLevel> jlpt = const {},
  bool examples = false,
}) async* {
  String? created;
  DictionaryHeader header() => DictionaryHeader(
    source: 'jmdict',
    sourceVersion: created ?? '',
    language: 'ja',
    glossLanguage: 'en',
    license: 'CC-BY-SA-4.0',
    credits: [
      jmdictCredits.first,
      if (jlpt.isNotEmpty) jlptCredit,
      if (examples) tatoebaCredit,
    ],
  );
  var started = false;
  final entries = chunks
      .toXmlEvents(entityMapping: const _CodesAsNames())
      // Text cut at a chunk's end is joined before its entities are read,
      // or `&vt;` cut as `&v` and `t;` would stay as it is.
      .normalizeEvents()
      // The date it was made, in a comment before the entries.
      .tapEachEvent(
        onComment: (event) =>
            created ??= RegExp(r'JMdict created: (\S+)')
                .firstMatch(event.value)?[1],
      )
      .selectSubtreeEvents((event) => event.name == 'entry')
      .toXmlNodes()
      .flatten();
  await for (final node in entries) {
    if (node is! XmlElement) {
      continue;
    }
    if (!started) {
      yield headerLine(header());
      started = true;
    }
    yield entryLine(jmdictEntry(jmdictWordOf(node), jlpt: jlpt));
  }
  if (!started) {
    yield headerLine(header());
  }
}

/// Priorities that make a form common, as jmdict-simplified counts them.
const _commonPriorities = {'news1', 'ichi1', 'spec1', 'spec2', 'gai1'};

/// JMdict's `<entry>` [entry] in the shape jmdict-simplified gives a word:
/// `id`, `kanji` and `kana` (each `text`, `common`, `tags`; a reading's
/// `appliesToKanji`, `*` for all), `sense` (`partOfSpeech`, the forms and
/// readings it applies to, `field`, `dialect`, `misc`, `info`, `gloss`,
/// `examples`). JMdict's codes stay codes (`v1`, not "Ichidan verb"); a
/// sense without parts of speech has the previous sense's, as JMdict's DTD
/// says.
Map<String, Object?> jmdictWordOf(XmlElement entry) {
  List<String> all(XmlElement parent, String name) => [
    for (final element in parent.findElements(name)) element.innerText.trim(),
  ];
  bool common(List<String> priorities) =>
      priorities.any(_commonPriorities.contains);
  List<String> orAll(List<String> forms) => forms.isEmpty ? const ['*'] : forms;
  var partOfSpeech = const <String>[];
  return {
    'id': entry.getElement('ent_seq')?.innerText.trim() ?? '',
    'kanji': [
      for (final form in entry.findElements('k_ele'))
        {
          'common': common(all(form, 'ke_pri')),
          'text': all(form, 'keb').firstOrNull ?? '',
          'tags': all(form, 'ke_inf'),
        },
    ],
    'kana': [
      for (final form in entry.findElements('r_ele'))
        {
          'common': common(all(form, 're_pri')),
          'text': all(form, 'reb').firstOrNull ?? '',
          'tags': all(form, 're_inf'),
          'appliesToKanji': form.getElement('re_nokanji') != null
              ? const <String>[]
              : orAll(all(form, 're_restr')),
        },
    ],
    'sense': [
      for (final sense in entry.findElements('sense'))
        {
          'partOfSpeech': partOfSpeech = switch (all(sense, 'pos')) {
            final own when own.isNotEmpty => own,
            _ => partOfSpeech,
          },
          'appliesToKanji': orAll(all(sense, 'stagk')),
          'appliesToKana': orAll(all(sense, 'stagr')),
          'field': all(sense, 'field'),
          'dialect': all(sense, 'dial'),
          'misc': all(sense, 'misc'),
          'info': all(sense, 's_inf'),
          'gloss': [
            for (final gloss in sense.findElements('gloss'))
              if ((gloss.getAttribute('xml:lang') ?? 'eng') == 'eng')
                {'lang': 'eng', 'text': gloss.innerText.trim()},
          ],
          'examples': [
            for (final example in sense.findElements('example'))
              {
                if (example.getElement('ex_srce') case final source?)
                  'source': {
                    'type': switch (source.getAttribute('exsrc_type')) {
                      'tat' => 'tatoeba',
                      final other => other,
                    },
                    'value': source.innerText.trim(),
                  },
                'text': example.getElement('ex_text')?.innerText.trim() ?? '',
                'sentences': [
                  for (final sentence in example.findElements('ex_sent'))
                    {
                      'lang': sentence.getAttribute('xml:lang'),
                      'text': sentence.innerText.trim(),
                    },
                ],
              },
          ],
        },
    ],
  };
}

/// The XML's own entities, and JMdict's by their names: its DTD declares
/// `&v1;` as "Ichidan verb", and the code is what entries keep.
class const _CodesAsNames() extends XmlDefaultEntityMapping {
  this : super.xml();

  @override
  String? decodeEntity(String input) => super.decodeEntity(input) ?? input;
}
