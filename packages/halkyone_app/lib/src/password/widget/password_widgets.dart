import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/phrase_check.dart';
import 'package:halkyone_app/src/password/widget/secret_clipboard.dart';
import 'package:halkyone_app/src/password/widget/secret_screen.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show newPasswordMinLength;
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:url_launcher/url_launcher.dart';

/// The longest password taken: far beyond any typed, short of what would
/// make Argon2id's input a burden.
const maxPasswordLength = 1024;

/// A password field, its text hidden unless shown.
class const PasswordField({
  required final TextEditingController controller,
  required final String label,
  final String? errorText,
  final bool enabled = true,
  final bool autofocus = false,
  final bool isNew = false,

  /// Whether the field says how long a new password must be.
  final bool showsMinimum = false,
  final TextInputAction textInputAction = TextInputAction.next,
  final ValueChanged<String>? onSubmitted,
  super.key,
}) extends StatefulWidget {
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState() extends State<PasswordField> {
  var _shown = false;

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => TextField(
        controller: widget.controller,
        enabled: widget.enabled,
        autofocus: widget.autofocus,
        obscureText: !_shown,
        autocorrect: false,
        enableSuggestions: false,
        // Nothing typed here is the keyboard's to learn.
        enableIMEPersonalizedLearning: false,
        keyboardType: TextInputType.visiblePassword,
        autofillHints: [
          if (widget.isNew)
            AutofillHints.newPassword
          else
            AutofillHints.password,
        ],
        textInputAction: widget.textInputAction,
        onSubmitted: widget.onSubmitted,
        maxLength: maxPasswordLength,
        buildCounter: nearLimitCounter,
        decoration: requiredDecoration(
          context,
          InputDecoration(
            labelText: widget.label,
            helperText: widget.showsMinimum
                ? l10n.passwordMinLength(newPasswordMinLength)
                : null,
            errorText: widget.errorText,
            suffixIcon: IconButton(
              tooltip: _shown ? l10n.passwordHide : l10n.passwordShow,
              icon: Icon(_shown ? LucideIcons.eyeOff : LucideIcons.eye),
              onPressed: () => setState(() => _shown = !_shown),
            ),
          ),
          missing: widget.controller.text.isEmpty,
        ),
      ),
    );
  }
}

/// An email address field.
class const AddressField({
  required final TextEditingController controller,
  final String? errorText,
  final bool enabled = true,
  final bool autofocus = false,
  final ValueChanged<String>? onSubmitted,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => TextField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email, AutofillHints.username],
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.next,
      onSubmitted: onSubmitted,
      maxLength: TextLimits.emailAddress,
      buildCounter: nearLimitCounter,
      decoration: requiredDecoration(
        context,
        InputDecoration(
          labelText: HalkyonAppLocalizations.of(context).passwordAddress,
          errorText: errorText,
        ),
        missing: controller.text.trim().isEmpty,
      ),
    ),
  );
}

/// The kinds of code a field takes.
enum CodeKind() {
  /// An authenticator's six digits.
  totp,

  /// A recovery code (eight characters, `K7QX-M2PD`).
  recovery,

  /// A code by mail (eight characters).
  mail,
}

/// A field for a code of [kind].
class const CodeField({
  required final TextEditingController controller,
  required final CodeKind kind,
  final String? label,
  final String? errorText,
  final bool enabled = true,
  final bool autofocus = false,
  final TextInputAction textInputAction = TextInputAction.done,
  final ValueChanged<String>? onSubmitted,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final digits = kind == CodeKind.totp;
    return TextField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      autofillHints: const [AutofillHints.oneTimeCode],
      autocorrect: false,
      enableSuggestions: false,
      // Nothing typed here is the keyboard's to learn.
      enableIMEPersonalizedLearning: false,
      keyboardType: digits ? TextInputType.number : TextInputType.text,
      textCapitalization: TextCapitalization.characters,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      // Six digits, a space pasted between them dropped (no counter: six
      // is what every authenticator shows); eight letters and digits, as
      // `K7QX-M2PD`, the dash the field's own and never counted
      // (22 Nov 2026: a full code showed 9/9 in the error's colour).
      maxLength: digits ? 6 : null,
      buildCounter: digits ? _noCounter : _shortCodeCounter,
      inputFormatters: [
        if (digits)
          FilteringTextInputFormatter.digitsOnly
        else
          const ShortCodeFormatter(),
      ],
      decoration: InputDecoration(
        labelText:
            label ??
            switch (kind) {
              CodeKind.totp => l10n.passwordTotpCode,
              CodeKind.recovery => l10n.passwordRecoveryCode,
              CodeKind.mail => l10n.passwordMailCode,
            },
        hintText: switch (kind) {
          CodeKind.totp => '123 456',
          CodeKind.recovery || CodeKind.mail => 'K7QX-M2PD',
        },
        errorText: errorText,
      ),
    );
  }
}

