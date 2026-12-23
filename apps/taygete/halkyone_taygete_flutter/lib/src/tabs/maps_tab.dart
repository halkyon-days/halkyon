import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/routes_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/routes_list.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/routes_map.dart';
import 'package:halkyone_taygete_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Maps (ADR 0030, D60): the person's routes (D44) on a map and in a list,
/// and planning another. Below expanded windows the map stands above the
/// list; from there on they are two panes, the list beside the map, as
/// Material's list–detail layout; without a route to draw, the list alone.
class const MapsTab({super.key}) extends StatelessWidget {
  static const double _listWidth = 400;

  @override
  Widget build(BuildContext context) {
    final drawn = context.select<RoutesCubit, bool>(
      (cubit) => drawnRoutes(cubit.state).isNotEmpty,
    );
    final map = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: const RoutesMap(),
      ),
    );
    return TabScreen(
      title: AppLocalizations.of(context).shellTabMaps,
      body: switch ((drawn, context.windowSize)) {
        (false, _) => const RoutesList(),
        (true, WindowSize.compact || WindowSize.medium) => Column(
          children: [
            SizedBox(
              height: (MediaQuery.sizeOf(context).height * 0.4).clamp(
                200,
                360,
              ),
              child: map,
            ),
            const Expanded(child: RoutesList()),
          ],
        ),
        (true, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(width: _listWidth, child: RoutesList()),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: map,
              ),
            ),
          ],
        ),
      },
    );
  }
}
