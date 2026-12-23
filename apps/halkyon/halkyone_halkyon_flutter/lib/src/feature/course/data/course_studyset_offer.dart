import 'package:halkyone_app/halkyone_app.dart'
    show SharedSpaceGateway, SpaceRole;
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';

/// A studyset space the offer would let people into, by the name its
/// members see.
typedef OfferedStudyset = ({String space, String name});

/// A member of the course the offer names: their membership's id, their handle
/// (null without a public profile, so they can't be invited), the name they
/// show and their role in the course, which they are invited with.
typedef OfferedPerson = ({
  String identity,
  String? handle,
  String name,
  SpaceRole role,
});

/// What sharing a course offers (ADR 0079, A5): the person's own studysets
/// of its steps, each a space, and the course's members missing from one of
/// them, with who is missing where.
final class const CourseStudysetOffer({
  required final List<OfferedStudyset> studysets,
  required final List<OfferedPerson> people,

  /// The identities missing from each studyset space, by space.
  required final Map<String, Set<String>> missing,
}) {
  /// Those of [people] who can be invited: they have a handle.
  List<OfferedPerson> get invitable => [
    for (final person in people)
      if (person.handle != null) person,
  ];
}

/// Works out and sends what sharing a course offers (ADR 0079, A5; the
/// developer's, 18 Dec 2026): the course's members are invited by their
/// @handle into the studysets of its steps that the person owns, each with
/// their role in the course, and join them from their invitations.
abstract interface class CourseStudysetOffers() {
  /// What there is to offer for [course]; null where nothing is: a course
  /// someone else owns, one no one else is in, or every member in every
  /// studyset already, or invited.
  Future<CourseStudysetOffer?> of(Course course);

  /// Invites the people of [offer] who have a handle into each of [spaces]
  /// they are missing from, with their role in the course.
  Future<void> invite(CourseStudysetOffer offer, Set<String> spaces);
}

/// [CourseStudysetOffers] on the instance's shared spaces (ADR 0084, D15).
/// Only studysets shared already are offered: sharing one moves it, which its
/// own Share asks first.
class SharedCourseStudysetOffers(
  final SharedSpaceGateway _spaces,

  /// The person's studysets, on this device.
  final Future<List<Studyset>> Function() _studysets,
) implements CourseStudysetOffers {
  @override
  Future<CourseStudysetOffer?> of(Course course) async {
    if (!course.owned || !course.shared) {
      return null;
    }
    final members = [
      for (final member in await _spaces.members(course.space))
        // an agent joins through its owner alone
        if (!member.you && !member.invited && !member.agent) member,
    ];
    if (members.isEmpty) {
      return null;
    }
    final named = {
      for (final step in course.steps)
        if (step.content.subject case StudysetSubject(:final studysetId))
          studysetId,
    };
    final owned = {
      for (final space in await _spaces.mine())
        if (space.role == SpaceRole.owner) space.id,
    };
    final all = await _studysets();
    final byId = {for (final studyset in all) studyset.id: studyset};
    final names = <String, String>{};
    for (final studyset in all) {
      if (studyset.sharedIn case final space?
          when named.contains(studyset.id) && owned.contains(space)) {
        // by the space's top studyset, which its members see it as
        var top = studyset;
        for (
          var parent = byId[top.parentId];
          parent != null && parent.sharedIn == space;
          parent = byId[top.parentId]
        ) {
          top = parent;
        }
        names[space] = top.content.title;
      }
    }
    final missing = <String, Set<String>>{};
    for (final space in names.keys) {
      final inIt = {
        for (final member in await _spaces.members(space))
          ?member.handle?.toLowerCase(),
      };
      final out = {
        for (final member in members)
          if (!inIt.contains(member.handle?.toLowerCase())) member.id,
      };
      if (out.isNotEmpty) {
        missing[space] = out;
      }
    }
    if (missing.isEmpty) {
      return null;
    }
    final out = {for (final ids in missing.values) ...ids};
    if (!members.any((m) => m.handle != null && out.contains(m.id))) {
      return null;
    }
    return CourseStudysetOffer(
      studysets: [
        for (final MapEntry(key: space, value: name) in names.entries)
          if (missing.containsKey(space)) (space: space, name: name),
      ],
      people: [
        for (final member in members)
          if (out.contains(member.id))
            (
              identity: member.id,
              handle: member.handle,
              name: member.displayName.isNotEmpty
                  ? member.displayName
                  : switch (member.handle) {
                      final handle? => '@$handle',
                      null => '',
                    },
              role: member.role,
            ),
      ],
      missing: missing,
    );
  }

  @override
  Future<void> invite(CourseStudysetOffer offer, Set<String> spaces) async {
    for (final space in spaces) {
      final out = offer.missing[space] ?? const {};
      for (final person in offer.invitable) {
        if (out.contains(person.identity)) {
          await _spaces.invite(space, person.handle!, person.role);
        }
      }
    }
  }
}
