import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/sharing/bloc/members_waiting_cubit.dart';
import 'package:halkyone_app/src/sharing/bloc/space_faces_cubit.dart';
import 'package:halkyone_app/src/sharing/data/space_faces.dart';
import 'package:halkyone_app/src/sharing/sharing.dart';
import 'package:material_ui/material_ui.dart';

/// A shared item's members in its header (Halkyon's ADR 0049, D5): up
/// to four faces overlapping, then "+n" for the rest; [onTap] opens the
/// Share sheet with their list, after which they are read again. Nothing
/// before any is known, or [alone] where given. A member waiting on the
/// person for something (the app's [Sharing.waiting], Halkyon's ADR 0065,
/// D17) has a red dot on their face, or on "+n" where theirs isn't shown.
class const MemberFaces({
  /// The space.
  required final String space,
  required final Future<void> Function() onTap,

  /// Builds what shows in the faces' place while the space has nobody but
  /// one member (or none is known yet), handed [onTap] followed by reading
  /// the members again, so that someone invited from it brings the faces:
  /// where others are, their faces stand in for it (the developer's, 27 Nov
  /// 2026, Halkyon's Share button).
  final Widget Function(Future<void> Function() onTap)? alone,
  super.key,
}) extends StatelessWidget {
  /// How many faces show before "+n".
  static const shown = 4;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    // Keyed by the space, so another item's header reads its own.
    key: ValueKey(space),
    providers: [
      BlocProvider(
        create: (context) {
          final sharing = Sharing.of(context);
          return SpaceFacesCubit(sharing.faces, sharing.spaces, space)..load();
        },
      ),
      BlocProvider(
        create: (context) {
          final waiting = Sharing.of(context).waiting;
          return MembersWaitingCubit(
            () async => waiting == null ? const {} : await waiting.count(space),
          )..load();
        },
      ),
    ],
    child: BlocBuilder<SpaceFacesCubit, List<SpaceFace>>(
      builder: (context, faces) {
        final waiting = context.watch<MembersWaitingCubit>().state;
        Future<void> tapped() async {
          await onTap();
          if (context.mounted) {
            await Future.wait([
              context.read<SpaceFacesCubit>().load(),
              context.read<MembersWaitingCubit>().load(),
            ]);
          }
        }

        if (alone case final alone? when faces.length < 2) {
          return alone(tapped);
        }
        final total = waiting.values.fold(0, (sum, n) => sum + n);
        return MemberFacesRow(
          faces: faces,
          onTap: tapped,
          waiting: waiting,
          waitingLabel: total == 0
              ? null
              : Sharing.of(context).waiting?.label(context, total),
        );
      },
    ),
  );
}

/// [faces] as a shared item's header shows them (ADR 0049, D5): up to
/// [MemberFaces.shown] overlapping, then "+n" for the rest, [onTap] on a
/// tap; nothing for none. Today's members and the core's (ADR 0071, A36)
/// alike. A member with suggestions waiting, as [waiting] counts them by
/// handle, carries a dot (ADR 0065, D17), [waitingLabel] saying so to a
/// screen reader.
class const MemberFacesRow({
  required final List<SpaceFace> faces,
  required final Future<void> Function() onTap,
  final Map<String?, int> waiting = const {},
  final String? waitingLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (faces.isEmpty) {
      return const SizedBox.shrink();
    }
    const size = 32.0;
    const step = 22.0;
    const shown = MemberFaces.shown;
    final count = faces.length < shown ? faces.length : shown;
    final more = faces.length - count;
    final theme = Theme.of(context);
    final dot = theme.colorScheme.error;
    bool waits(SpaceFace face) => (waiting[face.handle] ?? 0) > 0;
    return Semantics(
      button: true,
      label: [
        for (final face in faces) memberNameOf(face),
        ?waitingLabel,
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: size + step * (count - 1),
                height: size,
                child: Stack(
                  children: [
                    for (var i = 0; i < count; i++)
                      Positioned(
                        left: step * i,
                        child: Tooltip(
                          message: memberNameOf(faces[i]),
                          child: Badge(
                            isLabelVisible: waits(faces[i]),
                            smallSize: 9,
                            backgroundColor: dot,
                            offset: const Offset(-2, 2),
                            child: MemberFace(face: faces[i], size: size),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (more > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Badge(
                    isLabelVisible: faces.skip(count).any(waits),
                    smallSize: 9,
                    backgroundColor: dot,
                    child: Text('+$more', style: theme.textTheme.labelLarge),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How a member is named beside their face: by their handle, else their
/// name.
String memberNameOf(SpaceFace face) => switch (face.handle) {
  final handle? => '@$handle',
  null => face.name,
};

/// One member's avatar, [size] across, ringed in the surface so they
/// overlap cleanly; their initial without one, or while it can't load. An
/// assignee shows so too (Myrmex's ADR 0052, D7).
class const MemberFace({
  required final SpaceFace face,
  final double size = 24,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final named = face.name.isNotEmpty ? face.name : face.handle ?? '?';
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: scheme.surface, shape: BoxShape.circle),
      child: CircleAvatar(
        radius: size / 2 - 2,
        backgroundColor: scheme.secondaryContainer,
        foregroundImage: switch (face.avatarUrl) {
          final url? => NetworkImage(url),
          null => null,
        },
        onForegroundImageError: face.avatarUrl == null ? null : (_, _) {},
        child: Text(
          named.characters.first.toUpperCase(),
          style: TextStyle(color: scheme.onSecondaryContainer),
        ),
      ),
    );
  }
}
