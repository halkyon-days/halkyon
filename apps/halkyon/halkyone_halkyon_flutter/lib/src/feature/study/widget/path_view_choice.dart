import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:material_ui/material_ui.dart';

/// How learning paths show, Steps or Scroll (decided 10 Nov 2026), [view]
/// chosen, [onChosen] called with another; none chosen while [view] is
/// null, as before the settings were read. In Settings › Study and the
/// session settings.
class const PathViewChoice({
  required final PathView? view,
  required final ValueChanged<PathView> onChosen,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Explained by the Study section's question mark (27 Nov 2026).
          Text(
            l10n.settingsPathView,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 8),
          SegmentedButton<PathView>(
            segments: [
              ButtonSegment(
                value: PathView.steps,
                label: Text(l10n.pathViewSteps),
              ),
              ButtonSegment(
                value: PathView.scroll,
                label: Text(l10n.pathViewScroll),
              ),
            ],
            selected: {?view},
            emptySelectionAllowed: view == null,
            onSelectionChanged: view == null
                ? null
                : (chosen) => onChosen(chosen.single),
          ),
        ],
      ),
    );
  }
}
