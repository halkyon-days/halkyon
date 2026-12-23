import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_llm/halkyone_llm.dart' show LlmImage;

/// What a question asked from the app can be about, and the parts of it
/// the person may send along (decided 2026-10-10): offered as chips, none
/// chosen, so only what matters is sent and no more. A web search takes
/// only those [AssistantPart.searchable].
sealed class const AssistantTopic() {
  /// The parts that can go along, in the order offered.
  List<AssistantPart> get parts;

  /// The studyset asked on, which an assistant's scope may reach from
  /// (ADR 0021, D7); null on Home and in the Library.
  String? get studysetId;

  /// The studysets the parts [chosen] come from, for the warning before a
  /// private one's go to a model (D9).
  Set<String> partsFrom(Iterable<AssistantPart> chosen);
}

/// The person's learning as a whole: asked on Home or in the Library.
/// Nothing to send along.
final class const AssistantTopicLearning() extends AssistantTopic {
  @override
  List<AssistantPart> get parts => const [];

  @override
  String? get studysetId => null;

  @override
  Set<String> partsFrom(Iterable<AssistantPart> chosen) => const {};
}

/// One studyset, asked on its screen: its name, and its description where
/// it has one.
final class const AssistantTopicStudyset({
  /// Its id.
  required final String id,

  /// Its title.
  required final String title,

  /// Its description.
  final RichContent? description,
}) extends AssistantTopic {
  @override
  String get studysetId => id;

  @override
  Set<String> partsFrom(Iterable<AssistantPart> chosen) => {
    if (chosen.isNotEmpty) id,
  };

  @override
  List<AssistantPart> get parts => [
    AssistantPart(kind: AssistantPartKind.studyset, text: title),
    if (description?.plainText.trim() case final text? when text.isNotEmpty)
      AssistantPart(kind: AssistantPartKind.description, text: text),
  ];
}

/// The card being studied, asked during a session: its front, its back,
/// each hint, its explanation, and the studyset's name.
final class const AssistantTopicCard({
  /// The studyset being studied.
  @override required final String studysetId,

  /// Its title.
  required final String studysetTitle,

  /// The studyset the card is in: the one studied, or one inside it.
  required final String cardStudysetId,

  /// The card.
  required final CardContent card,
}) extends AssistantTopic {
  /// The studied studyset's name comes from it, the rest from the card's.
  @override
  Set<String> partsFrom(Iterable<AssistantPart> chosen) => {
    for (final part in chosen)
      if (part.kind == AssistantPartKind.studyset)
        studysetId
      else
        cardStudysetId,
  };

  @override
  List<AssistantPart> get parts => [
    if (cardFrontText(card) case final front when front.isNotEmpty)
      AssistantPart(kind: AssistantPartKind.front, text: front),
    if (cardBackText(card) case final back when back.isNotEmpty)
      AssistantPart(kind: AssistantPartKind.back, text: back),
    for (final (index, hint) in card.hints.indexed)
      if (hint.plainText.trim() case final text when text.isNotEmpty)
        AssistantPart(
          kind: AssistantPartKind.hint,
          text: text,
          number: index + 1,
        ),
    if (card.explanation?.plainText.trim() case final text?
        when text.isNotEmpty)
      AssistantPart(kind: AssistantPartKind.explanation, text: text),
    for (final (index, id) in cardImageIds(card).indexed)
      AssistantPart(kind: AssistantPartKind.image, text: id, number: index + 1),
    AssistantPart(kind: AssistantPartKind.studyset, text: studysetTitle),
  ];
}

/// What a part of a topic is.
enum AssistantPartKind() {
  front,
  back,
  hint,
  explanation,
  studyset,
  description,

  /// An image on a card, by its asset row (D12): offered only to an
  /// assistant that reads images, and sent as the image itself.
  image,

  /// A file the person attached with + (D67): a text read from it, or an
  /// image sent as itself to an assistant that reads images.
  file,
}

/// A part of a topic that can go along with a question: its [kind] and its
/// [text], cut to [maxLength].
final class const AssistantPart({
  /// What it is.
  required final AssistantPartKind kind,

  /// Its text, as sent.
  required final String text,

  /// A hint's or an image's number, from 1.
  final int? number,

  /// An attached file's name.
  final String? name,

  /// An attached image, as sent; null for every other part, and for an
  /// attached image once its turn is kept (images aren't).
  final LlmImage? image,
}) with Equatable {
  /// How long a part's text may be when sent: enough for a sentence or
  /// two, not a chapter.
  static const maxLength = 600;

  /// How long an attached file's text may be when sent: a chapter, not a
  /// book (D67), so that a turn stays small enough to keep and to send
  /// again with every follow-up.
  static const maxFileLength = 20000;

  /// Whether a web search takes it: a card's text does, the studyset's name
  /// and description don't (they would only narrow the results wrongly).
  bool get searchable =>
      kind != AssistantPartKind.studyset &&
      kind != AssistantPartKind.description &&
      kind != AssistantPartKind.image &&
      kind != AssistantPartKind.file;

  /// [text] as sent, cut to [maxLength], an attached file's to
  /// [maxFileLength].
  String get sent {
    final max = kind == AssistantPartKind.file ? maxFileLength : maxLength;
    return text.length <= max ? text : '${text.substring(0, max - 1)}…';
  }

  @override
  List<Object?> get props => [kind, text, number, name, image];
}

/// What a web search looks for: [question], then the text of each part
/// [chosen] that a search takes.
String searchQuery(String question, List<AssistantPart> chosen) => [
  question.trim(),
  for (final part in chosen)
    if (part.searchable) part.sent,
].where((text) => text.isNotEmpty).join(' ');

/// The images [card] shows, by their asset rows, in order and each once:
/// on its front, its back, its hints and its explanation.
List<String> cardImageIds(CardContent card) => {
  ...card.front.imageIds,
  ...card.back.imageIds,
  for (final hint in card.hints) ...hint.imageIds,
  ...?card.explanation?.imageIds,
}.toList();

/// What [card] asks, as plain text: its front, question, expression, or
/// what to sort.
String cardFrontText(CardContent card) => card.front.plainText.trim();

/// What [card] answers, as plain text, a line each: the back, a word's
/// reading and meanings, a kanji's readings, the right answers. The hints
/// and the explanation are parts of their own.
String cardBackText(CardContent card) => [
  card.back.plainText,
  card.reading,
  card.onReadings.join('、'),
  card.kunReadings.join('、'),
  card.meanings.join('; '),
  for (final answer in card.answers)
    if (answer.correct) answer.content.plainText,
].map((text) => text.trim()).where((text) => text.isNotEmpty).join('\n');
