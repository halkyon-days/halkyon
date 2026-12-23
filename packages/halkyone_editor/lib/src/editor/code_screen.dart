import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/services.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_editor/src/editor/code_colours.dart';
import 'package:halkyone_editor/src/editor/code_controller.dart';
import 'package:halkyone_editor/src/editor/code_typing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Code as it is written: its text and its language, if it has one.
typedef Code = ({String text, String? language});

/// Lays [code] out as its language's tools do (Halkyon's ADR 0062, D11);
/// throws a [CodeFormatException] for code that doesn't parse.
typedef CodeFormatter = Future<String> Function(String code);

/// Code a [CodeFormatter] couldn't lay out, and where.
final class const CodeFormatException(final String message)
    implements Exception {
  @override
  String toString() => message;
}

/// How code is laid out below it, by language (`go`): Ctrl+S on the code
/// screen lays its code out, then saves (Halkyon's ADR 0062, D11).
class const CodeFormatters({
  required final Map<String, CodeFormatter> byLanguage,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Those around [context]; none outside them.
  static Map<String, CodeFormatter> of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<CodeFormatters>()
          ?.byLanguage ??
      const {};

  @override
  bool updateShouldNotify(CodeFormatters oldWidget) =>
      !mapEquals(byLanguage, oldWidget.byLanguage);
}

/// The language new code blocks start in below it, where one can be kept
/// (Halkyon's ADR 0062, D10: a studyset and its topics); null for none. Once
/// another is chosen on the code screen, it offers to take its place,
/// handing it to [onChosen] to keep.
class const CodeDefaults({
  required final String? language,
  required final ValueChanged<String?> onChosen,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The one around [context], if any.
  static CodeDefaults? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CodeDefaults>();

  @override
  bool updateShouldNotify(CodeDefaults oldWidget) =>
      language != oldWidget.language || onChosen != oldWidget.onChosen;
}

/// Writes code in the whole window (Halkyon's ADR 0062, D3), away from what
/// the editor and keyboards do to words. Completes with it once saved
/// (Ctrl+Enter saves too), the blank lines at its end left out, or with null
/// when left, which asks first where something changed.
///
/// Where [CodeDefaults] are around [context], choosing another language
/// offers to make it theirs.
Future<Code?> editCode(BuildContext context, {required Code initial}) {
  // Read here: the screen's route lies outside them.
  final defaults = CodeDefaults.maybeOf(context);
  final formatters = CodeFormatters.of(context);
  return Navigator.of(context).push<Code>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => _CodeScreen(
        initial: initial,
        defaults: defaults,
        formatters: formatters,
      ),
    ),
  );
}

