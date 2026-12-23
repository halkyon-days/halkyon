import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_look.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's favourite studysets, and which holds a studyset: the
/// nearest favourite among it and the studysets above it, so a favourite
/// counts as open while it or any of its topics shows (the developer's, 17
/// Nov 2026); the innermost where favourites hold favourites.
final class const Favourites({
  /// The favourites, in the library's order.
  required final List<Studyset> studysets,

  /// Every studyset's parent, by their IDs.
  final Map<String, String?> parents = const {},

  /// The title of the studyset each favourite topic sits in, by the
  /// topic's ID; none for one at the top level (Home names it, the
  /// developer's, 17 Nov 2026).
  final Map<String, String> within = const {},
}) {
  /// The ID of the favourite holding the studyset [id], or being it; null
  /// for none, or no studyset.
  String? holding(String? id) {
    final favourites = {for (final studyset in studysets) studyset.id};
    final seen = <String>{};
    for (var at = id; at != null && seen.add(at); at = parents[at]) {
      if (favourites.contains(at)) {
        return at;
      }
    }
    return null;
  }
}

/// The ID of the studyset whose screen, or one of its own (notes, paths,
/// its dictionary), [location] shows inside the tabs; null for none.
String? studysetShownAt(Uri location) => switch (location.pathSegments) {
  ['library', 'studysets', final id, ...] || ['studysets', final id, ...] => id,
  _ => null,
};

/// The person's favourite studysets, as they change, handed to [builder]
/// (none outside a person's data, or before they are read): the frame's
/// rail and open sidebar list them (the developer's, 16 Nov 2026), and
/// Home (17 Nov 2026), each from the repository's one list.
class const FavouriteStudysets({
  required final Widget Function(BuildContext, Favourites) builder,
  super.key,
}) extends StatefulWidget {
  @override
  State<FavouriteStudysets> createState() => _FavouriteStudysetsState();
}

class _FavouriteStudysetsState() extends State<FavouriteStudysets> {
  StreamSubscription<List<Studyset>>? _watch;
  var _favourites = const Favourites(studysets: []);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _watch ??= PersonDependencies.maybeOf(context)?.studysets.watchAll().listen(
      (studysets) {
        final favourites = [
          for (final studyset in studysets)
            if (studyset.isStarred && !studyset.isArchived) studyset,
        ];
        final parents = {
          for (final studyset in studysets) studyset.id: studyset.parentId,
        };
        final titles = {
          for (final studyset in studysets) studyset.id: studyset.content.title,
        };
        final within = {
          for (final studyset in favourites)
            studyset.id: ?titles[studyset.parentId],
        };
        // Rebuilt only where what the rail shows, or what holds what,
        // changes.
        if (!listEquals(_shown(favourites), _shown(_favourites.studysets)) ||
            !mapEquals(parents, _favourites.parents) ||
            !mapEquals(within, _favourites.within)) {
          setState(
            () => _favourites = Favourites(
              studysets: favourites,
              parents: parents,
              within: within,
            ),
          );
        }
      },
      // A read that fails keeps those shown; the next change reads again.
      onError: (Object _) {},
    );
  }

  static List<Object?> _shown(List<Studyset> favourites) => [
    for (final studyset in favourites)
      (
        studyset.id,
        studyset.content.title,
        studyset.content.subject,
        studyset.content.colorName,
      ),
  ];

  @override
  void dispose() {
    unawaited(_watch?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _favourites);
}

/// A favourite's icon: its subject's, else a book, in its colour where it
/// has one, legible on the rail (and on Home's surface).
Widget favouriteIconOf(BuildContext context, Studyset studyset) {
  final theme = Theme.of(context);
  final colour = PaletteColor.byName(studyset.content.colorName)?.background;
  return Icon(
    Subject.byId(studyset.content.subject)?.icon ?? LucideIcons.bookOpen,
    color: colour == null
        ? null
        : readableTone(
            colour,
            brightness: theme.brightness,
            on: [theme.colorScheme.surface],
          ),
  );
}

