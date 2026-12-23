import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [change] on the person's tasks at once while [write] makes it
/// (optimistic state, [MyrmexCubit.showing]), and returns what [write]
/// returns. Where it fails, the tasks show as they are again and a snack
/// bar says so, the keys or a file to move missing, the project only
/// viewed, or not, and it returns
/// null.
///
/// What it needs of [context] it takes before anything waits, so the
/// widget asking may go meanwhile (the selection's bar, as choosing ends).
Future<T?> writeTasks<T>(
  BuildContext context, {
  required TaskChange change,
  required Future<T> Function() write,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final myrmex = context.read<MyrmexCubit>();
  try {
    return await myrmex.showing(change, write);
  } on KeysMissing {
    messenger.showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
  } on ViewOnly {
    // A Viewer of a shared project (ADR 0052, D12).
    messenger.showSnackBar(SnackBar(content: Text(l10n.projectViewOnly)));
  } on AttachmentFileMissing {
    // A task moved across spaces takes its files along (ADR 0052, D18).
    messenger.showSnackBar(SnackBar(content: Text(l10n.taskMoveFileMissing)));
  } on Object catch (error, st) {
    log(
      'A change to tasks not saved',
      name: 'Myrmex',
      error: error,
      stackTrace: st,
    );
    messenger.showSnackBar(SnackBar(content: Text(l10n.tasksNotSaved)));
  }
  return null;
}
