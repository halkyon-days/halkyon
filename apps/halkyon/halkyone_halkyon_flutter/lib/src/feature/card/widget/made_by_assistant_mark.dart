import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The sparkle on a card an assistant or Halkyon's agent made and nobody
/// edited since (`Card.madeByAssistant`), saying so under the mouse or a
/// long press (the developer's, 18 Nov 2026, as Vaia marks its own).
class const MadeByAssistantMark({final double size = 16, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: AppLocalizations.of(context).cardMadeByAssistant,
    child: Icon(
      LucideIcons.sparkles,
      size: size,
      color: Theme.of(context).colorScheme.primary,
    ),
  );
}
