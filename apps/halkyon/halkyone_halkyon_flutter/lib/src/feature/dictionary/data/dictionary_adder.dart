import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

/// What adding entries came to: how many became cards, and how many the
/// studyset held already.
typedef DictionaryAdded = ({int added, int skipped});

/// Adds dictionary entries to a studyset as cards (vocabulary for a word, a
/// character card for a character), each once in the studyset and
/// everything inside it, archived topics too (decided 2026-10-16: a word a
/// topic holds is held, so the studyset of a language's levels never gets
/// its N3 word again): an entry a card there was made from already is left
/// out. New cards go where the person chose for the studyset, one of its
/// topics, or into the studyset itself. Each card is tagged with the
/// entry's [DictionaryItem.tagNames]: a word's JLPT level and word class, a
/// character's level, school grade or script.
///
/// Adds run one at a time, so two at once (a word tapped twice, a word
/// while a level is added) never make the same card twice. Which entries a
/// studyset holds is read once, then kept as words are added: reading every
/// card for each word would take seconds in a studyset of thousands.
class DictionaryAdder(
  final CardRepository _cards,
  final TagRepository _tags,
  final StudysetRepository _studysets,
  final SettingsRepository _settings,
) {
  final _queue = SerialQueue();

  /// The cards of each studyset and inside it made from dictionary
  /// entries, by their entry, as read once and added to since.
  final _held = <String, Map<DictionaryRef, String>>{};

  /// The dictionary entries the cards of [studysetId] and everything inside
  /// it were made from.
  Future<Set<DictionaryRef>> entriesIn(String studysetId) =>
      _queue.run(() async => {...(await _heldIn(studysetId)).keys});

  /// The cards of [studysetId] and everything inside it made from
  /// dictionary entries, by their entry: which words it holds, and the
  /// cards to read how far each is learnt from, in one read of the cards.
  Future<Map<DictionaryRef, String>> heldIn(String studysetId) =>
      _queue.run(() async => {...await _heldIn(studysetId)});

  Future<Map<DictionaryRef, String>> _heldIn(String studysetId) async =>
      _held[studysetId] ??= {
        for (final card in await _cards.cardsIn(
          await _studysets.subtree(studysetId),
        ))
          ?card.content.entry: card.id,
      };

  /// The studysets words added from [studysetId] may go to: it and every
  /// topic inside it but archived ones, in the order of the tree.
  Future<List<Studyset>> destinationsOf(String studysetId) async {
    final all = await _studysets.all();
    final byId = {for (final studyset in all) studyset.id: studyset};
    final studied = studiedIn(studysetId, all);
    return [
      for (final id in studied.isEmpty ? [studysetId] : studied) ?byId[id],
    ];
  }

  /// Where words added from [studysetId] go: the studyset chosen for it
  /// while it is one of [destinationsOf], else the studyset itself.
  Future<String> destinationOf(String studysetId) async {
    final chosen = (await _settings.read()).addDestinationOf(studysetId);
    if (chosen == null) {
      return studysetId;
    }
    return (await destinationsOf(studysetId)).any((each) => each.id == chosen)
        ? chosen
        : studysetId;
  }

  /// Sends words added from [studysetId] to [destinationId] from now on, a
  /// choice that follows the person to their other devices.
  Future<void> chooseDestination(String studysetId, String destinationId) =>
      _settings.update(
        (settings) => settings.withAddDestination(studysetId, destinationId),
      );

  /// Gives every card of [studysetId] and inside it made from one of
  /// [entries] the tag [tag] made for Jellyfin (the one standing for what
  /// it stands for, whatever it is called now): the words of an episode the
  /// studyset held before it was watched too. The tag as something refers
  /// to it.
  Future<TagRef> tagHeld(
    String studysetId,
    Set<DictionaryRef> entries,
    ({String name, JellyfinTagId? id}) tag,
  ) => _queue.run(() async {
    final tagId = await _tags.create(
      tag.name,
      fromJellyfin: true,
      jellyfinId: tag.id,
    );
    await _tags.addTags({
      for (final card in await _cards.cardsIn(
        await _studysets.subtree(studysetId),
      ))
        if (entries.contains(card.content.entry)) card.id: {tagId},
    });
    return (
      id: tagId,
      name: (await _tags.read()).byId(tagId)?.name ?? tidyTagName(tag.name),
    );
  });

  /// Adds [words] to [studysetId], at the end of where its words go, in
  /// their order; each card also tagged [jellyfinTags], tags made for
  /// Jellyfin (the show and the episode, or the artist and the song, a word
  /// was met in), each the one standing for what it stands for, whatever
  /// it is called now.
  Future<DictionaryAdded> add(
    String studysetId,
    List<DictionaryItem> words, {
    List<({String name, JellyfinTagId? id})> jellyfinTags = const [],
  }) => _queue.run(() => _add(studysetId, words, jellyfinTags));

  Future<DictionaryAdded> _add(
    String studysetId,
    List<DictionaryItem> words,
    List<({String name, JellyfinTagId? id})> jellyfinTags,
  ) async {
    final there = await _heldIn(studysetId);
    final fresh = [
      for (final word in words)
        if (!there.containsKey(word.ref)) word,
    ];
    // Each word once, also when it comes twice.
    final once = <DictionaryRef>{};
    fresh.retainWhere((word) => once.add(word.ref));
    if (fresh.isEmpty) {
      return (added: 0, skipped: words.length);
    }
    final ids = await _cards.createAll(await destinationOf(studysetId), [
      for (final word in fresh) word.card,
    ], origin: fresh.first.ref.source);
    // Held from here on, even should tagging them fail.
    there.addAll({
      for (final (index, word) in fresh.indexed) word.ref: ids[index],
    });

    // Every name at once: each tag read takes in every card's tags.
    await _tags.addTagsNamed(
      {
        for (final (index, word) in fresh.indexed)
          ids[index]: {
            ...word.tagNames,
            for (final tag in jellyfinTags) tag.name,
          },
      },
      fromJellyfin: {for (final tag in jellyfinTags) tag.name},
      jellyfinIds: {for (final tag in jellyfinTags) tag.name: ?tag.id},
    );
    return (added: fresh.length, skipped: words.length - fresh.length);
  }
}
