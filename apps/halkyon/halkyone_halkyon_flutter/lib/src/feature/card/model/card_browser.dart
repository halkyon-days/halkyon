import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/core/japanese/kana_input.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';

/// How the card browser orders the cards.
enum CardBrowserSort() {
  /// The studyset's own order (studysets inside it after it, in theirs).
  manual,

  /// The newest first.
  newest,

  /// The oldest first.
  oldest,

  /// By the front, in kana order for words (by their reading).
  alphabetical,

  /// The soonest due first; new cards after them.
  due,
}

/// Where a card stands, by its schedule and state, to show only such cards.
enum CardStatus() {
  /// Never studied.
  fresh,

  /// In its learning or relearning steps.
  learning,

  /// Due now (studied before).
  due,

  /// Set aside until tomorrow.
  buried,

  /// Reported as wrong, not resolved yet.
  reported,

  /// In a copy of a published studyset, withdrawn by its author in a later
  /// release: still the learner's, theirs to keep or delete.
  withdrawn,
}

/// What kind of card the browser shows.
enum CardBrowserKind() {
  /// A front and its back.
  frontBack,

  /// A question with answers to choose from.
  multipleChoice,

  /// A word.
  vocabulary,

  /// Items to sort.
  matching,

  /// A region to point at on a map.
  map,

  /// A kanji or a kana.
  character;

  /// The kind of [content].
  static CardBrowserKind of(CardContent content) => switch (content.type) {
    CardType.multipleChoice when content.map != null => map,
    CardType.frontBack => frontBack,
    CardType.multipleChoice => multipleChoice,
    CardType.vocabulary => vocabulary,
    CardType.matching => matching,
    CardType.character => character,
  };
}

/// What the filters of flashcards come to: a kind, a tag and states (none:
/// any).
typedef CardFilterChoice = ({
  CardBrowserKind? kind,
  String? tagId,
  Set<CardStatus> states,
});

/// No filter at all.
const CardFilterChoice noCardFilterChoice = (
  kind: null,
  tagId: null,
  states: <CardStatus>{},
);

/// How many of [choice]'s filters narrow: what the filter button counts.
int narrowingCount(CardFilterChoice choice) =>
    (choice.kind == null ? 0 : 1) +
    (choice.tagId == null ? 0 : 1) +
    choice.states.length;

/// What the browser shows of the cards: those its `query` finds, of its
/// `kind` (any when null), with the tag `tagId` (any when null), and in any
/// of its `states` (any state when empty).
typedef CardBrowserFilter = ({
  String query,
  CardBrowserKind? kind,
  String? tagId,
  Set<CardStatus> states,
});

/// No filter: every card.
const CardBrowserFilter noCardFilter = (
  query: '',
  kind: null,
  tagId: null,
  states: {},
);

/// A card as the browser holds it: with the studyset it is in, its tags and
/// its schedule.
typedef BrowsedCard = ({
  Card card,
  String studysetId,
  List<Tag> tags,
  CardSchedule? schedule,
});

/// What a search looks through in [card]: its front and back, a word's
/// reading, meanings and senses, a kanji's readings, a choice's answers,
/// its hints and explanation, and the names of its [tags]; folded as
/// [searchFolded] does (a kun reading's okurigana dot left out, so
/// `たべる` finds た.べる).
String searchTextOf(Card card, List<Tag> tags) {
  final content = card.content;
  return searchableText(
    [
      content.front.plainText,
      content.back.plainText,
      content.reading,
      ...content.meanings,
      ...content.onReadings,
      for (final reading in content.kunReadings) reading.replaceAll('.', ''),
      for (final sense in content.senses) ...sense.glosses,
      for (final answer in content.answers) answer.content.plainText,
      for (final hint in content.hints) hint.plainText,
      ?content.explanation?.plainText,
      for (final tag in tags) tag.name,
    ].join('\n'),
  );
}

/// [text] as a card's search text holds it: folded ([searchFolded]), and
/// where it has German's umlauts, folded once more with them written out,
/// so `maedchen` finds Mädchen as `madchen` does. Written out on the card's
/// side, not the query's: a query's own `ue` stays as typed, and `blue`
/// doesn't find blunt, nor Spanish `que` aquí.
String searchableText(String text) {
  final folded = searchFolded(text);
  final lower = text.toLowerCase();
  if (!lower.contains(_umlaut)) {
    return folded;
  }
  final written = lower
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue');
  return '$folded\n${searchFolded(written)}';
}

final _umlaut = RegExp('[äöü]');

/// [text] as searches compare it and A–Z orders it: in lower case,
/// katakana as hiragana, without accents and tone marks (Latin and Greek
/// letters, pinyin's vowels), ß as ss and Greek's final sigma as σ; so
/// テレビ is found by てれび, Tokyo by tokyo, Straße by strasse, σπίτι by
/// σπιτι and 学习's xué xí by xue xi, and Ärger sorts among the a's.
String searchFolded(String text) {
  final out = StringBuffer();
  for (final rune in katakanaToHiragana(
    text.toLowerCase().replaceAll('ß', 'ss').replaceAll('ς', 'σ'),
  ).runes) {
    final char = String.fromCharCode(rune);
    out.write(_bare[char] ?? char);
  }
  return out.toString();
}

