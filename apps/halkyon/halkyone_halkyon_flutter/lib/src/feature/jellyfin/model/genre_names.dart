import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart'
    show searchFolded;

/// The genres of books, [genresOf] each, as the filter names them (the
/// developer's, 25 Nov 2026), by what each book calls them. Libraries take
/// them from catalogues' subject headings, which say one subject in many
/// ways: what differs in case, accents or what qualifies it ("Python
/// (Langage de programmation)", "Web applications -- Development") is one,
/// as are the headings of other languages that [_translations] knows, named
/// as most of the books do, without the qualifier.
Map<String, String> genreNames(Iterable<List<String>> genresOf) {
  /// How often each spelling stands, by the subject it spells.
  final spellings = <String, Map<String, int>>{};
  final subjects = <String, String>{};
  for (final genres in genresOf) {
    for (final genre in genres.toSet()) {
      final bare = _bare(genre);
      final translated = _translations[searchFolded(bare)];
      final subject = subjects[genre] = searchFolded(translated ?? bare);
      final named = spellings[subject] ??= {};
      // Its English name stands in for a heading translated, after the
      // spellings books use themselves.
      final spelling = translated ?? bare;
      named[spelling] = (named[spelling] ?? 0) + (translated == null ? 1 : 0);
    }
  }
  final names = {
    for (final MapEntry(key: subject, value: named) in spellings.entries)
      subject:
          (named.keys.toList()..sort(
                (a, b) => switch ((_shouts(a) ? 1 : 0) - (_shouts(b) ? 1 : 0)) {
                  0 => switch (named[b]!.compareTo(named[a]!)) {
                    0 => a.compareTo(b),
                    final order => order,
                  },
                  final order => order,
                },
              ))
              .first,
  };
  return {
    for (final MapEntry(key: genre, value: subject) in subjects.entries)
      genre: names[subject]!,
  };
}

/// [genre] without what qualifies it, unless nothing else is left.
String _bare(String genre) {
  final bare = genre
      .replaceFirst(_subdivision, '')
      .replaceFirst(_qualifier, '')
      .replaceAll('"', '')
      .trim();
  return bare.isEmpty ? genre.trim() : bare;
}

final _subdivision = RegExp(r'\s*--.*$');
final _qualifier = RegExp(r'\s*[(<][^)>]*[)>]\s*$');

/// Whether [name] is a word in capitals, beyond an abbreviation ("SQL").
bool _shouts(String name) => name.length > 5 && name == name.toUpperCase();

/// Headings of other languages, by their English.
final _translations = {
  for (final MapEntry(key: english, value: others) in const {
    'Algorithms': [
      'Algorithmen', 'Algorithmentheorie', 'Algorithmes', 'Algorithmus', //
      'Algoritmen',
    ],
    'Application software': ["Logiciels d'application"],
    'Big data': ['Massendaten'],
    'Bioinformatics': ['Bio-informatique', 'Bioinformatik'],
    'Biomathematics': ['Biomathématiques'],
    'Computer architecture': ['Computerarchitektur'],
    'Computer multitasking': ['Fonctionnement multitâche'],
    'Computer networks': ['Netwerken', 'Sieci komputerowe'],
    'Computer science': ['Informatik', 'Informatique'],
    'Computer simulation': ['Computersimulation'],
    'Computers': ['Ordinateurs'],
    'Data analysis': ['Datenanalyse', 'Datenauswertung'],
    'Data mining': ['Exploration de données'],
    'Data processing': ['Datenverarbeitung'],
    'Data structures': ['Structures de données'],
    'Discrete mathematics': ['Diskrete Mathematik'],
    'Ecology': ['Ökologie'],
    'Genetics': ['Genetik'],
    'Grammar': ['Grammaire'],
    'Information visualization': [
      "Visualisation de l'information", 'Visualisierung', //
    ],
    'Internet programming': ['Programmation Internet'],
    'Japanese language': ['Japonais'],
    'Lithuanian language': ['Lituanien'],
    'Norwegian language': ['Norvégien'],
    'Open source software': ['Logiciels libres'],
    'Programming languages': ['Langages de programmation'],
    'Real-time data processing': ['Temps réel'],
    'Relational databases': ['Relationele databanken'],
    'Social networks': ['Réseaux sociaux'],
    'Social sciences': ['Sociale wetenschappen'],
    'Statistics': ['Statistiek', 'Statistik'],
    'Symbolic and mathematical logic': ['Logique symbolique et mathématique'],
    'Textbooks': ['Lehrbuch'],
    'Theoretical computer science': [
      'Informatique théorique', 'Theoretische Informatik', //
    ],
  }.entries)
    for (final other in others) searchFolded(other): english,
};
