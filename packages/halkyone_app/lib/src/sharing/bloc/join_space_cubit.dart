import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// Joining a shared item by a link (Halkyon's ADR 0044, D37, D39): the
/// link pasted, or opened, looked up; a space's own link joined at once, an
/// invitation mailed once the person proves its address with a code mailed
/// there. What the instance refuses is said, and the person tries again
/// from where they were.
class JoinSpaceCubit(
  final SharedSpaceGateway _spaces,

  /// Asks for a sync, which brings the space joined.
  final void Function() _requestSync,
) extends Cubit<JoinSpaceState> {
  this : super(const JoinSpaceState());

  /// Looks up what [pasted], a link or its token, invites to.
  Future<void> look(String pasted) async {
    // The instance's preview names the space's kind, so a kind the link
    // names is left aside (Halkyon's ADR 0079, A5).
    final token = joinTokenOf(pasted);
    if (token == null) {
      return;
    }
    emit(JoinSpaceState(token: token, busy: true));
    try {
      final preview = await _spaces.preview(token);
      emit(JoinSpaceState(token: token, preview: preview));
    } on SpaceRefused catch (refused) {
      emit(JoinSpaceState(problem: refused.reason));
    } on Object {
      emit(const JoinSpaceState(unreachable: true));
    }
  }

  /// Mails a code to [address], worded in [language], to prove it is the
  /// one a mailed invitation went to.
  Future<void> sendCode(String address, {required String language}) =>
      _step((state) async {
        final request = await _spaces.sendJoinCode(
          address.trim(),
          language: language,
        );
        return state.copyWith(request: request, address: address.trim());
      });

  /// Joins: by the space's link, or by a mailed invitation with [code],
  /// mailed for the request [sendCode] made.
  Future<void> join({String? code}) => _step((state) async {
    final token = state.token!;
    if (state.preview!.byEmail) {
      await _spaces.acceptEmailInvitation(
        token,
        request: state.request!,
        code: code!.trim(),
      );
    } else {
      await _spaces.joinByLink(token);
    }
    _requestSync();
    return state.copyWith(joined: true);
  });

  Future<void> _step(
    Future<JoinSpaceState> Function(JoinSpaceState state) step,
  ) async {
    final before = state.copyWith(unreachable: false);
    emit(before.copyWith(busy: true));
    try {
      emit((await step(before)).copyWith(busy: false));
    } on SpaceRefused catch (refused) {
      emit(before.copyWith(problem: refused.reason));
    } on Object {
      emit(before.copyWith(unreachable: true));
    }
  }
}

/// Where joining by a link is: the [token] looked up, what it [preview]s,
/// for a mailed invitation the [address] a code went to and its
/// [request], whether [joined]; [busy] while the instance is asked, and
/// what it refused last ([problem]) or that it was out of reach.
final class const JoinSpaceState({
  final String? token,
  final SpaceJoinPreview? preview,
  final String? address,
  final String? request,
  final bool joined = false,
  final bool busy = false,
  final SpaceRefusal? problem,
  final bool unreachable = false,
}) with Equatable {
  /// Whether a link was looked up and holds.
  bool get found => preview != null;

  JoinSpaceState copyWith({
    String? address,
    String? request,
    bool? joined,
    bool? busy,
    SpaceRefusal? problem,
    bool? unreachable,
  }) => JoinSpaceState(
    token: token,
    preview: preview,
    address: address ?? this.address,
    request: request ?? this.request,
    joined: joined ?? this.joined,
    busy: busy ?? this.busy,
    problem: problem,
    unreachable: unreachable ?? this.unreachable,
  );

  @override
  List<Object?> get props => [
    token,
    preview,
    address,
    request,
    joined,
    busy,
    problem,
    unreachable,
  ];
}
