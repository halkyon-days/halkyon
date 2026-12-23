import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';

/// A conversation folded away into the assistant's button: its sheet
/// swiped down rather than closed (decided 2026-11-01), its [cubit] going
/// on, an answer on its way still coming.
final class const ConversationDockState({
  /// The conversation itself.
  required final ConversationCubit cubit,

  /// Who answers, as the sheet names them.
  required final String name,

  /// How far it looks.
  required final AssistantScope scope,

  /// Who answers; null for an assistant no longer offered.
  required final AssistantChoice? choice,
}) with Equatable {
  @override
  List<Object?> get props => [cubit, name, scope, choice];
}

/// The conversation folded away, if any: one at a time, for every button
/// of the person's app to open again; above the router, so it outlives the
/// screen it was asked on, and closes with the person's app.
class ConversationDockCubit() extends Cubit<ConversationDockState?> {
  this : super(null);

  /// The conversation whose sheet shows, closed with the person's app
  /// should its sheet never say how it went.
  ConversationCubit? _shown;

  final _showings = StreamController<ConversationCubit>.broadcast(sync: true);

  /// Every conversation as its sheet or the pane shows it, for a study
  /// session to know which were asked about its card.
  Stream<ConversationCubit> get showings => _showings.stream;

  /// [conversation]'s sheet shows.
  void showing(ConversationCubit conversation) {
    _shown = conversation;
    _showings.add(conversation);
  }

  /// Folds [conversation] away as its sheet goes, closing one folded away
  /// before.
  Future<void> dock(ConversationDockState conversation) async {
    if (_shown == conversation.cubit) {
      _shown = null;
    }
    final before = state;
    emit(conversation);
    if (before != null && before.cubit != conversation.cubit) {
      await before.cubit.close();
    }
  }

  /// [conversation]'s sheet closed with Close: it ends.
  Future<void> ended(ConversationCubit conversation) async {
    if (_shown == conversation) {
      _shown = null;
    }
    await conversation.close();
  }

  /// The conversation folded away, no longer folded: its sheet opens
  /// again, which docks or ends it once more as it goes.
  ConversationDockState? take() {
    final docked = state;
    emit(null);
    return docked;
  }

  /// Closes the conversation folded away, as another one starts.
  Future<void> clear() async {
    final docked = take();
    await docked?.cubit.close();
  }

  @override
  Future<void> close() async {
    await _showings.close();
    await _shown?.close();
    await state?.cubit.close();
    await super.close();
  }
}
