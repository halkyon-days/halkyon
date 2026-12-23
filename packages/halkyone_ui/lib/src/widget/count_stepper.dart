import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/widget/haptics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A number between a minus and a plus, the width of what holds it, in an
/// outlined box: the number bold ([style], body text by default), [suffix]
/// (" / day") lighter after it. A null action can't go further.
///
/// With [onTyped], tapping the number lets one type another in its place,
/// such as 12 between steps of 5 ([stepUp], [stepDown]); it is handed over
/// once confirmed or left, if it is a number from 1.
class const CountStepper({
  required final String value,
  required final VoidCallback? onFewer,
  required final VoidCallback? onMore,

  /// Said after the number, lighter.
  final String suffix = '',

  /// The number's style, before it is made bold.
  final TextStyle? style,

  /// The number typed, from 1; none to type without.
  final ValueChanged<int>? onTyped,

  /// The number to start typing over: [value] as a number.
  final int? number,
  super.key,
}) extends StatefulWidget {
  /// The most digits a number typed has.
  static const maxDigits = 4;

  @override
  State<CountStepper> createState() => _CountStepperState();
}

class _CountStepperState() extends State<CountStepper> {
  var _typing = false;
  final _field = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _typing) {
        _confirm();
      }
    });
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _type() {
    _field.text = '${widget.number ?? ''}';
    _field.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _field.text.length,
    );
    setState(() => _typing = true);
    _focus.requestFocus();
  }

  void _confirm() {
    final typed = int.tryParse(_field.text);
    setState(() => _typing = false);
    if (typed != null && typed >= 1) {
      widget.onTyped?.call(typed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonUiLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final numberStyle = (widget.style ?? theme.textTheme.bodyLarge)?.copyWith(
      color: colors.onSurface,
      fontWeight: FontWeight.w600,
    );
    final shown = Text.rich(
      TextSpan(
        text: widget.value,
        children: [
          if (widget.suffix.isNotEmpty)
            TextSpan(
              text: widget.suffix,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
      textAlign: TextAlign.center,
      style: numberStyle,
    );
    final typable = widget.onTyped != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            IconButton(
              tooltip: l10n.decrease,
              onPressed: _typing ? null : ticked(widget.onFewer),
              icon: const Icon(LucideIcons.minus),
            ),
            Expanded(
              child: _typing
                  ? TextField(
                      controller: _field,
                      focusNode: _focus,
                      textAlign: TextAlign.center,
                      style: numberStyle,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(
                          CountStepper.maxDigits,
                        ),
                      ],
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: l10n.typeANumber,
                      ),
                      onSubmitted: (_) => _focus.unfocus(),
                    )
                  : typable
                  ? Tooltip(
                      message: l10n.typeANumber,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: _type,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: shown,
                        ),
                      ),
                    )
                  : shown,
            ),
            IconButton(
              tooltip: l10n.increase,
              onPressed: _typing ? null : ticked(widget.onMore),
              icon: const Icon(LucideIcons.plus),
            ),
          ],
        ),
      ),
    );
  }
}

/// [value] up to the next multiple of [step], at most [max]: 12 to 15 in
/// steps of 5.
int stepUp(int value, int step, {required int max}) =>
    math.min(max, (value ~/ step + 1) * step);

/// [value] down to the multiple of [step] below it, never below the first
/// step: 12 to 10, 15 to 10 in steps of 5. Smaller numbers are typed.
int stepDown(int value, int step) =>
    math.max(step, ((value - 1) ~/ step) * step);

/// Whether [value] can step down: it is above the first step.
bool canStepDown(int value, int step) => value > step;
