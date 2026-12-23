import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';

/// [SpaceSetup] for tests: every space reaches the device at once, unless
/// [reaches] says otherwise; a placed studyset is marked shared in [rows],
/// as the router places it on a device.
class FakeSpaceSetup({
  /// The studysets' gateway, whose rows a placed studyset is shared in.
  final FakeStudysetGateway? rows,
}) implements SpaceSetup {
  @override
  bool canSeal = true;

  /// Whether a new space reaches the device.
  bool reaches = true;

  /// The spaces readied, in order.
  final readied = <String>[];

  /// The studysets placed, by id, with their spaces.
  final placed = <String, String>{};

  @override
  Future<void> ready(String space) async {
    if (!reaches) {
      throw const SharingRefused(SharingRefusal.notReached);
    }
    readied.add(space);
  }

  @override
  void placeIn(String studysetId, String space) {
    placed[studysetId] = space;
    rows?.shared[studysetId] = (space: space, viewOnly: false);
  }
}
