import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/model/attachment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// Everything of the person's that Todo's screens show, as it stands on
/// this device (ADR 0033, D8): their projects (the Inbox first), sections,
/// tasks and labels, those that open, and their settings; and how many rows
/// of each kind don't.
final class const MyrmexState({
  final bool loaded = false,
  final List<StoredProject> projects = const [],
  final List<StoredSection> sections = const [],
  final List<OpenTask> tasks = const [],
  final List<StoredLabel> labels = const [],

  /// Their filters that open, in their order (D35).
  final List<StoredFilter> filters = const [],

  /// Their comments that open, oldest first (D36).
  final List<StoredComment> comments = const [],

  /// Their attachments that open, oldest first (Halkyon's ADR 0043).
  final List<StoredAttachment> attachments = const [],

  /// Their settings of Todo's, as at first until read.
  final MyrmexSettings settings = const MyrmexSettings(),

  /// How many rows don't open on this device: another device of the
  /// person's wrote them before this one held the keys, or the instance
  /// made them up.
  final int locked = 0,
}) with Equatable {
  /// The Inbox's ID; null before the Inbox is there.
  String? get inboxId => projects
      .where((project) => project.inbox)
      .map((project) => project.id)
      .firstOrNull;

  /// The comments on the task [taskId], oldest first.
  List<StoredComment> commentsOn(String taskId) => [
    for (final comment in comments)
      if (comment.content!.taskId == taskId) comment,
  ];

  /// The files attached to the task [taskId]'s description, oldest first.
  List<StoredAttachment> attachmentsOf(String taskId) => [
    for (final attachment in attachments)
      if (attachment.content!.taskId == taskId &&
          attachment.content!.commentId == null)
        attachment,
  ];

  /// The files attached to the comment [commentId], oldest first.
  List<StoredAttachment> attachmentsOfComment(String commentId) => [
    for (final attachment in attachments)
      if (attachment.content!.commentId == commentId) attachment,
  ];

  /// The project [id], opened; null for one gone or locked.
  StoredProject? projectOf(String id) => projects
      .where((project) => project.id == id && project.content != null)
      .firstOrNull;

  /// The colour the project [id] shows in, its own or inherited
  /// (`colorOfProject`); none: the theme's.
  PaletteColor? colorOf(String id) => colorOfProject(projects, id);

  /// The sections of the project [projectId] that open, in their order.
  List<StoredSection> sectionsOf(String projectId) => [
    for (final section in sections)
      if (section.content?.projectId == projectId) section,
  ]..sort((a, b) => a.content!.position.compareTo(b.content!.position));

  /// This state with [tasks] in place of its tasks.
  MyrmexState withTasks(List<OpenTask> tasks) => MyrmexState(
    loaded: loaded,
    projects: projects,
    sections: sections,
    tasks: tasks,
    labels: labels,
    filters: filters,
    comments: comments,
    attachments: attachments,
    settings: settings,
    locked: locked,
  );

  /// The task [id]; null for one gone or locked.
  OpenTask? taskOf(String id) =>
      tasks.where((task) => task.id == id).firstOrNull;

  @override
  List<Object?> get props => [
    loaded,
    projects,
    sections,
    tasks,
    labels,
    filters,
    comments,
    attachments,
    settings,
    locked,
  ];
}

/// A change to the person's tasks as a write is making it.
typedef TaskChange = List<OpenTask> Function(List<OpenTask> tasks);

/// Reads the person's data into [MyrmexState], and again whenever it changes
/// here or a sync brings changes from their other devices.
///
/// What a write is changing shows at once ([showing], optimistic state): a
/// person ticking a task, or a hundred chosen, sees it done before the
/// device has sealed and kept it.
class MyrmexCubit(final MyrmexPerson _myrmex) extends Cubit<MyrmexState> {
  this : super(const MyrmexState());

  /// The state as last read, before the changes under way.
  MyrmexState _read = const MyrmexState();

  /// The changes under way, shown on every state read until each is done.
  final _changes = <TaskChange>[];

  final _subscriptions = <StreamSubscription<void>>[];
  late final _reads = CoalescingRunner(
    _readAll,
    onError: (error, stackTrace) =>
        log("The person's tasks not read: $error", name: 'Todo'),
  );

  /// Reads it all, and follows every change.
  void open() {
    for (final changes in [
      _myrmex.projects.changes,
      _myrmex.sections.changes,
      _myrmex.tasks.changes,
      _myrmex.labels.changes,
      _myrmex.filters.changes,
      _myrmex.comments.changes,
      _myrmex.own.changes,
      _myrmex.attachments.changes,
      _myrmex.settings.changes,
    ]) {
      _subscriptions.add(changes.listen((_) => unawaited(_reads.run())));
    }
    unawaited(_reads.run());
  }

  /// Shows [change] on the tasks at once, while [write] makes it, and on
  /// every state read meanwhile; returns what [write] returns. Where it
  /// fails, the tasks show as they are again at once, and it throws as
  /// [write] did, for the caller to say so.
  Future<T> showing<T>(TaskChange change, Future<T> Function() write) async {
    _changes.add(change);
    _show();
    try {
      return await write();
    } on Object {
      _changes.remove(change);
      _show();
      rethrow;
    } finally {
      // Done, the state read next holds what it wrote.
      _changes.remove(change);
      unawaited(_reads.run());
    }
  }

  /// Emits the state as read with the changes under way.
  void _show() {
    if (!isClosed) {
      emit(
        _read.withTasks(
          _changes.fold(_read.tasks, (tasks, change) => change(tasks)),
        ),
      );
    }
  }

  Future<void> _readAll() async {
    final projects = await _myrmex.projects.all();
    final sections = await _myrmex.sections.all();
    final tasks = await _myrmex.tasks.all();
    final labels = await _myrmex.labels.all();
    final filters = await _myrmex.filters.all();
    final comments = await _myrmex.comments.all();
    final attachments = await _myrmex.attachments.all();
    final settings = await _myrmex.settings.read();
    if (isClosed) {
      return;
    }
    _read = MyrmexState(
      loaded: true,
      projects: projects,
      sections: [
        for (final section in sections)
          if (section.content != null) section,
      ],
      tasks: openTasks(tasks),
      labels: [
        for (final label in labels)
          if (label.content != null) label,
      ],
      filters: [
        for (final filter in filters)
          if (filter.content != null) filter,
      ]..sort((a, b) => a.content!.position.compareTo(b.content!.position)),
      comments:
          [
            for (final comment in comments)
              if (comment.content != null) comment,
          ]..sort(
            (a, b) => a.content!.writtenAt.compareTo(b.content!.writtenAt),
          ),
      attachments: [
        for (final attachment in attachments)
          if (attachment.content != null) attachment,
      ],
      settings: settings,
      locked: [
        ...projects.map((row) => row.content),
        ...sections.map((row) => row.content),
        ...tasks.map((row) => row.content),
        ...labels.map((row) => row.content),
        ...filters.map((row) => row.content),
        ...comments.map((row) => row.content),
        ...attachments.map((row) => row.content),
      ].where((content) => content == null).length,
    );
    _show();
  }

  @override
  Future<void> close() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await super.close();
  }
}
