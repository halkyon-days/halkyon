import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby_marks.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A card's [hints] as a pill to open them, one at a time; nothing without.
class const HintsButton({required final List<RichContent> hints, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => hints.isEmpty
      ? const SizedBox.shrink()
      : _Pill(
          icon: LucideIcons.lightbulb,
          label: AppLocalizations.of(context).cardHints,
          onPressed: () => showAdaptiveSheet<void>(
            context,
            builder: (context) => _HintsSheet(hints: hints),
          ),
        );
}

/// A card's [explanation] as a pill to open it; nothing without. An open
/// book, as Add explanation has in the composer, tells it from the hints'
/// light bulb.
class const ExplanationButton({
  required final RichContent? explanation,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (explanation) {
      final explanation? => _Pill(
        icon: LucideIcons.bookOpen,
        label: l10n.cardExplanation,
        onPressed: () => showAdaptiveSheet<void>(
          context,
          builder: (context) => SheetScaffold(
            title: l10n.cardExplanation,
            body: HalkyonContentView(content: explanation),
          ),
        ),
      ),
      null => const SizedBox.shrink(),
    };
  }
}

/// [icon] and [label] on an outlined pill, in muted colours.
class const _Pill({
  required final IconData icon,
  required final String label,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: ticked(onPressed),
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.onSurfaceVariant,
        side: BorderSide(color: colors.outlineVariant),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
    );
  }
}

/// The hints one at a time, the first first; with several, a way back and
/// on below, between them which of how many shows. The hint's own buttons
/// sit in the title row, left of × (the developer's, 17 Nov 2026; a row of
/// their own above the hint before): its readings toggled where it has
/// some, and Copy.
/// The key of the hints sheet's count.
const hintsCountKey = ValueKey('hints-count');

class const _HintsSheet({required final List<RichContent> hints})
    extends StatefulWidget {
  @override
  State<_HintsSheet> createState() => _HintsSheetState();
}

class _HintsSheetState() extends State<_HintsSheet> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final count = widget.hints.length;
    final title = l10n.cardHintsSheetTitle(count);
    final hint = widget.hints[_index];
    return SheetScaffold(
      title: title,
      heading: Row(
        children: [
          Flexible(
            child: CutText(
              title,
              style: theme.textTheme.titleMedium,
              maxLines: 1,
            ),
          ),
          // How many in a grey badge of their own, so the number isn't
          // read as the hint's place, which the footer gives.
          if (count > 1) ...[
            const SizedBox(width: 8),
            DecoratedBox(
              key: hintsCountKey,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                child: Text(
                  '$count',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      // Beside ×, in the sheet's own slot for it: a Spacer beside the
      // Flexible title had split the room with it, setting them in the
      // middle (the developer's review, 17 Nov 2026). Keyed by the hint, so
      // a hint's buttons never act on another.
      action: _HintActions(key: ValueKey(_index), hint: hint),
      footer: count > 1
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: l10n.cardPreviousHint,
                  onPressed: _index == 0
                      ? null
                      : () => setState(() => _index--),
                  icon: const Icon(LucideIcons.chevronLeft),
                ),
                Text(
                  '${_index + 1} / $count',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                IconButton(
                  tooltip: l10n.cardNextHint,
                  onPressed: _index == count - 1
                      ? null
                      : () => setState(() => _index++),
                  icon: const Icon(LucideIcons.chevronRight),
                ),
              ],
            )
          : null,
      body: _Hint(key: ValueKey(_index), hint: hint),
    );
  }
}

/// The buttons of the [hint] shown, in the sheet's title row (the
/// developer's, 16 and 17 Nov 2026): with readings over it, a toggle
/// showing them from the start or not as the device keeps it (decided 10
/// Nov 2026), furigana's own icon for Japanese, Lucide's `languages` for
/// other readings; and Copy, its text without its readings.
class const _HintActions({required final RichContent hint, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = context.select<DeviceSettingsBloc, bool>(
      (settings) => settings.state.hintReadings,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasReadings(hint))
          IconButton(
            tooltip: switch (rubyKindOf(hint)) {
              RubyKind.furigana => l10n.cardHintsFurigana,
              RubyKind.pinyin => l10n.cardHintsPinyin,
              RubyKind.zhuyin => l10n.cardHintsZhuyin,
              RubyKind.hangul => l10n.cardHintsHangul,
              RubyKind.any => l10n.cardHintsReadings,
            },
            isSelected: shown,
            // The readings' own icon (17 Nov 2026), Lucide's languages for
            // text above in general.
            icon: switch (rubyIconOf(rubyKindOf(hint))) {
              final icon? => HalkyonIcon(icon),
              null => const Icon(LucideIcons.languages),
            },
            onPressed: () => context.read<DeviceSettingsBloc>().add(
              DeviceSettingsEventHintReadingsChosen(!shown),
            ),
          ),
        IconButton(
          tooltip: l10n.cardHintCopy,
          icon: const Icon(LucideIcons.copy),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: hint.plainText.trim()));
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.cardHintCopied)),
            );
          },
        ),
      ],
    );
  }
}

/// One [hint]; with readings over it, shown or not as the title row's
/// toggle has it, and below it, while they show, whether no one reviewed
/// them.
class const _Hint({required final RichContent hint, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!hasReadings(hint)) {
      return HalkyonContentView(content: hint);
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shown = context.select<DeviceSettingsBloc, bool>(
      (settings) => settings.state.hintReadings,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ReadingsShown(
          shown: shown,
          // Drawn anew when switched: the editor keeps the spans it drew.
          child: HalkyonContentView(key: ValueKey(shown), content: hint),
        ),
        if (shown && readingsUnreviewed(hint))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              l10n.cardHintsReadingsUnreviewed,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
