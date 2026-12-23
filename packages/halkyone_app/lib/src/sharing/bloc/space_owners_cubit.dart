import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/sharing/data/space_owners.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// The shared spaces someone else owns, for an app's lists (Halkyon's
/// Library's tabs, the developer's, 16 Nov 2026): what the device kept,
/// then each list of the person's spaces the instance gives ([took], from
/// `NewSharesCubit`'s reading, so no request of its own).
class SpaceOwnersCubit(final SpaceOwners _owners) extends Cubit<Set<String>> {
  this : super(_owners.othersOwn);

  /// Takes who owns [spaces], as the instance listed them.
  Future<void> took(List<SpaceInfo> spaces) async {
    if (await _owners.keep(spaces) && !isClosed) {
      emit(_owners.othersOwn);
    }
  }
}