Widget? _noCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) => null;

/// How many of a short code's [ShortCodeFormatter.length] characters are
/// typed, its dash not counted: in the field's quiet colour, as a full code
/// is what is asked for.
Widget? _shortCodeCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) {
  final typed = currentLength > ShortCodeFormatter.groupLength
      ? currentLength - 1
      : currentLength;
  final theme = Theme.of(context);
  return Text(
    '$typed / ${ShortCodeFormatter.length}',
    style: theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    ),
  );
}

/// A code by mail or a recovery code as typed or pasted: its letters and
/// digits alone, in capitals, at most [length], a dash after the first
/// [groupLength] once more follow (`K7QX-M2PD`). The cursor stays after the
/// same character it followed.
final class const ShortCodeFormatter() extends TextInputFormatter {
  /// The characters of a code.
  static const length = 8;

  /// The characters before the dash.
  static const groupLength = 4;

  static final _kept = RegExp('[0-9A-Z]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.toUpperCase();
    final cursor = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, text.length)
        : text.length;
    final kept = StringBuffer();
    var keptBeforeCursor = 0;
    for (var i = 0; i < text.length && kept.length < length; i++) {
      if (_kept.hasMatch(text[i])) {
        kept.write(text[i]);
        if (i < cursor) {
          keptBeforeCursor++;
        }
      }
    }
    final plain = kept.toString();
    final formatted = plain.length > groupLength
        ? '${plain.substring(0, groupLength)}-${plain.substring(groupLength)}'
        : plain;
    final offset = keptBeforeCursor > groupLength
        ? keptBeforeCursor + 1
        : keptBeforeCursor;
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: offset.clamp(0, formatted.length),
      ),
    );
  }
}

/// A sheet's step in progress: the spinner, and what is happening.
class const SheetWorking({final String? message, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const AppLoadingIndicator(),
        if (message case final message?) ...[
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
        ],
      ],
    ),
  );
}

