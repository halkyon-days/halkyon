import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/sharing/bloc/new_shares_cubit.dart';
import 'package:material_ui/material_ui.dart';

/// Marks the shared [space] seen as [child] first shows, a screen of a
/// item in it opened (Halkyon's ADR 0044, D40): no longer New in the
/// app's lists, nor listed in the Inbox. Nothing for an item not shared, or
/// one not new.
class const MarksShareSeen({
  required final String? space,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<MarksShareSeen> createState() => _MarksShareSeenState();
}

class _MarksShareSeenState() extends State<MarksShareSeen> {
  @override
  void initState() {
    super.initState();
    if (widget.space case final space?) {
      // After the first frame: the cubit emits, which rebuilds the lists
      // beneath, never while this builds.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<NewSharesCubit?>()?.seen(space);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
