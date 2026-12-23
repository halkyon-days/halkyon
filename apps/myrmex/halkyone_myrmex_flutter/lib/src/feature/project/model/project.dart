import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// What a project is (ADR 0033, D6), as its sealed payload holds it: its
/// [name], its [color] from halkyone_ui's palette (D9; none: the theme's),
/// its [position] among the person's projects, smaller first, and how it
/// shows its tasks ([view], D17); since D28 its [description], the project
/// it is a sub-project of ([parentId]), whether it is a [favorite], and
/// the Display its Reset returns to ([defaultView]). The Inbox is told by
/// its row's ID, not by anything here (`ProjectRepository`), and shows
/// under the app's own word for it, whatever [name] holds.
final class const ProjectContent({
  required final String name,
  final PaletteColor? color,
  final double position = 0,

  /// How the project shows its tasks (D17).
  final ProjectView view = const ProjectView(),

  /// What the project is for, below its name in its editor (D28).
  final RichContent? description,

  /// The project it is a sub-project of (D28); none: a project of its own.
  final String? parentId,

  /// Whether Browse lists it among the Favorites too (D28).
  final bool favorite = false,

  /// The Display it is made with and its Reset returns to (D28): its
  /// layout as its editor picks it, the rest as at first.
  final ProjectView defaultView = const ProjectView(),

  /// The address of a calendar's feed whose events it shows beside its
  /// tasks, read-only (D39); none: no calendar.
  final String? calendarUrl,

  /// What its payload holds that this version doesn't know (as a task's,
  /// D18): written back as it was, so that a project changed here keeps
  /// what a newer version gave it.
  final Map<String, Object?> unknown = const {},
}) with Equatable {
  /// The Inbox's content, as the first device writes it.
  static const inbox = ProjectContent(name: '');

  /// The longest name its editor takes (D28, as Todoist's).
  static const maxNameLength = 120;

  /// Whether its Display is the one it was made with (D28).
  bool get viewIsDefault => view == defaultView;

  ProjectContent copyWith({
    String? name,
    PaletteColor? Function()? color,
    double? position,
    ProjectView? view,
    RichContent? description,
    String? Function()? parentId,
    bool? favorite,
    ProjectView? defaultView,
    String? Function()? calendarUrl,
  }) => ProjectContent(
    name: name ?? this.name,
    color: color == null ? this.color : color(),
    position: position ?? this.position,
    view: view ?? this.view,
    description: description ?? this.description,
    parentId: parentId == null ? this.parentId : parentId(),
    favorite: favorite ?? this.favorite,
    defaultView: defaultView ?? this.defaultView,
    calendarUrl: calendarUrl == null ? this.calendarUrl : calendarUrl(),
    unknown: unknown,
  );

  @override
  List<Object?> get props => [
    name,
    color,
    position,
    view,
    description,
    parentId,
    favorite,
    defaultView,
    calendarUrl,
    unknown,
  ];
}
