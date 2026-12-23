import 'package:halkyone_halkyon_core/feature/studyset/model/license_link.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Finds the Creative Commons licence that fits how someone wants their
/// work shared, through a few plain questions, as Creative Commons' own
/// chooser does: whether to keep any rights, whether others may use it
/// commercially, and whether they may adapt it. Completes with the licence
/// recommended, one of the six current CC licences or the public-domain
/// dedication CC0 (`CC-BY-NC-SA-4.0`), once taken, or with null.
/// Licences for code, or of one's own, are typed in the licence field.
Future<String?> showLicenseChooser(BuildContext context) =>
    showAdaptiveSheet<String>(
      context,
      builder: (context) => const _LicenseChooser(),
    );

/// The chooser's questions, then what they come to.
enum _Step() {
  rights,
  commercial,
  adaptations,
  result,
}

/// Whether others may adapt the work: freely, if they share alike, or not.
enum _Adaptations() {
  yes,
  shareAlike,
  no,
}

class const _LicenseChooser() extends StatefulWidget {
  @override
  State<_LicenseChooser> createState() => _LicenseChooserState();
}

class _LicenseChooserState() extends State<_LicenseChooser> {
  var _step = _Step.rights;
  var _publicDomain = false;
  var _commercial = true;
  var _adaptations = _Adaptations.yes;

  /// The licence the answers so far come to.
  String get _license => _publicDomain
      ? 'CC0-1.0'
      : [
          'CC-BY',
          if (!_commercial) 'NC',
          if (_adaptations == _Adaptations.shareAlike) 'SA',
          if (_adaptations == _Adaptations.no) 'ND',
          '4.0',
        ].join('-');

  void _answer(VoidCallback answer, _Step next) => setState(() {
    answer();
    _step = next;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.licenseChooserTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          Text(
            l10n.licenseChooserSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          // One step swapped for the next.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: KeyedSubtree(key: ValueKey(_step), child: _stepView(l10n)),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _stepView(AppLocalizations l10n) => switch (_step) {
    _Step.rights => _Question(
      prompt: l10n.licenseChooserIntroPrompt,
      options: [
        _Option(
          label: l10n.licenseChooserIntroYes,
          detail: l10n.licenseChooserIntroYesDetail,
          onTap: () => _answer(() => _publicDomain = false, _Step.commercial),
        ),
        _Option(
          label: l10n.licenseChooserIntroNo,
          detail: l10n.licenseChooserIntroNoDetail,
          onTap: () => _answer(() => _publicDomain = true, _Step.result),
        ),
      ],
    ),
    _Step.commercial => _Question(
      prompt: l10n.licenseChooserCommercialPrompt,
      onBack: () => setState(() => _step = _Step.rights),
      options: [
        _Option(
          label: l10n.licenseChooserYes,
          detail: l10n.licenseChooserCommercialYesDetail,
          onTap: () => _answer(() => _commercial = true, _Step.adaptations),
        ),
        _Option(
          label: l10n.licenseChooserNo,
          detail: l10n.licenseChooserCommercialNoDetail,
          onTap: () => _answer(() => _commercial = false, _Step.adaptations),
        ),
      ],
    ),
    _Step.adaptations => _Question(
      prompt: l10n.licenseChooserAdaptationsPrompt,
      onBack: () => setState(() => _step = _Step.commercial),
      options: [
        for (final (adaptations, label, detail) in [
          (
            _Adaptations.yes,
            l10n.licenseChooserYes,
            l10n.licenseChooserAdaptationsYesDetail,
          ),
          (
            _Adaptations.shareAlike,
            l10n.licenseChooserAdaptationsShareAlike,
            l10n.licenseChooserAdaptationsShareAlikeDetail,
          ),
          (
            _Adaptations.no,
            l10n.licenseChooserNo,
            l10n.licenseChooserAdaptationsNoDetail,
          ),
        ])
          _Option(
            label: label,
            detail: detail,
            onTap: () =>
                _answer(() => _adaptations = adaptations, _Step.result),
          ),
      ],
    ),
    _Step.result => _Result(
      license: _license,
      summary: _summaryOf(l10n, _license),
      onBack: () => setState(
        () => _step = _publicDomain ? _Step.rights : _Step.adaptations,
      ),
      onUse: () => Navigator.of(context).pop(_license),
    ),
  };
}

/// What the licence [license], one the chooser recommends, lets others do.
String _summaryOf(AppLocalizations l10n, String license) => switch (license) {
  'CC0-1.0' => l10n.licenseSummaryCc0,
  'CC-BY-4.0' => l10n.licenseSummaryBy,
  'CC-BY-SA-4.0' => l10n.licenseSummaryBySa,
  'CC-BY-NC-4.0' => l10n.licenseSummaryByNc,
  'CC-BY-NC-SA-4.0' => l10n.licenseSummaryByNcSa,
  'CC-BY-ND-4.0' => l10n.licenseSummaryByNd,
  _ => l10n.licenseSummaryByNcNd,
};

/// A question with its answers, each a card to tap, and Back below them
/// from the second question on.
class const _Question({
  required final String prompt,
  required final List<_Option> options,
  final VoidCallback? onBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(prompt, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      for (final option in options) ...[option, const SizedBox(height: 8)],
      if (onBack != null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _BackButton(onPressed: onBack!),
        ),
    ],
  );
}

class const _BackButton({required final VoidCallback onPressed})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onPressed,
    icon: const Icon(LucideIcons.arrowLeft, size: 18),
    label: Text(AppLocalizations.of(context).licenseChooserBack),
  );
}

/// An answer: what it is, and what it means.
class const _Option({
  required final String label,
  required final String detail,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    // A choice within the sheet, not a raised card.
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      title: Text(label),
      subtitle: Text(detail),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: onTap,
    ),
  );
}

/// The licence recommended: its identifier, what it lets others do, and a
/// link to its full terms; Back, and taking it.
class const _Result({
  required final String license,
  required final String summary,
  required final VoidCallback onBack,
  required final VoidCallback onUse,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final terms = licenseUrl(license);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.licenseChooserRecommended,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(license, style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(summary, style: theme.textTheme.bodyMedium),
                if (terms != null) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => launchUrl(terms),
                    borderRadius: BorderRadius.circular(4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '$terms',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          LucideIcons.externalLink,
                          size: 14,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _BackButton(onPressed: onBack),
            const Spacer(),
            FilledButton(onPressed: onUse, child: Text(l10n.licenseChooserUse)),
          ],
        ),
      ],
    );
  }
}
