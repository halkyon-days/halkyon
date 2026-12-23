import 'package:flutter/services.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/math_view.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Edits a formula in LaTeX in the whole window, previewed as it is typed,
/// with buttons for its usual pieces. Completes with the formula once saved
/// (Ctrl+Enter saves too), or with null when left without saving.
Future<String?> editFormula(
  BuildContext context, {
  required String initial,

  /// The app bar's title, saying what is being written.
  required String title,
}) => Navigator.of(context).push<String>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (context) => _FormulaScreen(initial: initial, title: title),
  ),
);

/// A piece of LaTeX a button puts in: `#` marks where what is selected goes,
/// or the caret when nothing is.
typedef _Snippet = ({String latex, String label});

/// The buttons, in groups: structures, big operators, symbols, layout.
const List<List<_Snippet>> _snippets = [
  [
    (latex: r'\frac{#}{}', label: r'\frac{a}{b}'),
    (latex: r'\sqrt{#}', label: r'\sqrt{x}'),
    (latex: r'\sqrt[]{#}', label: r'\sqrt[n]{x}'),
    (latex: '{#}^{}', label: 'x^{n}'),
    (latex: '{#}_{}', label: 'x_{i}'),
  ],
  [
    (latex: r'\sum_{#}^{}', label: r'\sum'),
    (latex: r'\prod_{#}^{}', label: r'\prod'),
    (latex: r'\int_{#}^{}', label: r'\int'),
    (latex: r'\lim_{# \to }', label: r'\lim'),
  ],
  [
    (latex: r'\times #', label: r'\times'),
    (latex: r'\cdot #', label: r'\cdot'),
    (latex: r'\pm #', label: r'\pm'),
    (latex: r'\to #', label: r'\to'),
    (latex: r'\infty #', label: r'\infty'),
    (latex: r'\pi #', label: r'\pi'),
    (latex: r'\ne #', label: r'\ne'),
    (latex: r'\le #', label: r'\le'),
    (latex: r'\ge #', label: r'\ge'),
  ],
  [
    (latex: r'\begin{aligned}#\end{aligned}', label: r'\text{aligned}'),
    (latex: r'\begin{cases}#\end{cases}', label: r'\text{cases}'),
    (latex: r'\begin{pmatrix}#\end{pmatrix}', label: r'\text{matrix}'),
    (latex: r' \\ #', label: r'\text{new line}'),
  ],
];

class const _FormulaScreen({
  required final String initial,
  required final String title,
}) extends StatefulWidget {
  @override
  State<_FormulaScreen> createState() => _FormulaScreenState();
}

class _FormulaScreenState() extends State<_FormulaScreen> {
  late final _field = TextEditingController(text: widget.initial)
    ..addListener(() => setState(() {}));
  final _focus = FocusNode();

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_field.text);

  /// Puts [snippet] in place of the selection, the selection where its `#`
  /// is; the caret then goes into its next empty group when there was a
  /// selection, else to where the `#` was.
  void _insert(_Snippet snippet) {
    final value = _field.value;
    final selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    final selected = selection.textInside(value.text);
    final hash = snippet.latex.indexOf('#');
    final inserted = snippet.latex.replaceFirst('#', selected);
    final emptyGroup = selected.isEmpty
        ? -1
        : inserted.indexOf('{}', hash + selected.length);
    final caret =
        selection.start +
        (emptyGroup >= 0 ? emptyGroup + 1 : hash + selected.length);
    _field.value = TextEditingValue(
      text: value.text.replaceRange(selection.start, selection.end, inserted),
      selection: TextSelection.collapsed(offset: caret),
    );
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final formula = _field.text;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilledButton(
                onPressed: _save,
                child: Text(l10n.commonSave),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: readableContentMaxWidth,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        l10n.formulaPreview,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(minHeight: 64),
                        padding: const EdgeInsets.all(12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: formula.trim().isEmpty
                            ? Text(
                                l10n.formulaPreviewEmpty,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              )
                            : MathView(formula: formula),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        maxLength: TextLimits.passage,
                        buildCounter: nearLimitCounter,
                        controller: _field,
                        focusNode: _focus,
                        autofocus: true,
                        minLines: 3,
                        maxLines: null,
                        style: const TextStyle(fontFamily: appMonoFontFamily),
                        decoration: InputDecoration(
                          labelText: l10n.formulaLatex,
                          // LaTeX reads the same in every language.
                          hintText: r'\frac{a}{b} = c^2',
                          helperText: l10n.formulaLatexHelper,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant),
            _SnippetBar(onSnippet: _insert),
          ],
        ),
      ),
    );
  }
}

/// The snippets' buttons, scrolling sideways, each showing what it writes.
class const _SnippetBar({required final ValueChanged<_Snippet> onSnippet})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            for (final (index, group) in _snippets.indexed) ...[
              if (index > 0)
                SizedBox(
                  height: 24,
                  child: VerticalDivider(
                    width: 12,
                    color: colors.outlineVariant,
                  ),
                ),
              for (final snippet in group)
                Tooltip(
                  message: snippet.label,
                  child: TextButton(
                    onPressed: () => onSnippet(snippet),
                    child: Math.tex(
                      snippet.label,
                      textStyle: TextStyle(color: colors.onSurface),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
