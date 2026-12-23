import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// The releases of a studyset on Explore, to pick the one to add (the
/// developer's, 27 Nov 2026): null while read, and empty when the instance
/// lists none or couldn't be asked, as the latest is added then.
class ExploreReleasesCubit(final ExploreRepository _explore)
    extends Cubit<List<ExploreRelease>?> {
  this : super(null);

  /// Reads the releases of the published studyset [publicId].
  Future<void> load(String publicId) async {
    try {
      final releases = await _explore.releasesOf(publicId);
      if (!isClosed) {
        emit(releases);
      }
    } on Object catch (error) {
      log('Listing the releases failed', name: 'Explore', error: error);
      if (!isClosed) {
        emit(const []);
      }
    }
  }
}
