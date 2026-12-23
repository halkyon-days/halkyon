import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/offline_maps.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/routes_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_import.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's routes as home lists them (ADR 0030, D44): by name, each
/// with its distance and climb; a new one planned on the map.
class const RoutesList({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final offline = PersonScope.of<TaygetePerson>(context).offlineMaps?.kept;
    return ValueListenableBuilder(
      valueListenable: offline ?? ValueNotifier(const <String, KeptMap>{}),
      builder: (context, kept, _) => BlocBuilder<RoutesCubit, RoutesState>(
        builder: (context, state) {
          if (!state.loaded) {
            return const Center(child: AppLoadingIndicator());
          }
          final routes = state.visible;
          return ListView(
            // Room for the screen's button, and for what floats over the foot
            // (the navigation bar on a phone), the body's bottom padding.
            padding: EdgeInsets.only(
              bottom: 88 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              for (final row in [
                ListTile(
                  leading: const Icon(LucideIcons.plus),
                  title: Text(l10n.routesNew),
                  onTap: () => openRouteScreen(
                    context,
                    const RouteContent(
                      name: '',
                      profile: RouteProfile.run,
                      waypoints: [],
                    ),
                  ),
                ),
                if (PersonScope.of<TaygetePerson>(context).routeFiles != null)
                  ListTile(
                    leading: const Icon(LucideIcons.fileInput),
                    title: Text(l10n.routesBringIn),
                    onTap: () => pickRoute(context),
                  ),
                if (routes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: EmptyListMessage(
                      icon: LucideIcons.route,
                      title: l10n.routesEmptyTitle,
                      hint: l10n.routesEmptyHint,
                    ),
                  ),
                for (final route in routes)
                  switch (route.content) {
                    final content? => ListTile(
                      leading: const Icon(LucideIcons.route),
                      title: Text(content.name),
                      subtitle: Text(routeSummary(l10n, locale, content)),
                      trailing: kept.containsKey(route.id)
                          ? Icon(
                              LucideIcons.hardDriveDownload,
                              semanticLabel: l10n.routeKeptOffline,
                            )
                          : null,
                      onTap: () =>
                          openRouteScreen(context, content, id: route.id),
                    ),
                    null => ListTile(
                      leading: const Icon(LucideIcons.lock),
                      title: Text(l10n.routeLocked),
                    ),
                  },
              ])
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: readableContentMaxWidth,
                    ),
                    child: row,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
