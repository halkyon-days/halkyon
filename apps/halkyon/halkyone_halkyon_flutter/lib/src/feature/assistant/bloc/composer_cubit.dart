import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';

/// The field asking an assistant, one for every screen of the person's app
/// (ADR 0021, D69): whether it is unfolded, and the question being
/// written, so that it stays as it is from one tab to another.
final class const ComposerState({
  /// Whether the field is unfolded from its button.
  final bool open = false,

  /// The question written so far.
  final String text = '',

  /// The files attached, in the order attached (D67).
  final List<AssistantPart> attached = const [],

  /// The parts chosen to go along, of whichever topic they are; a field
  /// sends only those its own topic offers.
  final Set<AssistantPart> chosen = const {},

  /// The router's location, for the button of the screen showing it to be
  /// the one unfolded; null until known.
  final String? location,
}) with Equatable {
  /// Whether anything was written or attached, which navigating keeps.
  bool get hasDraft => text.trim().isNotEmpty || attached.isNotEmpty;

  ComposerState copyWith({
    bool? open,
    String? text,
    List<AssistantPart>? attached,
    Set<AssistantPart>? chosen,
    String? location,
  }) => ComposerState(
    open: open ?? this.open,
    text: text ?? this.text,
    attached: attached ?? this.attached,
    chosen: chosen ?? this.chosen,
    location: location ?? this.location,
  );

  @override
  List<Object?> get props => [open, text, attached, chosen, location];
}

/// The field's state across the person's app (D69, the developer's review
/// of 4 Nov 2026): switching tabs keeps it as it is, open on the Library
/// and open on Home; going to another screen within a tab, or to one over
/// the tabs, keeps it open only while something is written or attached,
/// and folds it otherwise. Above the router, as `ConversationDockCubit`.
class ComposerCubit() extends Cubit<ComposerState> {
  this : super(const ComposerState());

  /// Whether the next change of location is a switch of tabs.
  var _switchingTab = false;

  /// Unfolds the field.
  void unfold() => emit(state.copyWith(open: true));

  /// Folds the field, keeping what was written.
  void fold() => emit(state.copyWith(open: false));

  /// [text] is written.
  void write(String text) {
    if (text != state.text) {
      emit(state.copyWith(text: text));
    }
  }

  /// [file] is attached.
  void attach(AssistantPart file) =>
      emit(state.copyWith(attached: [...state.attached, file]));

  /// [file] is taken off again.
  void detach(AssistantPart file) => emit(
    state.copyWith(attached: [...state.attached]..remove(file)),
  );

  /// [part] is chosen to go along, or no more.
  void toggle(AssistantPart part) => emit(
    state.copyWith(
      chosen: state.chosen.contains(part)
          ? ({...state.chosen}..remove(part))
          : {...state.chosen, part},
    ),
  );

  /// Sent: the field folds, empty again.
  void sent() => emit(ComposerState(location: state.location));

  /// The person picks another tab, which keeps the field as it is.
  void switchingTab() => _switchingTab = true;

  /// The router went to [location]: from one tab to another the field
  /// stays as it is; anywhere else it folds, unless something is written
  /// or attached.
  void located(String location) {
    if (location == state.location) {
      return;
    }
    final keep = _switchingTab || state.location == null || state.hasDraft;
    _switchingTab = false;
    emit(state.copyWith(location: location, open: keep ? null : false));
  }
}
