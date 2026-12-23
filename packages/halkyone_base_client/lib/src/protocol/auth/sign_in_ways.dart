/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// The ways a person signs in, besides their sessions.
abstract class SignInWays
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SignInWays._({
    required this.email,
    bool? password,
    bool? keys,
    bool? handle,
    bool? authenticator,
    bool? passwordOnly,
    bool? secondFactorWorks,
    this.sessionEndedForProofsAt,
    this.authenticatorResetAt,
    this.accountResetAt,
  }) : password = password ?? false,
       keys = keys ?? false,
       handle = handle ?? false,
       authenticator = authenticator ?? false,
       passwordOnly = passwordOnly ?? false,
       secondFactorWorks = secondFactorWorks ?? false;

  factory SignInWays({
    required bool email,
    bool? password,
    bool? keys,
    bool? handle,
    bool? authenticator,
    bool? passwordOnly,
    bool? secondFactorWorks,
    DateTime? sessionEndedForProofsAt,
    DateTime? authenticatorResetAt,
    DateTime? accountResetAt,
  }) = _SignInWaysImpl;

  factory SignInWays.fromJson(Map<String, dynamic> jsonSerialization) {
    return SignInWays(
      email: _isc.BoolJsonExtension.fromJson(jsonSerialization['email']),
      password: jsonSerialization['password'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['password']),
      keys: jsonSerialization['keys'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['keys']),
      handle: jsonSerialization['handle'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['handle']),
      authenticator: jsonSerialization['authenticator'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['authenticator']),
      passwordOnly: jsonSerialization['passwordOnly'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['passwordOnly']),
      secondFactorWorks: jsonSerialization['secondFactorWorks'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['secondFactorWorks'],
            ),
      sessionEndedForProofsAt:
          jsonSerialization['sessionEndedForProofsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['sessionEndedForProofsAt'],
            ),
      authenticatorResetAt: jsonSerialization['authenticatorResetAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['authenticatorResetAt'],
            ),
      accountResetAt: jsonSerialization['accountResetAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['accountResetAt'],
            ),
    );
  }

  bool email;

  /// A password that signs in (ADR 0017, SRP's), which an address needs
  /// for resets.
  bool password;

  /// The account's keys, under the password that signs in (ADR 0017): since
  /// SimpleLogin's accounts went (ADR 0055, D7), as [password].
  bool keys;

  /// A handle (ADR 0020, D5), private or public: an account of before
  /// without one is asked for it as it takes a password or keys (D28).
  bool handle;

  /// A confirmed authenticator: the password signs in only with one.
  bool authenticator;

  /// The account signs in with its password alone: it had a confirmed
  /// authenticator (a reset may have left it without one since), so a
  /// code by mail no longer signs into it (ADR 0017).
  bool passwordOnly;

  /// A second factor works: a confirmed authenticator, and no reset of the
  /// authenticators that took effect. Where none does, deleting the account
  /// takes a code by mail in place of a TOTP or recovery code.
  bool secondFactorWorks;

  /// When a session of the account was last ended for ten wrong proofs in
  /// a row, the owner's warning until they dismiss it or set a new
  /// password (ADR 0017, the fourth reading); null for none.
  DateTime? sessionEndedForProofsAt;

  /// When a reset of the authenticators waiting (or due, not carried out)
  /// takes effect, so a signed-in device shows it and its owner calls it
  /// off with their proof (ADR 0017, the full reading's H1); null for none.
  DateTime? authenticatorResetAt;

  /// When a reset of the account waiting (or due) takes effect, alike.
  DateTime? accountResetAt;

  /// Returns a shallow copy of this [SignInWays]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SignInWays copyWith({
    bool? email,
    bool? password,
    bool? keys,
    bool? handle,
    bool? authenticator,
    bool? passwordOnly,
    bool? secondFactorWorks,
    DateTime? sessionEndedForProofsAt = const _isc.$UndefinedDateTime(),
    DateTime? authenticatorResetAt = const _isc.$UndefinedDateTime(),
    DateTime? accountResetAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SignInWays',
      'email': email,
      'password': password,
      'keys': keys,
      'handle': handle,
      'authenticator': authenticator,
      'passwordOnly': passwordOnly,
      'secondFactorWorks': secondFactorWorks,
      if (sessionEndedForProofsAt != null)
        'sessionEndedForProofsAt': sessionEndedForProofsAt?.toJson(),
      if (authenticatorResetAt != null)
        'authenticatorResetAt': authenticatorResetAt?.toJson(),
      if (accountResetAt != null) 'accountResetAt': accountResetAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SignInWays',
      'email': email,
      'password': password,
      'keys': keys,
      'handle': handle,
      'authenticator': authenticator,
      'passwordOnly': passwordOnly,
      'secondFactorWorks': secondFactorWorks,
      if (sessionEndedForProofsAt != null)
        'sessionEndedForProofsAt': sessionEndedForProofsAt?.toJson(),
      if (authenticatorResetAt != null)
        'authenticatorResetAt': authenticatorResetAt?.toJson(),
      if (accountResetAt != null) 'accountResetAt': accountResetAt?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _SignInWaysImpl extends SignInWays {
  _SignInWaysImpl({
    required bool email,
    bool? password,
    bool? keys,
    bool? handle,
    bool? authenticator,
    bool? passwordOnly,
    bool? secondFactorWorks,
    DateTime? sessionEndedForProofsAt,
    DateTime? authenticatorResetAt,
    DateTime? accountResetAt,
  }) : super._(
         email: email,
         password: password,
         keys: keys,
         handle: handle,
         authenticator: authenticator,
         passwordOnly: passwordOnly,
         secondFactorWorks: secondFactorWorks,
         sessionEndedForProofsAt: sessionEndedForProofsAt,
         authenticatorResetAt: authenticatorResetAt,
         accountResetAt: accountResetAt,
       );

  /// Returns a shallow copy of this [SignInWays]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SignInWays copyWith({
    bool? email,
    bool? password,
    bool? keys,
    bool? handle,
    bool? authenticator,
    bool? passwordOnly,
    bool? secondFactorWorks,
    DateTime? sessionEndedForProofsAt = const _isc.$UndefinedDateTime(),
    DateTime? authenticatorResetAt = const _isc.$UndefinedDateTime(),
    DateTime? accountResetAt = const _isc.$UndefinedDateTime(),
  }) {
    return SignInWays(
      email: email ?? this.email,
      password: password ?? this.password,
      keys: keys ?? this.keys,
      handle: handle ?? this.handle,
      authenticator: authenticator ?? this.authenticator,
      passwordOnly: passwordOnly ?? this.passwordOnly,
      secondFactorWorks: secondFactorWorks ?? this.secondFactorWorks,
      sessionEndedForProofsAt: sessionEndedForProofsAt is _isc.UndefinedSentinel
          ? this.sessionEndedForProofsAt
          : sessionEndedForProofsAt,
      authenticatorResetAt: authenticatorResetAt is _isc.UndefinedSentinel
          ? this.authenticatorResetAt
          : authenticatorResetAt,
      accountResetAt: accountResetAt is _isc.UndefinedSentinel
          ? this.accountResetAt
          : accountResetAt,
    );
  }
}
