import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the task of each notification tapped, a reminder's or a notice's
/// (Halkyon's ADR 0054, D8), over Today, through the route that names it
/// (`?task=`, ADR 0033, D41); the one that started the app too.
class const OpensTappedTasks({
  required final GoRouter router,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<OpensTappedTasks> createState() => _OpensTappedTasksState();
}

class _OpensTappedTasksState() extends State<OpensTappedTasks> {
  StreamSubscription<String>? _taps;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _taps ??= PersonScope.of<MyrmexPerson>(context).reminders.openedTasks
        .listen(
          (taskId) => widget.router.go(
            Uri(
              path: MyrmexPaths.today,
              queryParameters: {'task': taskId},
            ).toString(),
          ),
        );
  }

  @override
  void dispose() {
    unawaited(_taps?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
