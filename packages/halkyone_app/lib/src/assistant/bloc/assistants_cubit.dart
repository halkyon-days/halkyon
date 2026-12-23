import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/assistant/data/assistant_repository.dart';
import 'package:halkyone_app/src/assistant/model/assistant_failed.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/assistant/model/own_assistant.dart';

/// What an app's settings show of the person's assistants.
final class const AssistantsState({
  /// Reading what the instance offers.
  final bool loading = true,

  /// Why it couldn't be read; null while it could.
  final AssistantFailed? unreadable,

  /// What the instance offers; nothing while it couldn't be read.
  final AssistantsOffer offer = AssistantsOffer.none,

  /// The person's own assistants, in the order added.
  final List<OwnAssistant> own = const [],

  /// The ID of the assistant being agreed to; null for none.
  final String? agreeing,

  /// Why the last agreement failed; null for none.
  final AssistantFailed? problem,
}) with Equatable {
  /// Whether there is anything to show: an assistant granted, own keys
  /// allowed, or own assistants kept.
  bool get showsAnything =>
      offer.assistants.isNotEmpty || offer.ownKeys || own.isNotEmpty;

  AssistantsState copyWith({
    bool? loading,
    AssistantFailed? unreadable,
    bool readable = false,
    AssistantsOffer? offer,
    List<OwnAssistant>? own,
    String? agreeing,
    bool clearAgreeing = false,
    AssistantFailed? problem,
    bool clearProblem = false,
  }) => AssistantsState(
    loading: loading ?? this.loading,
    unreadable: readable ? null : unreadable ?? this.unreadable,
    offer: offer ?? this.offer,
    own: own ?? this.own,
    agreeing: clearAgreeing ? null : agreeing ?? this.agreeing,
    problem: clearProblem ? null : problem ?? this.problem,
  );

  @override
  List<Object?> get props => [
    loading,
    unreadable,
    offer,
    own,
    agreeing,
    problem,
  ];
}

/// How saving an own assistant ended.
enum OwnAssistantSaved() {
  /// It is kept.
  kept,

  /// This device can't seal the settings, so its key wasn't kept.
  refused,

  /// Keeping it failed.
  failed,
}

/// The person's assistants (Halkyon's ADR 0021, points 6, 9 and 10):
/// those the operator granted, read anew after every agreement, and those
/// with their own key from [ownAssistants], where the app keeps them.
class AssistantsCubit(
  final AssistantRepository _assistants, {

  /// Where the app keeps the person's own assistants; none where it keeps
  /// none.
  final OwnAssistantStore? ownAssistants,
}) extends Cubit<AssistantsState> {
  this : super(const AssistantsState()) {
    _changes = _assistants.changes.listen((_) => unawaited(load()));
    _own = ownAssistants?.watch().listen((own) {
      if (!isClosed) {
        emit(state.copyWith(own: own));
      }
    });
  }

  late final StreamSubscription<void> _changes;
  late final StreamSubscription<List<OwnAssistant>>? _own;

  /// Reads what the instance offers.
  Future<void> load() async {
    try {
      final offer = await _assistants.offered();
      if (!isClosed) {
        emit(state.copyWith(loading: false, readable: true, offer: offer));
      }
    } on Object catch (error) {
      log('Reading the assistants failed: ${error.runtimeType}', name: 'AI');
      if (!isClosed) {
        emit(
          state.copyWith(
            loading: false,
            offer: AssistantsOffer.none,
            unreadable: error is AssistantFailed
                ? error
                : const AssistantFailed(AssistantProblem.failed),
          ),
        );
      }
    }
  }

  /// Agrees to what goes where with [assistant]; the offer is read anew.
  Future<void> agree(String assistant) async {
    if (state.agreeing != null) {
      return;
    }
    emit(state.copyWith(agreeing: assistant, clearProblem: true));
    AssistantFailed? failed;
    try {
      await _assistants.agree(assistant);
    } on Object catch (error) {
      log('Agreeing failed: ${error.runtimeType}', name: 'AI');
      failed = error is AssistantFailed
          ? error
          : const AssistantFailed(AssistantProblem.failed);
    }
    await load();
    if (!isClosed) {
      emit(state.copyWith(clearAgreeing: true, problem: failed));
    }
  }

  /// Keeps [assistant] among the person's own, in place of the one with
  /// its ID.
  Future<OwnAssistantSaved> saveOwn(OwnAssistant assistant) async {
    final store = ownAssistants;
    if (store == null) {
      return OwnAssistantSaved.failed;
    }
    try {
      await store.save(assistant);
      return OwnAssistantSaved.kept;
    } on OwnAssistantRefused {
      return OwnAssistantSaved.refused;
    } on Object catch (error) {
      log('Keeping an own assistant failed: ${error.runtimeType}', name: 'AI');
      return OwnAssistantSaved.failed;
    }
  }

  /// Removes the person's own assistant [id] names.
  Future<void> removeOwn(String id) async {
    try {
      await ownAssistants?.remove(id);
    } on Object catch (error) {
      log('Removing an own assistant failed: ${error.runtimeType}', name: 'AI');
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await _own?.cancel();
    await super.close();
  }
}
