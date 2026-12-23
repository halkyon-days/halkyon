import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/favourite_studysets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Home's Favourites (the developer's, 17 Nov 2026, in place of the
/// library's shelf of them): every starred studyset not archived, topics
/// too, in the sidebar's order and from its source ([FavouriteStudysets]),
/// each a compact card with its icon and title, a topic naming the
/// studyset it sits in below, opening it as Pick up learning does. In a
/// row that scrolls sideways on a phone, so that many favourites keep
/// Home short; in a grid wider up. With none it takes no room, but while
/// the dashboard is arranged ([placeholder]).
class const FavouritesCard({final bool placeholder = false, super.key})
    extends StatelessWidget {
  /// How high a chip is.
  static const chipHeight = 40.0;

  /// The widest the section is where its chips still scroll sideways.
  static const rowUpTo = 480.0;

  @override
  Widget build(BuildContext context) => FavouriteStudysets(
    builder: (context, favourites) {
      final l10n = AppLocalizations.of(context);
      if (favourites.studysets.isEmpty) {
        return placeholder
            ? Card(
                child: ListTile(
                  leading: const Icon(LucideIcons.heart),
                  title: Text(l10n.favouritesTitle),
                  subtitle: Text(l10n.homeFavouritesPlaceholder),
                ),
              )
            : const SizedBox.shrink();
      }
      Widget chip(Studyset studyset) => _Favourite(
        studyset: studyset,
        within: favourites.within[studyset.id],
      );
      return Padding(
        // The gap below, kept here as Pick up learning keeps its own.
        padding: const EdgeInsets.only(bottom: 16),
        // One card of chips (the developer's list of 17 Dec 2026): a row
        // scrolling sideways on a phone, wrapping wider.
        child: HomeCard(
          title: l10n.favouritesTitle,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth <= rowUpTo) {
                return SizedBox(
                  height: chipHeight,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: favourites.studysets.length,
                    separatorBuilder: (context, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) =>
                        chip(favourites.studysets[index]),
                  ),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final studyset in favourites.studysets) chip(studyset),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

/// A favourite on Home, a chip: its icon, its title, and the studyset it sits in
/// where it is a topic ([within]); a tap opens it.
class const _Favourite({
  required final Studyset studyset,
  required final String? within,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final within = this.within;
    final muted = theme.textTheme.labelLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w400,
    );
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // In the Library tab, as the sidebar's favourites open: pushed over
        // Home, it stayed Home's screen after going up its path (the
        // developer's, 18 Nov 2026).
        onTap: () => context.go(RoutePaths.studyset(studyset.id)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: FavouritesCard.chipHeight,
            maxHeight: FavouritesCard.chipHeight,
            maxWidth: 280,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 16, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme.merge(
                  data: const IconThemeData(size: 18),
                  child: favouriteIconOf(context, studyset),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: CutText(
                    studyset.content.title,
                    maxLines: 1,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                if (within != null) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: CutText(
                      l10n.homeFavouriteIn(within),
                      maxLines: 1,
                      style: muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
