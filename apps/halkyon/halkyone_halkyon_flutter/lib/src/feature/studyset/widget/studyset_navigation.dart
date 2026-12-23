import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

// The screens behind a studyset are its path (decided 2026-10-11): below
// "Japanese › Grammar › Tae Kim's Grammar Guide" lie Grammar's screen, then
// Japanese's, then the library. So the back button, Android's back (whose
// preview shows the screen it leads to), iOS's swipe from the edge and the
// path's steps all lead one level up, as Android's principles of navigation
// ask: a screen opened from elsewhere gets the screens it sits in beneath
// it, as if reached step by step.

/// Opens the studyset [id] in the library tab with the screens of the
/// studysets it sits in beneath it, the top level first; [all] are the
/// person's studysets. With [importContent], its screen asks what to import
/// into it as it opens.
void openStudyset(
  BuildContext context,
  String id,
  List<Studyset> all, {
  bool importContent = false,
}) {
  final router = GoRouter.of(context);
  final path = [for (final studyset in ancestorsOf(id, all)) studyset.id, id];
  String location(String each) => each == id && importContent
      ? _importing(each)
      : RoutePaths.studyset(each);
  router.go(location(path.first));
  for (final next in path.skip(1)) {
    unawaited(router.push<void>(location(next)));
  }
}

/// The studyset [id]'s screen, asking what to import into it as it opens.
String _importing(String id) => '${RoutePaths.studyset(id)}?import=content';

/// Opens the studyset [id] from the screen of the studyset [from] it sits
/// in, at any depth: the screens of the studysets between them come in
/// beneath it. From anywhere else, as [openStudyset] does.
void openStudysetWithin(
  BuildContext context, {
  required String from,
  required String id,
  required List<Studyset> all,
  bool importContent = false,
}) {
  final ancestors = [for (final studyset in ancestorsOf(id, all)) studyset.id];
  final start = ancestors.indexOf(from);
  if (start < 0) {
    openStudyset(context, id, all, importContent: importContent);
    return;
  }
  final router = GoRouter.of(context);
  for (final next in [...ancestors.skip(start + 1), id]) {
    unawaited(
      router.push<void>(
        next == id && importContent
            ? _importing(next)
            : RoutePaths.studyset(next),
      ),
    );
  }
}

/// Goes up to the screen of the studyset [id], closing those above it; to
/// the library without one. Where its screen isn't beneath (a stack built
/// before this rule), it opens anew as [openStudyset] does.
void goUpTo(BuildContext context, String? id, List<Studyset> all) {
  if (id == null) {
    context.go(RoutePaths.library);
    return;
  }
  final location = RoutePaths.studyset(id);
  var found = false;
  Navigator.of(context).popUntil((route) {
    found = route.settings.name == location;
    return found || route.isFirst;
  });
  if (!found) {
    openStudyset(context, id, all);
  }
}

/// A studyset's back button, one level up; held down, it lists every level
/// above, the nearest first and the library last, as iOS's back buttons do
/// (since iOS 14), to go up to any of them at once.
class const StudysetBackButton({
  /// The studysets the shown one sits in, from the top level down.
  required final List<Studyset> ancestors,

  /// All the person's studysets, for [goUpTo].
  required final List<Studyset> all,

  /// Whether it leads anywhere: not while something runs that leaving would
  /// cut off, as an import; it is greyed then.
  final bool enabled = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final back = MaterialLocalizations.of(context).backButtonTooltip;
    return MenuAnchor(
      menuChildren: [
        for (final ancestor in ancestors.reversed)
          MenuItemButton(
            onPressed: () => goUpTo(context, ancestor.id, all),
            child: Text(ancestor.content.title),
          ),
        MenuItemButton(
          onPressed: () => goUpTo(context, null, all),
          child: Text(AppLocalizations.of(context).libraryTitle),
        ),
      ],
      builder: (context, menu, _) => GestureDetector(
        onLongPress: enabled ? menu.open : null,
        // The name shows under the pointer, but a long press is the list's:
        // a tooltip would take it on a touch screen.
        child: Tooltip(
          message: back,
          triggerMode: TooltipTriggerMode.manual,
          child: IconButton(
            icon: const BackButtonIcon(),
            onPressed: enabled ? () => Navigator.maybePop(context) : null,
          ),
        ),
      ),
    );
  }
}