/// The favourites on the closed rail, each opening its studyset, the one
/// [open] highlighted (its ID), a right click or a long press opening its
/// menu lifted over the dimmed screen, as a Library card's (the
/// developer's, 19 Dec 2026). Nothing while there are none; Settings says
/// whether the rail lists them at all (`DeviceSettings.favouritesOnRail`).
List<Widget> favouriteRailItems(
  BuildContext context,
  List<Studyset> favourites, {
  String? open,
}) {
  RailItem item(Studyset studyset, {VoidCallback? onMenu}) => RailItem(
    label: studyset.content.title,
    icon: favouriteIconOf(context, studyset),
    selected: studyset.id == open,
    onTap: () => context.go(RoutePaths.studyset(studyset.id)),
    onMenu: onMenu,
  );
  return [
    for (final studyset in favourites)
      Builder(
        builder: (context) => item(
          studyset,
          onMenu: () => unawaited(
            _showFavouriteMenu(
              context,
              studyset,
              lifted: (context) => item(studyset),
            ),
          ),
        ),
      ),
  ];
}

/// A favourite's menu, [lifted] over the dimmed screen where [context]
/// shows it: Open, and Remove from favourites, which takes its heart away
/// as the Library card's does.
Future<void> _showFavouriteMenu(
  BuildContext context,
  Studyset studyset, {
  required WidgetBuilder lifted,
}) async {
  unawaited(HapticFeedback.selectionClick());
  final l10n = AppLocalizations.of(context);
  final studysets = PersonDependencies.of(context).studysets;
  final router = GoRouter.of(context);
  final chosen = await showLiftedMenu<_FavouriteAction>(
    context: context,
    lifted: lifted,
    entries: [
      (
        value: _FavouriteAction.open,
        icon: LucideIcons.squareArrowOutUpRight,
        label: l10n.favouritesOpen,
        destroys: false,
      ),
      (
        value: _FavouriteAction.remove,
        icon: LucideIcons.heartOff,
        label: l10n.studysetUnfavorite,
        destroys: false,
      ),
    ],
  );
  switch (chosen) {
    case _FavouriteAction.open:
      router.go(RoutePaths.studyset(studyset.id));
    case _FavouriteAction.remove:
      await studysets.unstar(studyset.id);
    case null:
      break;
  }
}

/// The favourites in the open sidebar, under their heading, as Myrmex's,
/// the one [open] outlined as on the rail (its ID; halkyone_ui's
/// [SidebarItem], 17 Nov 2026); the heading folding them, as the
/// device keeps it ([folded], [onFolded]; the developer's, 17 Nov 2026).
/// Nothing while there are none.
class const FavouritesSidebarSection({
  required final List<Studyset> favourites,
  required final bool folded,
  required final ValueChanged<bool> onFolded,
  final String? open,
  super.key,
}) extends StatelessWidget {
  /// The section's name, as the device keeps it folded.
  static const name = 'favourites';

  @override
  Widget build(BuildContext context) {
    if (favourites.isEmpty) {
      return const SizedBox.shrink();
    }
    // The rows' icons under the tabs' icons, 40 from the start.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SidebarSection(
        title: AppLocalizations.of(context).favouritesTitle,
        folded: folded,
        onFolded: onFolded,
        children: [
          for (final studyset in favourites)
            // A right click or a long press opens its menu (the
            // developer's, 17 Nov 2026), lifted over the dimmed screen as a
            // Library card's (19 Dec 2026).
            Builder(
              builder: (context) {
                SidebarItem row() => SidebarItem(
                  selected: studyset.id == open,
                  icon: favouriteIconOf(context, studyset),
                  title: Text(studyset.content.title),
                  onTap: () => context.go(RoutePaths.studyset(studyset.id)),
                );
                void menu() => unawaited(
                  _showFavouriteMenu(
                    context,
                    studyset,
                    lifted: (context) => row(),
                  ),
                );
                return GestureDetector(
                  onSecondaryTap: menu,
                  onLongPress: menu,
                  child: row(),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// What a favourite's menu does.
enum _FavouriteAction() {
  open,
  remove,
}
