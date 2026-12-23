import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The library's credits and licences (ADR 0038, D16), from Settings beside
/// About: every item, whom it is credited to and under which licence, as
/// the operator's manifest says and the licences ask to show.
class const LibraryCreditsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = context.watch<LibraryCubit>().state.catalogue.items;
    return TopGradient(
      background: theme.colorScheme.surfaceContainerLow,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(l10n.libraryCredits),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    l10n.libraryCreditsIntro(AppScope.of(context).serverName),
                  ),
                ),
                if (items.isNotEmpty)
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        for (final item in items)
                          ListTile(
                            title: Text(item.title),
                            subtitle: Text(
                              '${l10n.libraryCredit}: ${item.credit}\n'
                              '${l10n.libraryLicence}: ${item.licence}'
                              '${item.licenceUrl == null ? '' : '\n${item.licenceUrl}'}',
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
