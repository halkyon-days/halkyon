import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_view.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The style this device cites sources in: chosen from a list, shown on a
/// book with three authors, which each style treats differently, and with a
/// link to the style's own guide.
class const CitationSettingsCard({super.key}) extends StatelessWidget {
  /// A book on learning, as it might be typed in.
  static const sample = Source(
    authors: 'Peter C. Brown\nHenry L. Roediger III\nMark A. McDaniel',
    year: '2014',
    title: 'Make It Stick: The Science of Successful Learning',
    publisher: 'Belknap Press',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = citationStyleOf(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            l10n.settingsCitations,
            help: [(name: null, text: l10n.settingsCitationsDescription)],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<CitationStyle>(
            initialValue: style,
            // A style's name is cut short rather than overflowing a phone.
            isExpanded: true,
            decoration: InputDecoration(
              isDense: true,
              border: const OutlineInputBorder(),
              labelText: l10n.settingsCitationStyle,
            ),
            icon: const Icon(LucideIcons.chevronDown),
            items: [
              for (final style in CitationStyle.values)
                DropdownMenuItem(
                  value: style,
                  child: Text(switch (style) {
                    CitationStyle.apa => l10n.settingsCitationStyleApa,
                    CitationStyle.mla => l10n.settingsCitationStyleMla,
                    CitationStyle.chicago => l10n.settingsCitationStyleChicago,
                  }),
                ),
            ],
            onChanged: (style) {
              if (style != null) {
                context.read<DeviceSettingsBloc>().add(
                  DeviceSettingsEventCitationStyleChosen(style),
                );
              }
            },
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.settingsCitationPreview,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SourceView(source: sample, style: style),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton.icon(
                icon: const Icon(LucideIcons.externalLink, size: 18),
                label: Text(l10n.settingsCitationGuide),
                onPressed: () => launchUrl(
                  Uri.parse(style.guide),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
