import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/look/bloc/look_cubit.dart';
import 'package:halkyone_app/src/look/model/look.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The device's look of the app in Settings, on the [LookCubit] above:
/// [LookSettingsCard] offering [languages].
class const DeviceLookCard({
  /// The languages the app speaks, in the order the picker lists them.
  required final List<AppLanguage> languages,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<LookCubit>();
    return LookSettingsCard(
      look: cubit.state,
      languages: languages,
      onAppearanceChosen: cubit.chooseAppearance,
      onLanguageChosen: cubit.chooseLanguage,
      onReadingTypefaceChosen: cubit.chooseReadingTypeface,
      onWiderSpacingChosen: (on) => cubit.chooseWiderSpacing(on: on),
    );
  }
}

/// How this device shows the app, [look]: its appearance, and its language,
/// the device's or one of [languages], side by side where there is room;
/// below, the typeface cards and notes are read in, each named in its own,
/// and wider spacing (Halkyon's ADR 0060). All stay on the device. An app keeping them elsewhere (Halkyon Learn,
/// among its device's settings) gives them here; the others take
/// [DeviceLookCard].
class const LookSettingsCard({
  /// The look chosen.
  required final Look look,

  /// The languages the app speaks, in the order the picker lists them.
  required final List<AppLanguage> languages,

  /// The person chose an appearance.
  required final ValueChanged<Appearance> onAppearanceChosen,

  /// The person chose a language: its tag, or null for the device's.
  required final ValueChanged<String?> onLanguageChosen,

  /// The person chose the typeface cards and notes are read in.
  required final ValueChanged<ReadingTypeface> onReadingTypefaceChosen,

  /// The person turned wider spacing on or off.
  required final ValueChanged<bool> onWiderSpacingChosen,

  /// An app's own settings of how it looks, below the card's.
  final List<Widget> more = const [],
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final appearance = _Field(
      label: l10n.lookAppearance,
      field: DropdownButtonFormField<Appearance>(
        initialValue: look.appearance,
        decoration: _decoration,
        icon: const Icon(LucideIcons.chevronDown),
        items: [
          for (final appearance in Appearance.values)
            DropdownMenuItem(
              value: appearance,
              child: Text(switch (appearance) {
                Appearance.device => l10n.lookAppearanceDevice,
                Appearance.light => l10n.lookAppearanceLight,
                Appearance.dark => l10n.lookAppearanceDark,
              }),
            ),
        ],
        onChanged: (appearance) {
          if (appearance != null) {
            onAppearanceChosen(appearance);
          }
        },
      ),
    );
    final language = _Field(
      label: l10n.lookLanguage,
      field: DropdownButtonFormField<String?>(
        // A language this version no longer speaks shows as the device's.
        initialValue: languages.any((language) => language.tag == look.language)
            ? look.language
            : null,
        decoration: _decoration,
        icon: const Icon(LucideIcons.chevronDown),
        items: [
          DropdownMenuItem(child: Text(l10n.lookLanguageDevice)),
          for (final (:tag, :name) in languages)
            DropdownMenuItem(value: tag, child: Text(name)),
        ],
        onChanged: onLanguageChosen,
      ),
    );
    final typeface = _Field(
      label: l10n.lookReadingTypeface,
      field: DropdownButtonFormField<ReadingTypeface>(
        initialValue: look.readingTypeface,
        // Long names ellipsize rather than overflow a half-width field.
        isExpanded: true,
        decoration: _decoration,
        icon: const Icon(LucideIcons.chevronDown),
        items: [
          for (final typeface in ReadingTypeface.values)
            DropdownMenuItem(
              value: typeface,
              // Each named in itself, so the person sees what they choose.
              child: CutText(
                switch (typeface) {
                  ReadingTypeface.noto => l10n.lookReadingTypefaceStandard(
                    'Noto Sans',
                  ),
                  ReadingTypeface.openDyslexic => 'OpenDyslexic',
                  ReadingTypeface.atkinsonHyperlegible =>
                    'Atkinson Hyperlegible',
                },
                style: TextStyle(fontFamily: typeface.fontFamily),
                maxLines: 1,
              ),
            ),
        ],
        onChanged: (typeface) {
          if (typeface != null) {
            onReadingTypefaceChosen(typeface);
          }
        },
      ),
    );
    final spacing = SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.lookWiderSpacing),
      subtitle: Text(l10n.lookWiderSpacingDetail),
      value: look.widerSpacing,
      onChanged: onWiderSpacingChosen,
    );
    Widget pair(Widget first, Widget second) =>
        context.windowSize.isAtLeastMedium
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 16),
              Expanded(child: second),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 16), second],
          );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          pair(appearance, language),
          const SizedBox(height: 16),
          pair(typeface, spacing),
          ...more,
        ],
      ),
    );
  }
}

const _decoration = InputDecoration(
  isDense: true,
  border: OutlineInputBorder(),
);

/// A setting's label above its field.
class const _Field({required final String label, required final Widget field})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        field,
      ],
    );
  }
}
