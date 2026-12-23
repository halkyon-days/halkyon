import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The members of [project]'s space a task there may be assigned to (ADR
/// 0052, D7, D12): its Owner and Editors, as the device keeps them; none
/// for a project of the person's own.
List<SpaceFace> assignableIn(BuildContext context, StoredProject? project) =>
    switch (project?.sharedIn) {
      final space? => [
        for (final face in PersonScope.of<MyrmexPerson>(
          context,
        ).spaceFaces.of(space))
          if (face.role != SpaceRole.viewer) face,
      ],
      null => const [],
    };

/// Who [content], a task of [project], is assigned to, as the device keeps
/// its members; none where nobody is, or they left (D7).
SpaceFace? assigneeOf(
  BuildContext context,
  StoredProject? project,
  TaskContent content,
) => switch ((project?.sharedIn, content.assigneeId)) {
  (final space?, final member?) => PersonScope.of<MyrmexPerson>(
    context,
  ).spaceFaces.of(space).where((face) => face.member == member).firstOrNull,
  _ => null,
};

/// The key of the task sheet's *Assign* chip.
const assignChipKey = Key('assign-chip');

/// Asks whom of [members] to assign a task to, [current] ticked, *Nobody*
/// first (D7); the membership chosen, a null one for nobody, or null where
/// the person changed their mind.
Future<({String? member})?> pickAssignee(
  BuildContext context,
  List<SpaceFace> members,
  String? current,
) {
  final l10n = AppLocalizations.of(context);
  Widget? ticked(String? member) =>
      member == current ? const Icon(LucideIcons.check) : null;
  return showDialog<({String? member})>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.taskAssignTitle),
      children: [
        ListTile(
          leading: const Icon(LucideIcons.userX),
          title: Text(l10n.taskAssignNobody),
          trailing: ticked(null),
          onTap: () => Navigator.of(context).pop((member: null)),
        ),
        for (final face in members)
          ListTile(
            leading: MemberFace(face: face, size: 32),
            title: Text(
              face.you
                  ? l10n.taskAssignYou(memberNameOf(face))
                  : memberNameOf(face),
            ),
            trailing: ticked(face.member),
            onTap: () => Navigator.of(context).pop((member: face.member)),
          ),
        if (members.length < 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(
              l10n.taskAssignNoMembers,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    ),
  );
}
