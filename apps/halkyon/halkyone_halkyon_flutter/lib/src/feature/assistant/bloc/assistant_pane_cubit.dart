import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_dock_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';

/// The assistant's pane at the window's end, from expanded windows on (the
/// developer's, 16 Nov 2026): whether it is [open], and the [conversation]
/// it shows, if any; the field otherwise.
final class const AssistantPaneState({
  final bool open = false,
  final ConversationDockState? conversation,
});

/// The assistant's pane, one across the person's app, above the router as
/// [ConversationDockCubit]: the rail's button opens and closes it, and a
/// conversation asked while it [hosts] shows in it rather than in a dialog.
/// Closed, or no longer shown (a window narrowed below expanded), its
/// conversation folds away into the dock, going on, as a sheet swiped down
/// does (ADR 0021, D65). It shows beside the tabs and beside a study
/// session over them (17 Nov 2026), the one in view at a time.
class AssistantPaneCubit() extends Cubit<AssistantPaneState> {
  this : super(const AssistantPaneState());

  /// For each pane built, whether it shows now: its route the one in view.
  final _shows = <bool Function()>[];

  /// A pane built tells how to know whether it shows.
  void attach(bool Function() shows) => _shows.add(shows);

  /// A pane built goes.
  void detach(bool Function() shows) =>
      _shows.removeWhere((each) => identical(each, shows));

  /// Whether a conversation starting now shows in the pane: it is open and
  /// on screen, beside the screen in view.
  bool get hosts => state.open && _shows.any((shows) => shows());

  /// Opens the pane, with the conversation folded away, if any.
  void openPane(ConversationDockCubit dock) => emit(
    AssistantPaneState(
      open: true,
      conversation: state.conversation ?? dock.take(),
    ),
  );

  /// Closes the pane, folding its conversation away.
  Future<void> closePane(ConversationDockCubit dock) async {
    final conversation = state.conversation;
    emit(const AssistantPaneState());
    if (conversation != null) {
      await dock.dock(conversation);
    }
  }

  /// Shows [conversation] in the pane, ending the one it showed.
  Future<void> show(
    ConversationDockState conversation,
    ConversationDockCubit dock,
  ) async {
    final before = state.conversation;
    dock.showing(conversation.cubit);
    emit(AssistantPaneState(open: true, conversation: conversation));
    if (before != null && before.cubit != conversation.cubit) {
      await dock.ended(before.cubit);
    }
  }

  /// Ends the conversation shown, with Close: the field again.
  Future<void> end(ConversationDockCubit dock) async {
    final conversation = state.conversation;
    emit(AssistantPaneState(open: state.open));
    if (conversation != null) {
      await dock.ended(conversation.cubit);
    }
  }

  /// Folds the conversation shown away, the pane no longer on screen.
  Future<void> foldAway(ConversationDockCubit dock) async {
    final conversation = state.conversation;
    if (conversation == null) {
      return;
    }
    emit(AssistantPaneState(open: state.open));
    await dock.dock(conversation);
  }
}

/// What the screen in view asks about, for the pane (the developer's,
/// 16 Nov 2026): each screen's [AssistantTopic], claimed by its assistant's
/// button while its screen shows, the last claim standing; learning in
/// general where none is.
class ScreenTopicsCubit() extends Cubit<AssistantTopic> {
  this : super(const AssistantTopicLearning());

  /// The claims, in the order made.
  final _claims = <Object, AssistantTopic>{};

  /// [owner]'s screen shows, asking about [topic].
  void claim(Object owner, AssistantTopic topic) {
    if (_claims.isNotEmpty &&
        identical(_claims.keys.last, owner) &&
        _claims[owner] == topic) {
      return;
    }
    _claims
      ..remove(owner)
      ..[owner] = topic;
    _standing();
  }

  /// [owner]'s screen no longer shows.
  void release(Object owner) {
    if (_claims.remove(owner) != null) {
      _standing();
    }
  }

  void _standing() {
    if (!isClosed) {
      emit(
        _claims.isEmpty ? const AssistantTopicLearning() : _claims.values.last,
      );
    }
  }
}
