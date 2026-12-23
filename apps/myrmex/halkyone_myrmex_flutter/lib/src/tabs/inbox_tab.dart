import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:material_ui/material_ui.dart';

/// Inbox (ADR 0033, D2): the tasks put in no project of their own, the
/// Inbox's list as any project's ([ProjectScreenBody]), with its sections.
class const InboxTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inbox = context.select<MyrmexCubit, String?>(
      (cubit) => cubit.state.inboxId,
    );
    return ProjectScreenBody(
      title: AppLocalizations.of(context).shellTabInbox,
      projectId: inbox,
    );
  }
}
