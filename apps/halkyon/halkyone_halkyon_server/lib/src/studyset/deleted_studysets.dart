import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// The rows of [studysets] neither deleted nor inside a deleted one: what
/// the person sees, while the deleted wait in the app's Recently deleted
/// for their devices to delete them for good (decided 2026-10-12). Nothing
/// on the server reads, publishes or counts those.
List<Studyset> notDeleted(List<Studyset> studysets) {
  final childrenOf = <UuidValue, List<Studyset>>{};
  for (final studyset in studysets) {
    if (studyset.parentId case final parent?) {
      (childrenOf[parent] ??= []).add(studyset);
    }
  }
  final waiting = <UuidValue>{};
  void hide(Studyset studyset) {
    // A studyset caught in a cycle comes once.
    if (!waiting.add(studyset.id!)) {
      return;
    }
    (childrenOf[studyset.id] ?? const <Studyset>[]).forEach(hide);
  }

  for (final studyset in studysets) {
    if (studyset.deletedAt != null) {
      hide(studyset);
    }
  }
  return [
    for (final studyset in studysets)
      if (!waiting.contains(studyset.id)) studyset,
  ];
}
