import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';

/// The device's half of a new space without a sync: it reaches the device
/// unless [reaches] is false, joining [memberOf] as a sync would bring the
/// person's membership, then its first key is made with the space keys.
class FakeSpaceSetup(
  /// The spaces the device holds the person to be a member of.
  final Set<String> memberOf,
  final SharedSpaceKeys _keys,
) implements SpaceSetup {
  @override
  bool canSeal = true;

  /// Whether a new space reaches the device.
  bool reaches = true;

  @override
  Future<void> ready(String space) async {
    if (!reaches) {
      throw const ProjectSharingRefused(ProjectSharingRefusal.notReached);
    }
    memberOf.add(space);
    await _keys.newKey(space);
  }
}
