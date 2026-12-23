import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/hangul.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

// How a card is studied under the person's study options, the same for a
// session and for what the library counts as due: each way of studying a
// card has a schedule of its own (ADR 0004).

/// What of a card's content decides how it is studied, whatever the study
/// options: its type, and whether its front holds a script whose strokes are
/// drawn (Han characters, kana, Hangul). Kept on the device by each card's
/// revision, so the progress counts a card without reading it (ADR 0081,
/// D3).
typedef CardStudyFacts = ({CardType type, bool drawnFront});

/// The study facts of a card with [content].
CardStudyFacts studyFactsOf(CardContent content) =>
    (type: content.type, drawnFront: hasDrawnScript(content.front.plainText));

/// Whether a card with [content] is written by hand under [options]: a
/// character, or a word with a front, while the person writes them, in a
/// script whose strokes are drawn (Han characters, kana, Hangul); a word
/// of an alphabet (German, Greek) is studied as typed.
bool writtenByHand(CardContent content, StudyOptions options) =>
    _byHand(studyFactsOf(content), options);

/// Whether a card with [content] asks its back under [options].
bool asksBack(CardContent content, StudyOptions options) =>
    _backFirst(studyFactsOf(content), options);

/// The schedule a card with [content] is studied on under [options]:
/// written by hand, back first, or front first. Cramming moves no schedule
/// and has none of its own.
StudyMode scheduleModeOf(CardContent content, StudyOptions options) =>
    studyModeOf(studyFactsOf(content), options);

/// The schedule a card of [facts] is studied on under [options], as
/// [scheduleModeOf] its content.
StudyMode studyModeOf(CardStudyFacts facts, StudyOptions options) =>
    _byHand(facts, options)
    ? StudyMode.write
    : _backFirst(facts, options)
    ? StudyMode.reverse
    : StudyMode.review;

// A word with a front: a front holding a drawn script is never blank.
bool _byHand(CardStudyFacts facts, StudyOptions options) =>
    options.writeByHand &&
    (facts.type == CardType.character || facts.type == CardType.vocabulary) &&
    facts.drawnFront;

bool _backFirst(CardStudyFacts facts, StudyOptions options) =>
    options.backFirst &&
    !_byHand(facts, options) &&
    (facts.type == CardType.frontBack || facts.type == CardType.vocabulary);
