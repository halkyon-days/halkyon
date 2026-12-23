import 'dart:async';
import 'dart:convert';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/gpx.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_files.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_speech.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Brings [file] in as a new route (ADR 0030, D45): asks whether it is
/// planned along the paths or kept as drawn, then opens it to be named and
/// saved; says so where the file holds no route.
Future<void> bringInRoute(BuildContext context, OpenedFile file) async {
  final l10n = AppLocalizations.of(context);
  final gpx = readGpx(
    utf8.decode(file.bytes, allowMalformed: true),
    fallbackName: p.basenameWithoutExtension(file.name),
  );
  if (gpx == null) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.routeNotGpx)));
    return;
  }
  final snapped = await showModalBottomSheet<bool>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(
              l10n.routeBringInTitle(gpx.name),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ListTile(
            leading: const Icon(LucideIcons.route),
            title: Text(l10n.routeBringInSnap),
            subtitle: Text(l10n.routeBringInSnapHint),
            onTap: () => Navigator.of(context).pop(true),
          ),
          ListTile(
            leading: const Icon(LucideIcons.penLine),
            title: Text(l10n.routeBringInDrawn),
            subtitle: Text(l10n.routeBringInDrawnHint),
            onTap: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ),
  );
  if (snapped == null || !context.mounted) {
    return;
  }
  await openRouteScreen(
    context,
    snapped
        ? snappedRoute(gpx, RouteProfile.run)
        : drawnRoute(gpx, RouteProfile.run),
  );
}

/// Picks a GPX file and brings it in ([bringInRoute]).
Future<void> pickRoute(BuildContext context) async {
  final files = PersonScope.of<TaygetePerson>(context).routeFiles;
  final file = await files?.pick();
  if (file != null && context.mounted) {
    await bringInRoute(context, file);
  }
}

/// Hands [route] on as GPX: to the share sheet on Android, else saved where
/// the person chooses; its turns named in the app's language.
Future<void> shareRoute(BuildContext context, RouteContent route) async {
  final l10n = AppLocalizations.of(context);
  final files = PersonScope.of<TaygetePerson>(context).routeFiles;
  if (files == null) {
    return;
  }
  final name = route.name.trim().replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ');
  await files.share(
    name: '${name.isEmpty ? 'route' : name}.gpx',
    bytes: utf8.encode(gpxOf(route, turnName: (hint) => turnText(l10n, hint))),
  );
}

/// Over [child], which is under the navigator: brings in each GPX file
/// Android hands Taygete (D45).
class const RouteFilesListener({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<RouteFilesListener> createState() => _RouteFilesListenerState();
}

class _RouteFilesListenerState() extends State<RouteFilesListener> {
  StreamSubscription<OpenedFile>? _opened;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final files = PersonScope.of<TaygetePerson>(context).routeFiles;
    if (files == null || _opened != null) {
      return;
    }
    _opened = files.opened.listen((file) {
      if (mounted) {
        unawaited(bringInRoute(context, file));
      }
    });
  }

  @override
  void dispose() {
    unawaited(_opened?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
