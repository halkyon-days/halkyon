import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/assistant_pane_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_dock_cubit.dart';
import 'package:material_ui/material_ui.dart';

/// A study session's conversations, each about the card it was asked on
/// (the developer's, 1 Dec 2026): once another card shows, the
/// conversation asked about the card before ends, in the pane or folded
/// away, kept in the assistant's history; one asked elsewhere goes on, as
/// does one going on as the round ends or the session closes.
/// [askedAbout] says which card the conversation going on is about.
class const CardConversations({
  /// The card on screen; null while none is.
  required final String? cardId,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// Whether the conversation going on was asked about the card [cardId],
  /// its content sent with it.
  static bool askedAbout(BuildContext context, String cardId) =>
      context.dependOnInheritedWidgetOfExactType<_AskedAbout>()?.cardId ==
      cardId;

  @override
  State<CardConversations> createState() => _CardConversationsState();
}

class _CardConversationsState() extends State<CardConversations> {
  late final AssistantPaneCubit _pane;
  late final ConversationDockCubit _dock;
  late final List<StreamSubscription<void>> _following;

  /// The conversations known as the session began, or asked about no card.
  final _elsewhere = <ConversationCubit>{};

  /// The conversation asked about a card, and that card.
  ConversationCubit? _asked;
  String? _askedCard;

  @override
  void initState() {
    super.initState();
    _pane = context.read<AssistantPaneCubit>();
    _dock = context.read<ConversationDockCubit>();
    _elsewhere.addAll(_going());
    _following = [
      _pane.stream.listen((_) => _noticeNew(_going())),
      _dock.stream.listen((_) => _noticeNew(_going())),
      // One closed with Close never reaches either: its sheet tells.
      _dock.showings.listen((shown) => _noticeNew({shown})),
    ];
  }

  @override
  void dispose() {
    for (final each in _following) {
      unawaited(each.cancel());
    }
    super.dispose();
  }

  /// The conversations going on: shown in the pane, or folded away.
  Set<ConversationCubit> _going() => {
    ?_pane.state.conversation?.cubit,
    ?_dock.state?.cubit,
  };

  /// A conversation of [seen] not met before was asked about the card on
  /// screen.
  void _noticeNew(Set<ConversationCubit> seen) {
    if (!mounted) {
      return;
    }
    for (final cubit in seen) {
      if (cubit != _asked && !_elsewhere.contains(cubit)) {
        if (widget.cardId case final card?) {
          setState(() {
            _asked = cubit;
            _askedCard = card;
          });
        } else {
          _elsewhere.add(cubit);
        }
      }
    }
  }

  @override
  void didUpdateWidget(CardConversations oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A round done, or the session closed, keeps it: nothing else shows.
    if (widget.cardId case final card?
        when card != _askedCard && _asked != null) {
      unawaited(_end(_asked!));
      _asked = null;
      _askedCard = null;
    }
  }

  /// Ends [conversation], wherever it is.
  Future<void> _end(ConversationCubit conversation) async {
    if (_pane.state.conversation?.cubit == conversation) {
      await _pane.end(_dock);
    } else if (_dock.state?.cubit == conversation) {
      await _dock.clear();
    }
  }

  @override
  Widget build(BuildContext context) =>
      _AskedAbout(cardId: _askedCard, child: widget.child);
}

class const _AskedAbout({
  required final String? cardId,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_AskedAbout oldWidget) => cardId != oldWidget.cardId;
}
