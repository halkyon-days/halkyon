import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The icon a project shows wherever it is named: the Inbox's tray, a
/// shared project's people (ADR 0052, as Todoist marks one), else `#`;
/// the Inbox's for none ([project] not known).
IconData projectIconOf(StoredProject? project) => switch (project) {
  null || StoredProject(inbox: true) => LucideIcons.inbox,
  StoredProject(isShared: true) => LucideIcons.users,
  _ => LucideIcons.hash,
};
