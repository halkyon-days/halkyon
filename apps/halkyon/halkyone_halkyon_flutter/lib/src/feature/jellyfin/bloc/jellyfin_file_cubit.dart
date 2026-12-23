import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';

/// A file this device lacks, the asset row [_assetId]'s, looked for on the
/// person's Jellyfin server by its name and size (the developer's, 27 Nov
/// 2026: a PDF still waiting to be uploaded from the device that added
/// it), and once taken from there put back by its hash, which must be the
/// one the row names ([AssetRepository.putBackMissing]).
class JellyfinFileCubit(
  final JellyfinRepository _jellyfin,
  final AssetRepository _assets,
  final String _assetId,
) extends Cubit<JellyfinFileState> {
  this : super(const JellyfinFileStateLooking());

  /// What the row's file holds, once looked up.
  String? _sha256;

  /// Looks for the file on the server.
  Future<void> look() async {
    final file = await _assets.missingFileOf(_assetId);
    _sha256 = file?.sha256;
    if (file == null) {
      emit(const JellyfinFileStateNone());
      return;
    }
    JellyfinItem? book;
    try {
      book = await _jellyfin.bookHolding(
        fileName: file.fileName,
        byteSize: file.byteSize,
        sealed: file.sealed,
      );
    } on JellyfinException {
      book = null;
    }
    if (!isClosed) {
      emit(
        book == null
            ? const JellyfinFileStateNone()
            : JellyfinFileStateFound(book),
      );
    }
  }

  /// Takes [book]'s file through [fetch] (null: declined, or failed, which
  /// it said) and puts it back; true once it is.
  Future<bool> take(
    JellyfinItem book,
    Future<Uint8List?> Function(JellyfinItem book) fetch,
  ) async {
    final sha256 = _sha256;
    if (sha256 == null || state is JellyfinFileStateTaking) {
      return false;
    }
    emit(JellyfinFileStateTaking(book));
    final bytes = await fetch(book);
    if (bytes == null) {
      if (!isClosed) {
        emit(JellyfinFileStateFound(book));
      }
      return false;
    }
    final putBack = await _assets.putBackMissing(
      MemoryFileSource({sha256: bytes}),
    );
    if (isClosed) {
      return putBack > 0;
    }
    if (putBack == 0) {
      emit(JellyfinFileStateOther(book));
      return false;
    }
    emit(const JellyfinFileStateTaken());
    return true;
  }
}

/// Where looking for a file on Jellyfin stands.
sealed class const JellyfinFileState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Looking.
final class const JellyfinFileStateLooking() extends JellyfinFileState;

/// Not there, or no server signed in to.
final class const JellyfinFileStateNone() extends JellyfinFileState;

/// [book] seems to hold it.
final class const JellyfinFileStateFound(final JellyfinItem book)
    extends JellyfinFileState {
  @override
  List<Object?> get props => [book];
}

/// [book]'s file is being taken.
final class const JellyfinFileStateTaking(final JellyfinItem book)
    extends JellyfinFileState {
  @override
  List<Object?> get props => [book];
}

/// [book]'s file turned out to be another than the one added.
final class const JellyfinFileStateOther(final JellyfinItem book)
    extends JellyfinFileState {
  @override
  List<Object?> get props => [book];
}

/// Put back: the file is on this device now.
final class const JellyfinFileStateTaken() extends JellyfinFileState;
