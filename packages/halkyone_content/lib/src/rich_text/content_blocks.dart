// The blocks of ours in rich text, beyond the editor's own: their types and
// the attributes they keep, in the editor's document JSON. Pure Dart, so
// `RichContent` and the server read them as the editor writes them.
//
// Every block keeps its type for good: content with a type an app doesn't
// know stays as it is there, shown as needing a newer app.

/// A sound: the person's file at `url` (`assetUrl`), played on a tap.
const audioBlockType = 'audio';

/// On text within a line: its furigana (ruby), the reading of the text it
/// is on (`かんじ` on `漢字`), shown above it.
const rubyKey = 'ruby';

/// On the editor's own `image` block: the id of the PDF a screenshot was
/// taken from; missing for any other image.
const imagePdfKey = 'pdf';

/// On the editor's own `image` block: the page of that PDF, from 1.
const imagePageKey = 'page';

/// A boxed aside of a kind (a note, a tip, a warning…), holding blocks of
/// its own as children.
const calloutBlockType = 'callout';

/// The callout's kind, one of [calloutKinds]; any other reads as `note`.
const calloutKindKey = 'kind';

/// The callout's title; empty or missing for its kind's name.
const calloutTitleKey = 'title';

/// Whether the callout starts folded, its blocks hidden until opened.
const calloutFoldedKey = 'folded';

/// The kinds of callouts, in the order they are offered.
const calloutKinds = [
  'note',
  'info',
  'tip',
  'success',
  'question',
  'warning',
  'danger',
  'quote',
];

/// Text hidden until it is revealed, in the block's own `delta`.
const spoilerBlockType = 'spoiler';

/// A formula set on its own line.
const mathBlockType = 'math';

/// The formula in LaTeX, of a [mathBlockType] block.
const mathFormulaKey = 'formula';

/// The text mark of a formula within a line: its text is the LaTeX.
const inlineMathKey = 'math';

/// Code of one or more lines, in the block's own `delta` (Halkyon's ADR 0062,
/// D2), so an app that doesn't know the block still counts its text; formats
/// on it mean nothing.
const codeBlockType = 'code';

/// The language of a [codeBlockType] block (`codeLanguageOf`); missing for
/// none.
const codeLanguageKey = 'language';

/// A YouTube video, played only once someone asks for it.
const youtubeBlockType = 'youtube';

/// The video's id: the 11 characters YouTube names it by.
const youtubeVideoKey = 'video';

/// Where the video starts, in whole seconds; missing for its beginning.
const youtubeStartKey = 'start';

/// The caption shown in place of the video; optional.
const youtubeCaptionKey = 'caption';

/// A button starting a study session of a studyset's cards.
const studyButtonBlockType = 'study_button';

/// The id of the studyset studied.
const studyButtonStudysetKey = 'studyset';

/// The id of the tag whose cards alone are studied; missing for all.
const studyButtonTagKey = 'tag';

/// The name of that tag, to find it by once its id is gone (a tag folded
/// into another of its name).
const studyButtonTagNameKey = 'tagName';

/// The button's label; empty or missing for a plain "Study".
const studyButtonLabelKey = 'label';

/// Whether the studyset's topics are studied too; true when missing.
const studyButtonTopicsKey = 'topics';

/// Whether front/back and vocabulary cards ask their back first.
const studyButtonBackFirstKey = 'backFirst';
