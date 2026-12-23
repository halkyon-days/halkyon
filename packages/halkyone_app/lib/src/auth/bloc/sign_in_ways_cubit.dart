import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/auth/data/auth_repository.dart';
import 'package:halkyone_app/src/auth/model/sign_in_ways.dart';

/// What the account card shows of signing in: how the person signs in, and
/// the address they signed in with on this device ([load] again after
/// either changes).
class SignInWaysCubit(final AuthRepository _auth)
    extends Cubit<SignInWaysState> {
  this : super(const SignInWaysState());

  /// Reads it all anew.
  Future<void> load() async {
    try {
      final ways = await _auth.signInWays();
      final address = await _auth.emailAddress();
      if (!isClosed) {
        emit(
          SignInWaysState(
            loaded: true,
            ways: ways,
            emailAddress: address,
          ),
        );
      }
    } on Exception catch (error, st) {
      // Without the instance, nothing more is offered.
      addError(error, st);
      if (!isClosed) {
        emit(const SignInWaysState(loaded: true));
      }
    }
  }
}

/// What [SignInWaysCubit] read.
final class const SignInWaysState({
  /// Whether it was read at all.
  final bool loaded = false,

  /// How the person signs in.
  final SignInWays ways = SignInWays.none,

  /// The address the person signed in with on this device.
  final String? emailAddress,
}) with Equatable {
  @override
  List<Object?> get props => [loaded, ways, emailAddress];

  /// Never the address: blocs' states are logged (the reading of the
  /// fixes).
  @override
  String toString() =>
      'SignInWaysState(loaded: $loaded, ways: $ways, '
      'address: ${emailAddress == null ? 'none' : 'kept'})';
}
