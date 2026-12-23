import 'package:equatable/equatable.dart';

/// A token MeCab cut from text with IPADIC (ADR 0012): as it stands
/// ([surface], from [start] in the text, counted in UTF-16 units as Dart's
/// strings and a sentence part's start count), its part of speech in up to
/// four levels as IPADIC names them ([pos] `動詞`, [pos2] `自立`, …; `*`
/// for none), how it conjugates ([conjugationType] `一段`,
/// [conjugationForm] `連用形`), its dictionary form ([lemma], the surface
/// for a word IPADIC lacks) and its reading in katakana, where IPADIC has
/// one.
final class const MecabToken({
  required final String surface,
  required final int start,
  required final String pos,
  final String pos2 = '*',
  final String pos3 = '*',
  final String pos4 = '*',
  final String conjugationType = '*',
  final String conjugationForm = '*',
  required final String lemma,
  final String? reading,
}) with Equatable {
  /// Where it ends in the text, in UTF-16 units.
  int get end => start + surface.length;

  @override
  List<Object?> get props => [
    surface,
    start,
    pos,
    pos2,
    pos3,
    pos4,
    conjugationType,
    conjugationForm,
    lemma,
    reading,
  ];
}

/// The tokens of [text] in MeCab's [output] for it with IPADIC (a line per
/// token, its surface, a tab and its features separated by commas, then
/// `EOS`), each placed where it stands in [text]: MeCab skips spaces, so
/// each is found from where the one before ended. A line that isn't a
/// token, or a surface not found, is left out.
List<MecabToken> mecabTokens(String text, String output) {
  final tokens = <MecabToken>[];
  var from = 0;
  for (final line in output.split('\n')) {
    final tab = line.indexOf('\t');
    if (tab <= 0) {
      continue;
    }
    final surface = line.substring(0, tab);
    final start = text.indexOf(surface, from);
    if (start < 0) {
      continue;
    }
    from = start + surface.length;
    final features = line.substring(tab + 1).split(',');
    String feature(int index) =>
        index < features.length ? features[index] : '*';
    final lemma = feature(6);
    final reading = feature(7);
    tokens.add(
      MecabToken(
        surface: surface,
        start: start,
        pos: feature(0),
        pos2: feature(1),
        pos3: feature(2),
        pos4: feature(3),
        conjugationType: feature(4),
        conjugationForm: feature(5),
        lemma: lemma == '*' ? surface : lemma,
        reading: reading == '*' ? null : reading,
      ),
    );
  }
  return tokens;
}
