import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/sharing/data/space_faces.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// A shared space's members for its item's header (Halkyon's ADR 0049,
/// D5): those the device kept, then the instance's list ([load]), kept
/// anew; an instance out of reach leaves the kept ones.
class SpaceFacesCubit(
  final SpaceFaces _faces,
  final SharedSpaceGateway _spaces,

  /// The space.
  final String space,
) extends Cubit<List<SpaceFace>> {
  this : super(_faces.of(space));

  /// Reads the members from the instance.
  Future<void> load() async {
    try {
      final members = await _spaces.members(space);
      if (await _faces.keep(space, members) && !isClosed) {
        emit(_faces.of(space));
      }
    } on Object {
      // Out of reach: the kept ones stay.
    }
  }
}
