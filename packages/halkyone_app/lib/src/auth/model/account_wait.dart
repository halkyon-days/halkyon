import 'package:equatable/equatable.dart';

/// Where an account waiting for the instance's operator stands (Halkyon
/// Halkyon's ADR 0021, D19 and D31).
enum AccountWaitState() {
  /// New, until the operator approves or refuses it.
  waiting,

  /// Suspended by the operator, until they lift it.
  suspended,

  /// Approved: the person signs in once more, as they did before (D31).
  approved,

  /// The instance knows the pass no more: the operator refused the
  /// account, it waited longer than it may, or the pass ran out.
  ended,
}

/// An account signed in or up to on this device that waits for the
/// instance's operator (D31): no session, only a pass for this device, which
/// asks where the wait stands, and the four words the operator reads out
/// for the person to match (D33).
final class const AccountWait({
  /// What asks the instance for this account (`waiting.look`); a secret,
  /// never shown or logged.
  required final String pass,

  /// The matching code, four words of BIP-39's English list.
  required final List<String> words,

  /// The account's handle; null for an account without one yet.
  final String? handle,
  final AccountWaitState state = AccountWaitState.waiting,
}) with Equatable {
  /// As [toJson] wrote it; a [FormatException] otherwise.
  factory fromJson(Object? json) => switch (json) {
    {
      'pass': final String pass,
      'words': final List<Object?> words,
      'handle': final String? handle,
      'state': final String state,
    } =>
      AccountWait(
        pass: pass,
        words: words.cast<String>(),
        handle: handle,
        state:
            AccountWaitState.values.asNameMap()[state] ??
            (throw const FormatException('Not a wait')),
      ),
    _ => throw const FormatException('Not a wait'),
  };

  /// As a device keeps it: the pass too.
  Map<String, Object?> toJson() => {
    'pass': pass,
    'words': words,
    'handle': handle,
    'state': state.name,
  };

  /// This wait, standing as [state] says.
  AccountWait standing(AccountWaitState state) =>
      AccountWait(pass: pass, words: words, handle: handle, state: state);

  /// Never the pass.
  @override
  String toString() => 'AccountWait(${handle ?? '-'}, ${state.name})';

  @override
  List<Object?> get props => [pass, words, handle, state];
}

/// The instance gave no session but a wait ([wait]): the device keeps it
/// (`AuthGateway.wait`), and the wait screen takes the place of the sheet
/// that met it.
final class const AccountWaits(final AccountWait wait) implements Exception {
  /// Never the pass.
  @override
  String toString() => 'AccountWaits($wait)';
}