/// A sheet's explanation above its fields, quieter than they are.
class const SheetIntro(final String text, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A warning in the error container's colours, as an account's section and
/// a sheet show one: the shield and [title], [lines] below it, a [problem]
/// in the error colour, and [actions] at the end.
class const AlertBox({
  required final String title,
  required final List<String> lines,
  final String? problem,
  final List<Widget> actions = const [],
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final body = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onErrorContainer,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 8, actions.isEmpty ? 12 : 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.shieldAlert, color: colors.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: Text(line, style: body),
                ),
              if (problem case final problem?)
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: Text(
                    problem,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
              if (actions.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: OverflowBar(
                    alignment: MainAxisAlignment.end,
                    children: actions,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A refusal shown in a sheet, in the error colour.
class const SheetProblem(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

/// How the file of a secret names the instance called [name] (its host, with
/// the port if it has one), for the app called [product]: without the app's
/// word, as an operator's apps share one account (`learn.halkyon.eu`,
/// `train.halkyon.eu`: `halkyon.eu`), but whole where the word is the
/// domain's own (`halkyon.li` stays, not `li`; Halkyon Days' ADR 0045, D5),
/// and safe in a file's name (`localhost:8280`: `localhost-8280`).
String instanceFileLabel(String name, {required String product}) {
  final host = name.toLowerCase();
  final prefix = '${product.toLowerCase()}.';
  final rest = host.startsWith(prefix) ? host.substring(prefix.length) : '';
  return (rest.contains('.') ? rest : host).replaceAll(
    RegExp('[^a-z0-9.-]+'),
    '-',
  );
}

/// Save for [text], in a file named after the instance and [fileKind].
/// Nothing secret is copied (the reading of the fixes): no app can mark a copy as sensitive through
/// Flutter, so clipboard histories (Windows, KDE, Gboard, Samsung's) and
/// cloud clipboards would keep it, and on Android an app in the background
/// can't empty the clipboard again.
class const KeepTextButtons({
  required final String text,

  /// What the file holds; its name adds the instance's, whose account it
  /// belongs to whichever app showed it (`halkyon.eu-recovery-phrase.txt`).
  required final String fileKind,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final dependencies = AppScope.of(context);
    final instance = instanceFileLabel(
      dependencies.serverName,
      product: AppFrameScope.of(context).product(context),
    );
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton.icon(
        icon: const Icon(LucideIcons.download),
        label: Text(l10n.passwordSave),
        onPressed: () => dependencies.fileSaver.save(
          name: '$instance-$fileKind.txt',
          bytes: utf8.encode('$text\n'),
          mimeType: 'text/plain',
        ),
      ),
    );
  }
}

/// [items] one a line, each after its number (`1. abandon`), as a saved
/// file lists a recovery phrase's words and the recovery codes (22 Nov
/// 2026: counting to the twentieth word was cumbersome). The phrase reads
/// back with its numbers (halkyone_keys' `entropyOfRecoveryPhrase`).
String numberedLines(List<String> items) => [
  for (var i = 0; i < items.length; i++) '${i + 1}. ${items[i]}',
].join('\n');

/// A recovery phrase's words, numbered, in reading order, to write down.
class const RecoveryPhraseView({required final String phrase, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final words = wordsOf(phrase);
    // Kept out of screenshots and recent apps while it shows.
    return SecretScreen(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 480 ? 4 : 2;
                  final rows = (words.length / columns).ceil();
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var column = 0; column < columns; column++)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (
                                var i = column * rows;
                                i < (column + 1) * rows && i < words.length;
                                i++
                              )
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Text.rich(
                                    TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${i + 1}. ',
                                          style: TextStyle(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                        ),
                                        TextSpan(text: words[i]),
                                      ],
                                    ),
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Saved or written down, never copied ([KeepTextButtons]).
          KeepTextButtons(
            text: numberedLines(words),
            fileKind: 'recovery-phrase',
          ),
        ],
      ),
    );
  }
}

/// The field a recovery phrase is typed into: its words, whatever spaces or
/// lines are between them, nothing the keyboard suggests, corrects or
/// learns.
class const PhraseField({
  required final TextEditingController controller,
  final bool enabled = true,
  final bool autofocus = false,
  final String? errorText,
  final int minLines = 2,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    // Typed back, the whole phrase shows: kept out of screenshots and recent
    // apps while it does, as when it was first shown (the reading of the
    // fixes).
    return SecretScreen(
      child: _PasteOnly(
        child: TextField(
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          autocorrect: false,
          enableSuggestions: false,
          // Nothing typed here is the keyboard's to learn.
          enableIMEPersonalizedLearning: false,
          contextMenuBuilder: _PasteOnly.menu,
          minLines: minLines,
          maxLines: 5,
          maxLength: TextLimits.passage,
          buildCounter: nearLimitCounter,
          decoration: InputDecoration(
            labelText: l10n.passwordPhraseField,
            hintText: l10n.passwordPhraseFieldHint,
            errorText: errorText,
          ),
        ),
      ),
    );
  }
}

/// Fields for the words of a recovery phrase at [positions] (from 0).
///
/// Each field suggests the words of BIP-39's English list beginning with
/// what is typed (`phraseWordsBeginning`), never the phrase's own, a word
/// picked moving on to the next field; a word not on the list is refused
/// as its field is left (`isPhraseWord`), and [onDone] waits until every
/// field holds one.
class const PhraseCheckFields({
  required final List<int> positions,
  required final List<TextEditingController> controllers,
  final bool enabled = true,
  final String? errorText,
  final VoidCallback? onDone,
  super.key,
}) extends StatefulWidget {
  @override
  State<PhraseCheckFields> createState() => _PhraseCheckFieldsState();
}

class _PhraseCheckFieldsState() extends State<PhraseCheckFields> {
  late final List<FocusNode> _focus = [
    for (var i = 0; i < widget.positions.length; i++)
      FocusNode()..addListener(() => _left(i)),
  ];

  /// The fields left or submitted at least once: their words are judged.
  final _judged = <int>{};

  int get _last => widget.positions.length - 1;

  @override
  void dispose() {
    for (final node in _focus) {
      node.dispose();
    }
    super.dispose();
  }

  void _left(int i) {
    if (!_focus[i].hasFocus && mounted && _judged.add(i)) {
      setState(() {});
    }
  }

  bool _known(int i) => isPhraseWord(widget.controllers[i].text);

  /// After field [i] was submitted: kept there with a word not on the
  /// list, else on to the next, or done once every word is on it.
  void _submitted(int i) {
    setState(() => _judged.add(i));
    if (!_known(i)) {
      _focus[i].requestFocus();
      return;
    }
    if (i < _last) {
      _focus[i + 1].requestFocus();
      return;
    }
    final unknown = [
      for (var j = 0; j <= _last; j++)
        if (!_known(j)) j,
    ];
    if (unknown.isEmpty) {
      widget.onDone?.call();
    } else {
      setState(() => _judged.addAll(unknown));
      _focus[unknown.first].requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final positions = widget.positions;
    // Words of the phrase: kept out of screenshots and recent apps too.
    return SecretScreen(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < positions.length; i++) ...[
            Autocomplete<String>(
              textEditingController: widget.controllers[i],
              focusNode: _focus[i],
              optionsBuilder: (value) => phraseWordsBeginning(value.text),
              onSelected: (_) {
                setState(() => _judged.add(i));
                if (i < _last) {
                  _focus[i + 1].requestFocus();
                }
              },
              fieldViewBuilder: (context, controller, focusNode, submit) =>
                  _PasteOnly(
                    child: ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => TextField(
                        controller: controller,
                        focusNode: focusNode,
                        enabled: widget.enabled,
                        autofocus: i == 0,
                        autocorrect: false,
                        enableSuggestions: false,
                        // Nothing typed here is the keyboard's to learn.
                        enableIMEPersonalizedLearning: false,
                        contextMenuBuilder: _PasteOnly.menu,
                        textInputAction: i == _last
                            ? TextInputAction.done
                            : TextInputAction.next,
                        // Focus moves as [_submitted] decides.
                        onEditingComplete: () {},
                        onSubmitted: (_) {
                          // A suggestion highlighted is taken first.
                          submit();
                          _submitted(i);
                        },
                        maxLength: TextLimits.name,
                        buildCounter: nearLimitCounter,
                        decoration: InputDecoration(
                          labelText: l10n.passwordPhraseWord(positions[i] + 1),
                          errorText:
                              _judged.contains(i) &&
                                  controller.text.trim().isNotEmpty &&
                                  !_known(i)
                              ? l10n.passwordPhraseNotAWord
                              : i == _last
                              ? widget.errorText
                              : null,
                        ),
                      ),
                    ),
                  ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// [child], a field the recovery phrase is typed into, from which nothing
/// is copied, cut or shared (the short reading's L3): its menu offers
/// Paste and Select all alone ([menu], which the field takes as its
/// `contextMenuBuilder`), and the keys that would copy or cut do nothing.
/// The phrase is typed back to show it was kept; a copy of it would reach
/// the clipboard's histories as one shown would (`KeepTextButtons`).
class const _PasteOnly({required final Widget child}) extends StatelessWidget {
  /// A field's menu with Paste and Select all alone.
  static Widget menu(BuildContext context, EditableTextState state) =>
      AdaptiveTextSelectionToolbar.buttonItems(
        anchors: state.contextMenuAnchors,
        buttonItems: [
          for (final item in state.contextMenuButtonItems)
            if (item.type == ContextMenuButtonType.paste ||
                item.type == ContextMenuButtonType.selectAll)
              item,
        ],
      );

  @override
  Widget build(BuildContext context) => Actions(
    // The field's own copy and cut can be overridden from above.
    actions: <Type, Action<Intent>>{
      CopySelectionTextIntent: DoNothingAction(),
    },
    child: child,
  );
}

/// Ten recovery codes, to keep.
class const RecoveryCodesView({required final List<String> codes, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Kept out of screenshots and recent apps while it shows.
    return SecretScreen(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  // Not selectable: nothing secret is copied, saved or
                  // written down instead ([KeepTextButtons]).
                  for (var i = 0; i < codes.length; i++)
                    Text(
                      '${i + 1}. ${codes[i]}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          KeepTextButtons(
            text: numberedLines(codes),
            fileKind: 'recovery-codes',
          ),
        ],
      ),
    );
  }
}

/// [data] as a QR code, drawn by the app: black on white whatever the
/// theme, with the quiet zone scanners need around it.
class const QrCodeView({
  required final String data,
  final double size = 200,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final code = QrImage(QrCode.fromData(data: data, errorCorrectLevel: 1));
    return Semantics(
      label: HalkyonAppLocalizations.of(context).passwordQrCode,
      image: true,
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        padding: EdgeInsets.all(size / (code.moduleCount + 8) * 4),
        child: CustomPaint(painter: _QrPainter(code)),
      ),
    );
  }
}

class _QrPainter(final QrImage _code) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final count = _code.moduleCount;
    final module = size.shortestSide / count;
    final paint = Paint()..color = Colors.black;
    for (var row = 0; row < count; row++) {
      for (var column = 0; column < count; column++) {
        if (_code.isDark(row, column)) {
          canvas.drawRect(
            Rect.fromLTWH(column * module, row * module, module, module),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate._code != _code;
}

/// What setting up an authenticator shows: the QR code of its URI, the key
/// to type by hand, on phones a button opening the authenticator app, and
/// the fields for its code and the owner's proof where the account's own
/// session sets it up ([password], and once one is confirmed [existingCode]
/// from an authenticator added before; [existingErrorText] under the last
/// of them).
class const AuthenticatorSetupView({
  required final AuthenticatorSetup setup,
  required final TextEditingController code,
  final TextEditingController? password,
  final TextEditingController? existingCode,
  final String? errorText,
  final String? existingErrorText,
  final bool enabled = true,
  final VoidCallback? onDone,
  final SecretClipboard clipboard = const PlatformSecretClipboard(),
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    // Only an otpauth URI is shown as a QR code or opened ([AuthenticatorSetup.isAuthenticatorUri]).
    final opens = setup.isAuthenticatorUri;
    // A phone's browser too: it hands the link on to the authenticator app.
    final phone =
        opens &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    // Kept out of screenshots and recent apps while it shows.
    return SecretScreen(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordAuthenticatorIntro),
          if (opens) ...[
            Center(child: QrCodeView(data: setup.uri)),
            const SizedBox(height: 12),
          ],
          Text(
            l10n.passwordAuthenticatorKey,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          // Not selectable, as the system's own copy would stay; copied
          // through [clipboard], marked sensitive and emptied again, for a
          // device without a camera whose authenticator doesn't open it.
          Row(
            children: [
              Expanded(
                child: Text(
                  setup.secret,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.copy),
                tooltip: MaterialLocalizations.of(context).copyButtonLabel,
                onPressed: () async {
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  await clipboard.copy(setup.rawSecret);
                  messenger?.showSnackBar(
                    SnackBar(
                      content: Text(l10n.passwordAuthenticatorKeyCopied),
                    ),
                  );
                },
              ),
            ],
          ),
          if (phone) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                icon: const Icon(LucideIcons.externalLink),
                label: Text(l10n.passwordAuthenticatorOpen),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  final opened = await launchUrl(
                    Uri.parse(setup.uri),
                    mode: LaunchMode.externalApplication,
                  );
                  if (!opened) {
                    messenger?.showSnackBar(
                      SnackBar(content: Text(l10n.passwordAuthenticatorNoApp)),
                    );
                  }
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(l10n.passwordAuthenticatorCodeIntro),
          const SizedBox(height: 8),
          CodeField(
            controller: code,
            kind: CodeKind.totp,
            enabled: enabled,
            errorText: errorText,
            textInputAction: password == null && existingCode == null
                ? TextInputAction.done
                : TextInputAction.next,
            onSubmitted: password == null && existingCode == null
                ? (_) => onDone?.call()
                : null,
          ),
          if (password case final password?) ...[
            const SizedBox(height: 16),
            Text(
              existingCode == null
                  ? l10n.passwordAuthenticatorPasswordIntro
                  : l10n.passwordAuthenticatorOwnerIntro,
            ),
            const SizedBox(height: 8),
            PasswordField(
              controller: password,
              label: l10n.passwordCurrent,
              enabled: enabled,
              errorText: existingCode == null ? existingErrorText : null,
              textInputAction: existingCode == null
                  ? TextInputAction.done
                  : TextInputAction.next,
              onSubmitted: existingCode == null ? (_) => onDone?.call() : null,
            ),
          ],
          if (existingCode case final existing?) ...[
            const SizedBox(height: 8),
            CodeField(
              controller: existing,
              kind: CodeKind.totp,
              label: l10n.passwordExistingCode,
              enabled: enabled,
              errorText: existingErrorText,
              onSubmitted: (_) => onDone?.call(),
            ),
          ],
        ],
      ),
    );
  }
}
