import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_face.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The most answers a multiple-choice card has.
const maxAnswers = 6;

/// A card's answer side: one answer makes a front/back card; "Add answer",
/// below it while it is being written, turns it into a multiple-choice card
/// of up to [maxAnswers], each marked right or wrong, at least one right.
/// The first answer stays; the others can go. An answer added opens to be
/// written.
class const AnswersEditor({
  /// The answers, at least one.
  required final List<CardAnswer> answers,

  /// Called with the answers after every change.
  required final ValueChanged<List<CardAnswer>> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<AnswersEditor> createState() => _AnswersEditorState();
}

class _AnswersEditorState() extends State<AnswersEditor> {
  /// Where the answer last added is, which opens to be written.
  int? _added;

  void _add() {
    final answers = widget.answers;
    setState(() => _added = answers.length);
    widget.onChanged([
      // A front/back card's answer is the right one.
      if (answers.length == 1)
        answers.single.copyWith(correct: true)
      else
        ...answers,
      CardAnswer(content: RichContent.empty()),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final answers = widget.answers;
    final onChanged = widget.onChanged;
    final rightOnes = answers.where((answer) => answer.correct).length;
    final add = answers.length < maxAnswers
        ? Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextButton.icon(
                onPressed: _add,
                icon: const Icon(LucideIcons.plus, size: 16),
                label: Text(l10n.composerAddAnswer),
              ),
            ),
          )
        : null;
    if (answers.length == 1) {
      return CardFace(
        key: const ValueKey('answer-0'),
        content: answers.single.content,
        placeholder: l10n.composerAddAnswer,
        title: l10n.composerLabelBack,
        grammar: GrammarLanguage.back,
        onChanged: (content) =>
            onChanged([CardAnswer(content: content, correct: true)]),
        // Part of the open field, so pressing it doesn't close it first.
        footer: add,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, answer) in answers.indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          _AnswerCard(
            key: ValueKey('answer-$i'),
            answer: answer,
            // The last right answer can't turn wrong: one stays right.
            canTurnWrong: !(answer.correct && rightOnes <= 1),
            canRemove: i > 0,
            // Read as it is first built: the answer added, once it has come
            // back with the others.
            startExpanded: i == _added,
            onChanged: (changed) => onChanged([...answers]..[i] = changed),
            onRemove: () => onChanged([...answers]..removeAt(i)),
          ),
        ],
        ?add,
      ],
    );
  }
}

/// One answer of a multiple-choice card, framed in green while right and
/// red while wrong: above its content, its label and switch say which, and
/// all but the first can go.
class const _AnswerCard({
  required final CardAnswer answer,
  required final bool canTurnWrong,
  required final bool canRemove,
  required final bool startExpanded,
  required final ValueChanged<CardAnswer> onChanged,
  required final VoidCallback onRemove,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final right = theme.extras.success;
    final wrong = theme.colorScheme.error;
    final accent = answer.correct ? right : wrong;
    return CardFace(
      content: answer.content,
      placeholder: l10n.composerAddAnswer,
      title: answer.correct
          ? l10n.composerCorrectAnswer
          : l10n.composerWrongAnswer,
      startExpanded: startExpanded,
      accent: accent,
      grammar: GrammarLanguage.back,
      onChanged: (content) => onChanged(answer.copyWith(content: content)),
      header: Row(
        children: [
          SizedBox(
            // The switches line up whatever the label's length.
            width: 140,
            child: CutText(
              answer.correct
                  ? l10n.composerCorrectAnswer
                  : l10n.composerWrongAnswer,
              maxLines: 1,
              style: theme.textTheme.labelLarge?.copyWith(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch(
            value: answer.correct,
            // Kept enabled, so it keeps its colours; turning the last right
            // answer wrong says why it stays right.
            onChanged: (correct) {
              if (correct || canTurnWrong) {
                onChanged(answer.copyWith(correct: correct));
              } else {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(content: Text(l10n.composerOneAnswerRight)),
                  );
              }
            },
            activeThumbColor: right,
            inactiveThumbColor: wrong,
          ),
          const Spacer(),
          if (canRemove)
            IconButton(
              onPressed: onRemove,
              tooltip: l10n.composerRemoveAnswer,
              icon: const Icon(LucideIcons.x, size: 18),
            ),
        ],
      ),
    );
  }
}