class const _CodeScreen({
  required final Code initial,
  required final CodeDefaults? defaults,
  required final Map<String, CodeFormatter> formatters,
}) extends StatefulWidget {
  @override
  State<_CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState() extends State<_CodeScreen> {
  // Opens at its beginning: the end of a long line is far off a phone.
  late final _field =
      CodeController(
          text: widget.initial.text,
          language: widget.initial.language,
        )
        ..selection = const TextSelection.collapsed(offset: 0)
        ..addListener(_changed);
  final _focus = FocusNode();
  final _sideways = ScrollController();
  final _down = ScrollController();
  late var _language = widget.initial.language;
  var _dirty = false;

  /// The language of new code blocks, as kept or as just taken.
  late var _default = widget.defaults?.language;

  /// Whether a language was chosen here: only then is it offered.
  var _picked = false;

  /// Why the code wasn't laid out, until it changes from [_unformatted].
  String? _notFormatted;
  String? _unformatted;

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    _sideways.dispose();
    _down.dispose();
    super.dispose();
  }

  void _changed() {
    // The caret moving notifies too: only a change of the text counts.
    if (_notFormatted != null && _field.text != _unformatted) {
      setState(() => _notFormatted = null);
    }
    final dirty =
        _field.text != widget.initial.text ||
        _language != widget.initial.language;
    if (dirty != _dirty) {
      setState(() => _dirty = dirty);
    }
  }

  void _save() => Navigator.of(
    context,
  ).pop<Code>((text: _field.text.trimRight(), language: _language));

  Future<void> _askToLeave() async {
    final l10n = HalkyonEditorLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.codeDiscardTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.codeKeep),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.codeDiscard),
          ),
        ],
      ),
    );
    if ((discard ?? false) && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _chooseLanguage() {
    final l10n = HalkyonEditorLocalizations.of(context);
    unawaited(
      showFilterChoiceSheet<String>(
        context,
        title: l10n.codeLanguage,
        choices: [
          (null, l10n.codeLanguageNone),
          // One it came with, though it isn't offered otherwise.
          if (widget.initial.language case final language?
              when !codeLanguages.containsKey(language))
            (language, language),
          for (final MapEntry(key: id, value: name) in codeLanguages.entries)
            (id, name),
        ],
        chosen: _language,
        onChanged: (language) {
          setState(() {
            _language = language;
            _picked = true;
          });
          _field.language = language;
          _changed();
        },
      ),
    );
  }

  CodeFormatter? get _formatter => switch (_language) {
    null => null,
    final language => widget.formatters[language],
  };

  /// Lays the code out in its language; whether it could.
  Future<bool> _format() async {
    final formatter = _formatter;
    if (formatter == null) {
      return true;
    }
    final String laidOut;
    try {
      laidOut = await formatter(_field.text);
    } on CodeFormatException catch (error) {
      if (mounted) {
        setState(() {
          _notFormatted = error.message;
          _unformatted = _field.text;
        });
      }
      return false;
    }
    if (!mounted) {
      return false;
    }
    // The caret stays about where it was.
    _field.value = TextEditingValue(
      text: laidOut,
      selection: TextSelection.collapsed(
        offset: _field.selection.baseOffset.clamp(0, laidOut.length),
      ),
    );
    setState(() => _notFormatted = null);
    return true;
  }

  /// Ctrl+S: laid out, then saved; code that doesn't parse stays, saying
  /// why, for the person to mend or Save as it is.
  Future<void> _formatAndSave() async {
    if (await _format() && mounted) {
      _save();
    }
  }

  void _takeAsDefault() {
    widget.defaults?.onChosen(_language);
    setState(() => _default = _language);
  }

  void _indent() => _change((value) => indented(value, _language));

  void _outdent() => _change((value) => outdented(value, _language));

  void _comment() => _change((value) => toggledComment(value, _language));

  void _moveUp() => _change((value) => movedLines(value, up: true));

  void _moveDown() => _change((value) => movedLines(value, up: false));

  /// Types [key], as the keyboard would.
  void _type(String key) => _change((value) {
    final selection = value.selection;
    return _field.formatEditUpdate(
      value,
      value
          .replaced(selection, key)
          .copyWith(
            selection: TextSelection.collapsed(offset: selection.start + 1),
            composing: TextRange.empty,
          ),
    );
  });

  /// Writes what [change] makes of the code, if anything.
  void _change(TextEditingValue? Function(TextEditingValue value) change) {
    if (_field.selection.isValid) {
      if (change(_field.value) case final value?) {
        _write(value);
      }
    }
  }

  void _write(TextEditingValue value) {
    if (value.text.length <= TextLimits.code) {
      _field.value = value;
    }
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_askToLeave());
        }
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
          const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
              unawaited(_formatAndSave()),
          const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () =>
              unawaited(_formatAndSave()),
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.codeTitle),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FilledButton(
                  onPressed: _save,
                  child: Text(l10n.codeSave),
                ),
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: OutlinedButton.icon(
                          onPressed: _chooseLanguage,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsetsDirectional.only(
                              start: 16,
                              end: 12,
                            ),
                          ),
                          icon: const Icon(LucideIcons.chevronDown, size: 18),
                          iconAlignment: IconAlignment.end,
                          label: Text(
                            switch (_language) {
                              null => l10n.codeLanguageNone,
                              final language => codeLanguageName(language),
                            },
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Taking no focus, they leave the keyboard where it is.
                      ExcludeFocus(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(LucideIcons.listIndentDecrease),
                              tooltip: l10n.codeOutdent,
                              onPressed: _outdent,
                            ),
                            IconButton(
                              icon: const Icon(LucideIcons.listIndentIncrease),
                              tooltip: l10n.codeIndent,
                              onPressed: _indent,
                            ),
                            if (_formatter != null)
                              IconButton(
                                icon: const Icon(LucideIcons.wandSparkles),
                                tooltip: l10n.codeFormat,
                                onPressed: () => unawaited(_format()),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_notFormatted case final error?)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.codeNotFormatted(error),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  if (widget.defaults != null &&
                      _picked &&
                      _language != _default)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        icon: const Icon(LucideIcons.pin, size: 18),
                        label: Text(
                          l10n.codeUseForNew(switch (_language) {
                            null => l10n.codeLanguageNone,
                            final language => codeLanguageName(language),
                          }),
                        ),
                        onPressed: _takeAsDefault,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Material(
                      color: colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(8),
                      clipBehavior: Clip.antiAlias,
                      child: _CodeLines(
                        field: _field,
                        down: _down,
                        child: _lines(l10n, theme),
                      ),
                    ),
                  ),
                  if (switch (theme.platform) {
                    TargetPlatform.android || TargetPlatform.iOS => true,
                    _ => false,
                  })
                    _Keys(onType: _type),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The field, as wide as its longest line: lines aren't broken.
  Widget _lines(HalkyonEditorLocalizations l10n, ThemeData theme) =>
      LayoutBuilder(
        builder: (context, constraints) => Scrollbar(
          controller: _sideways,
          child: SingleChildScrollView(
            controller: _sideways,
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: SizedBox(
                height: constraints.maxHeight,
                child: IntrinsicWidth(
                  child: CallbackShortcuts(
                    bindings: {
                      const SingleActivator(LogicalKeyboardKey.tab): _indent,
                      const SingleActivator(
                        LogicalKeyboardKey.tab,
                        shift: true,
                      ): _outdent,
                      // Tab stays in the field, so a way out of it.
                      const SingleActivator(LogicalKeyboardKey.escape):
                          _focus.nextFocus,
                      for (final slash in const [
                        LogicalKeyboardKey.slash,
                        LogicalKeyboardKey.numpadDivide,
                      ])
                        // Shift and another key on many keyboards.
                        for (final shift in const [false, true])
                          for (final meta in const [false, true])
                            SingleActivator(
                              slash,
                              control: !meta,
                              meta: meta,
                              shift: shift,
                            ): _comment,
                      // A German keyboard's, which says only the 7.
                      const SingleActivator(
                        LogicalKeyboardKey.digit7,
                        control: true,
                        shift: true,
                      ): _comment,
                      const SingleActivator(
                        LogicalKeyboardKey.arrowUp,
                        alt: true,
                      ): _moveUp,
                      const SingleActivator(
                        LogicalKeyboardKey.arrowDown,
                        alt: true,
                      ): _moveDown,
                    },
                    child: TextField(
                      controller: _field,
                      focusNode: _focus,
                      scrollController: _down,
                      autofocus: true,
                      expands: true,
                      maxLines: null,
                      textAlignVertical: TextAlignVertical.top,
                      textDirection: TextDirection.ltr,
                      keyboardType: TextInputType.multiline,
                      autocorrect: false,
                      enableSuggestions: false,
                      smartDashesType: SmartDashesType.disabled,
                      smartQuotesType: SmartQuotesType.disabled,
                      spellCheckConfiguration:
                          const SpellCheckConfiguration.disabled(),
                      maxLength: TextLimits.code,
                      buildCounter: nearLimitCounter,
                      inputFormatters: [_field],
                      style: codeTextStyle(theme),
                      strutStyle: codeStrut(theme),
                      decoration: InputDecoration(
                        hintText: l10n.codeHint,
                        border: InputBorder.none,
                        visualDensity: VisualDensity.standard,
                        contentPadding: const EdgeInsetsDirectional.fromSTEB(
                          0,
                          _above,
                          12,
                          _above,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The room above the first line.
const _above = 12.0;

/// Holds every line at one height, whatever font its characters come from,
/// so the numbers stand beside their lines.
StrutStyle codeStrut(ThemeData theme) =>
    StrutStyle.fromTextStyle(codeTextStyle(theme), forceStrutHeight: true);

/// The numbers of the lines beside [child], the code's field, scrolling with
/// it, and the mark behind the line its caret is on.
class const _CodeLines({
  required final CodeController field,
  required final ScrollController down,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return ListenableBuilder(
      listenable: field,
      builder: (context, child) {
        final text = field.text;
        final count = '\n'.allMatches(text).length + 1;
        final selection = field.selection;
        final line = selection.isValid
            ? '\n'.allMatches(text.substring(0, selection.extentOffset)).length
            : null;
        final numbers = [
          for (var number = 1; number <= count; number++) '$number',
        ].join('\n');
        final style = codeTextStyle(
          theme,
        ).copyWith(color: codeNumberColour(theme));
        final painter = TextPainter(
          text: TextSpan(text: numbers, style: style),
          strutStyle: codeStrut(theme),
          textAlign: TextAlign.end,
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        final height = painter.height / count;
        final width = painter.width;
        painter.dispose();
        return LayoutBuilder(
          builder: (context, constraints) {
            // At large text the numbers leave the code its room.
            final numbered = constraints.maxWidth - width > 160;
            return ListenableBuilder(
              listenable: down,
              builder: (context, child) {
                final top =
                    _above -
                    (down.hasClients && down.position.hasPixels
                        ? down.offset
                        : 0);
                return Stack(
                  children: [
                    if (line != null)
                      Positioned(
                        key: const ValueKey('code line'),
                        left: 0,
                        right: 0,
                        top: top + line * height,
                        height: height,
                        child: ColoredBox(color: codeLineColour(theme)),
                      ),
                    if (numbered)
                      Positioned(
                        left: 12,
                        top: top,
                        child: ExcludeSemantics(
                          child: IgnorePointer(
                            child: Text(
                              numbers,
                              textAlign: TextAlign.end,
                              textDirection: TextDirection.ltr,
                              style: style,
                              strutStyle: codeStrut(theme),
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      left: numbered ? width + 28 : 12,
                      child: child!,
                    ),
                  ],
                );
              },
              child: child,
            );
          },
        );
      },
      child: child,
    );
  }
}

/// The keys code needs and keyboards on a phone keep two taps away.
class const _Keys({required final ValueChanged<String> onType})
    extends StatelessWidget {
  static const _keys = ['{', '}', '[', ']', '(', ')', ';', '=', '<', '>'];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    // Taking no focus, they leave the keyboard where it is.
    child: ExcludeFocus(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final key in _keys)
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.square(48),
                  padding: EdgeInsets.zero,
                ),
                onPressed: () => onType(key),
                child: Text(
                  key,
                  style: const TextStyle(fontFamily: appMonoFontFamily),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// The style of code in a block, the same whatever typeface and spacing are
/// chosen for reading (ADR 0060): its columns matter.
TextStyle codeTextStyle(ThemeData theme) => TextStyle(
  inherit: false,
  fontFamily: appMonoFontFamily,
  fontFamilyFallback: const [appFontFamily, ...appFontFallback],
  fontSize: theme.textTheme.bodyMedium?.fontSize ?? 14,
  height: 1.6,
  color: theme.colorScheme.onSurface,
  textBaseline: TextBaseline.alphabetic,
);
