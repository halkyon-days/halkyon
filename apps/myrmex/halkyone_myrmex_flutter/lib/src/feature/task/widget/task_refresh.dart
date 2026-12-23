import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/bloc/forecast_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// [child], a list of tasks, pulled down to sync now (the developer's
/// review, 3 Nov 2026, as Learn's lists): the spinner shows until the sync
/// is over. Where [fill], [child] is not scrollable itself (a list's empty
/// message) and is pulled in a room of the list's whole height
/// ([PullRoom]).
class const TaskRefresh({
  required final Widget child,
  final bool fill = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppRefreshIndicator(
    // Their calendars fetched again too (D39), and the forecasts (D40).
    onRefresh: () => Future.wait([
      syncAndWait(context.read<SyncStatusBloc>()),
      context.read<CalendarCubit>().refresh(),
      context.read<ForecastCubit>().refresh(),
    ]),
    child: fill ? PullRoom(child: child) : child,
  );
}

/// [child], not scrollable itself (a list's empty message), in a room of
/// the list's whole height that a [TaskRefresh] around it can pull.
class const PullRoom({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CustomScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [SliverFillRemaining(hasScrollBody: false, child: child)],
  );
}