/// Each accented letter (lower case) and its bare one.
final _bare = {
  for (final (accented, bare) in const [
    ('àáâãäåāăąǎ', 'a'),
    ('çćĉċč', 'c'),
    ('ďđ', 'd'),
    ('èéêëēĕėęě', 'e'),
    ('ĝğġģ', 'g'),
    ('ĥħ', 'h'),
    ('ìíîïĩīĭįıǐ', 'i'),
    ('ĵ', 'j'),
    ('ķ', 'k'),
    ('ĺļľŀł', 'l'),
    ('ñńņňŉ', 'n'),
    ('òóôõöøōŏőǒ', 'o'),
    ('ŕŗř', 'r'),
    ('śŝşšș', 's'),
    ('ţťŧț', 't'),
    ('ùúûüũūŭůűųǔǖǘǚǜ', 'u'),
    ('ŵ', 'w'),
    ('ýÿŷ', 'y'),
    ('źżž', 'z'),
    ('άἀἁἄἅὰᾶ', 'α'),
    ('έἐἑἔἕὲ', 'ε'),
    ('ήἠἡἤἥὴῆ', 'η'),
    ('ίϊΐἰἱἴἵὶῖ', 'ι'),
    ('όὀὁὄὅὸ', 'ο'),
    ('ύϋΰὐὑὔὕὺῦ', 'υ'),
    ('ώὠὡὤὥὼῶ', 'ω'),
    ('ῥ', 'ρ'),
  ])
    for (final char in accented.split('')) char: bare,
};

/// What tells the cards holding [query] by their search text
/// ([searchTextOf]): as typed (German's umlauts written out or not, see
/// [searchableText]), or romaji typed for its kana (`taberu` finds たべる);
/// null for a blank query, which every card matches, so no search text is
/// needed. The query is folded once, not once a card.
bool Function(String searchText)? queryMatcher(String query) {
  final typed = searchFolded(query.trim());
  if (typed.isEmpty) {
    return null;
  }
  final kana = romajiToHiragana(typed, finished: true);
  return (searchText) =>
      searchText.contains(typed) || searchText.contains(kana);
}

/// Whether a card whose [searchText] is [searchTextOf] holds [query], as
/// [queryMatcher] tells it.
bool matchesQuery(String searchText, String query) =>
    queryMatcher(query)?.call(searchText) ?? true;

/// Whether [card] is in [state] at [now], the local day having begun at
/// [startOfToday].
bool isInState(
  BrowsedCard card,
  CardStatus state, {
  required DateTime now,
  required DateTime startOfToday,
}) {
  final schedule = card.schedule;
  return switch (state) {
    CardStatus.fresh => schedule == null || schedule.isNew,
    CardStatus.learning => schedule?.isLearning ?? false,
    CardStatus.due => switch (schedule?.due) {
      final due? => !due.isAfter(now),
      null => false,
    },
    CardStatus.buried => card.card.isBuried(startOfToday),
    CardStatus.reported => card.card.content.report != null,
    CardStatus.withdrawn => card.card.content.published?.withdrawn ?? false,
  };
}

/// The key A–Z orders [card] by: its reading where it has one, else its
/// front, folded as [searchFolded] folds it.
String alphabeticKeyOf(Card card) {
  final content = card.content;
  return searchFolded(
    content.reading.trim().isNotEmpty
        ? content.reading
        : content.front.plainText.trim(),
  );
}

/// [cards], given in the studysets' own order, as [sort] orders them: A–Z
/// by [alphabeticKey], worked out once a card rather than for each
/// comparison (thousands of cards took hundreds of thousands).
List<BrowsedCard> sortedCards(
  List<BrowsedCard> cards,
  CardBrowserSort sort, {
  String Function(Card card) alphabeticKey = alphabeticKeyOf,
}) {
  Map<String, String> alphabetic() => {
    for (final each in cards) each.card.id: alphabeticKey(each.card),
  };

  return switch (sort) {
    CardBrowserSort.manual => cards,
    // Ids are UUID v7: they sort by when the card was made.
    CardBrowserSort.newest => [
      ...cards,
    ]..sort((a, b) => b.card.id.compareTo(a.card.id)),
    CardBrowserSort.oldest => [
      ...cards,
    ]..sort((a, b) => a.card.id.compareTo(b.card.id)),
    CardBrowserSort.alphabetical => switch (alphabetic()) {
      final keys =>
        [...cards]..sort(
          (a, b) => switch (keys[a.card.id]!.compareTo(keys[b.card.id]!)) {
            0 => a.card.id.compareTo(b.card.id),
            final order => order,
          },
        ),
    },
    CardBrowserSort.due =>
      [...cards]..sort(
        (a, b) => switch ((a.schedule?.due, b.schedule?.due)) {
          (final x?, final y?) when x != y => x.compareTo(y),
          (_?, null) => -1,
          (null, _?) => 1,
          _ => a.card.id.compareTo(b.card.id),
        },
      ),
  };
}
