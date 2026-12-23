import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/device_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';

/// Japanese's dictionaries on this device as Settings and the Watch
/// screen's offer show them: where they stand ([dictionaries]), and what the
/// instance offers devices ([offered]; null until it answered).
final class const DeviceDictionaryState({
  required final DeviceDictionaryStatus dictionaries,
  final List<DeviceFile>? offered,
}) with Equatable {
  /// How many bytes the download takes; null when nothing is offered.
  int? get offeredSize => switch (offered) {
    final files? when files.isNotEmpty => files.fold<int>(
      0,
      (sum, file) => sum + file.size,
    ),
    _ => null,
  };

  /// Whether what is offered would cut lines in [dictionary]: the
  /// instance's Japanese words, which its export names by source and
  /// meaning language.
  bool offersFor(Dictionary dictionary) =>
      dictionary.kind == DictionaryKind.words &&
      dictionary.language.split('-').first.toLowerCase() ==
          DeviceDictionaries.language &&
      (offered ?? const []).any(
        (file) =>
            file.name == '${dictionary.source}-${dictionary.glossLanguage}',
      );

  @override
  List<Object?> get props => [dictionaries, offered];
}

/// Folds the device's dictionaries into a [DeviceDictionaryState], asking
/// the instance once what it offers, and downloads, removes and answers
/// the offer.
class DeviceDictionaryCubit(final DeviceDictionaries _dictionaries)
    extends Cubit<DeviceDictionaryState> {
  this : super(DeviceDictionaryState(dictionaries: _dictionaries.status)) {
    _changes = _dictionaries.changes.listen(
      (dictionaries) => emit(
        DeviceDictionaryState(
          dictionaries: dictionaries,
          offered: state.offered,
        ),
      ),
    );
    unawaited(_askOffered());
  }

  late final StreamSubscription<DeviceDictionaryStatus> _changes;

  Future<void> _askOffered() async {
    final offered = await _dictionaries.offered();
    if (!isClosed) {
      emit(
        DeviceDictionaryState(
          dictionaries: state.dictionaries,
          offered: offered,
        ),
      );
    }
  }

  /// Answers the offer, which is made no more on this device; downloads
  /// them if [agreed].
  Future<void> answer({required bool agreed}) =>
      _dictionaries.answer(agreed: agreed);

  /// Downloads them.
  Future<void> download() => _dictionaries.download();

  /// Removes them from the device.
  Future<void> remove() => _dictionaries.remove();

  @override
  Future<void> close() async {
    await _changes.cancel();
    await super.close();
  }
}
