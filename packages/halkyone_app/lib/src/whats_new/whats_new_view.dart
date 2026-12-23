import 'dart:async';

import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/whats_new/whats_new.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Hands the app's [whatsNew] down, with whether the device ran the app
/// before it showed what's new ([usedBefore]): an app puts it around its
/// router, made once as it starts. Without one, nothing shows.
class const WhatsNewScope({
  required final WhatsNew whatsNew,
  required final bool usedBefore,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The scope above [context], if any.
  static WhatsNewScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WhatsNewScope>();

  @override
  bool updateShouldNotify(WhatsNewScope oldWidget) =>
      whatsNew != oldWidget.whatsNew || usedBefore != oldWidget.usedBefore;
}

/// Shows what changed since the device showed it last, once, as [child]
/// (an app's tabs) first shows after an update ([WhatsNew.unseen]).
class const WhatsNewOnUpdate({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<WhatsNewOnUpdate> createState() => _WhatsNewOnUpdateState();
}

class _WhatsNewOnUpdateState() extends State<WhatsNewOnUpdate> {
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) {
      return;
    }
    _asked = true;
    final scope = WhatsNewScope.maybeOf(context);
    if (scope != null) {
      unawaited(_show(scope));
    }
  }

  Future<void> _show(WhatsNewScope scope) async {
    final releases = await scope.whatsNew.unseen(
      language: Localizations.localeOf(context).languageCode,
      usedBefore: scope.usedBefore,
    );
    if (releases.isNotEmpty && mounted) {
      await showWhatsNew(context, releases);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Shows [releases]' changes in a sheet, newest first, each under its
/// version.
Future<void> showWhatsNew(
  BuildContext context,
  List<ReleaseChanges> releases,
) => showAdaptiveSheet<void>(
  context,
  builder: (context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.whatsNewTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, release) in releases.indexed) ...[
            Padding(
              padding: EdgeInsets.only(top: index == 0 ? 0 : 20, bottom: 8),
              child: Text(
                l10n.whatsNewVersion(release.version),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            for (final change in release.changes)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2, right: 12),
                      child: Icon(
                        LucideIcons.sparkle,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Expanded(child: Text(change)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  },
);

/// What's new in the version that runs, for an app's settings: tapped, its
/// changes in the sheet. Nothing where the app bundles none for it, or has
/// no [WhatsNewScope].
class const WhatsNewTile({super.key}) extends StatefulWidget {
  @override
  State<WhatsNewTile> createState() => _WhatsNewTileState();
}

class _WhatsNewTileState() extends State<WhatsNewTile> {
  Future<ReleaseChanges?>? _current;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _current ??= WhatsNewScope.maybeOf(context)?.whatsNew.current(
      language: Localizations.localeOf(context).languageCode,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<ReleaseChanges?>(
    future: _current,
    builder: (context, snapshot) {
      final release = snapshot.data;
      if (release == null) {
        return const SizedBox.shrink();
      }
      final l10n = HalkyonAppLocalizations.of(context);
      return ListTile(
        leading: const Icon(LucideIcons.sparkles),
        title: Text(l10n.whatsNewTitle),
        subtitle: Text(l10n.whatsNewVersion(release.version)),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () => showWhatsNew(context, [release]),
      );
    },
  );
}
