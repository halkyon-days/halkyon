/// What the reading companion's right-click menu hands its sidebar
/// (Halkyon's ADR 0047, D6, step 4a): the text selected on a page, where it
/// goes, and the page's address and title, as the browser gives them with
/// the click, so no site is read and no permission asked for. Kept in the
/// browser's session storage under [sentPassageKey], where the sidebar takes
/// it, whether it was open already or opens with the click. Pure Dart,
/// shared by the background script and the sidebar.
library;

/// The session storage's key the passage sent last is kept under.
const sentPassageKey = 'sentPassage';

/// Where text sent from a page goes.
enum SentTarget() {
  /// A flashcard's question, its front.
  question,

  /// A flashcard's answer, its back.
  answer,

  /// A note.
  note,
}

/// Text sent from a page.
final class const SentPassage({
  /// Unique among those sent, so that the sidebar takes each once.
  required final String id,

  /// Where it goes.
  required final SentTarget target,

  /// The text selected, as the browser gives it.
  required final String text,

  /// The page's address.
  required final String address,

  /// The page's title, where the browser gave one.
  final String? title,
}) {
  /// [json] as [toJson] wrote it; null for anything else, an address that
  /// isn't http(s) among it.
  static SentPassage? fromJson(Object? json) => switch (json) {
    {
      'id': final String id,
      'target': final String target,
      'text': final String text,
      'address': final String address,
    }
        when _isWeb(address) &&
            SentTarget.values.any((each) => each.name == target) =>
      SentPassage(
        id: id,
        target: SentTarget.values.byName(target),
        text: text,
        address: address,
        title: switch (json['title']) {
          final String title when title.trim().isNotEmpty => title.trim(),
          _ => null,
        },
      ),
    _ => null,
  };

  /// As session storage keeps it.
  Map<String, Object?> toJson() => {
    'id': id,
    'target': target.name,
    'text': text,
    'address': address,
    'title': title,
  };

  @override
  bool operator ==(Object other) =>
      other is SentPassage &&
      other.id == id &&
      other.target == target &&
      other.text == text &&
      other.address == address &&
      other.title == title;

  @override
  int get hashCode => Object.hash(id, target, text, address, title);
}

bool _isWeb(String address) {
  final uri = Uri.tryParse(address);
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty;
}

/// The right-click menu's items in the language [languageTag] names (the
/// browser's, `navigator.language`): German, else English. The background
/// script has no Flutter, so no app texts; these few are its own.
Map<SentTarget, String> menuTitles(String languageTag) =>
    languageTag.toLowerCase().startsWith('de')
    ? const {
        SentTarget.question: 'An die Frage senden',
        SentTarget.answer: 'An die Antwort senden',
        SentTarget.note: 'An die Notiz senden',
      }
    : const {
        SentTarget.question: 'Send to question',
        SentTarget.answer: 'Send to answer',
        SentTarget.note: 'Send to note',
      };
