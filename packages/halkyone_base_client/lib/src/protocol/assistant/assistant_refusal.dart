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

/// Why an assistant refused, or failed (Halkyon's ADR 0021).
enum AssistantRefusal implements _isc.SerializableModel {
  /// The person has no grant of it, or the instance doesn't set it (any
  /// more), or this service offers no assistant (D43).
  notGranted,

  /// The person hasn't agreed to what goes where, or it moved to another
  /// provider since (D40).
  notAgreed,

  /// A day's or a month's limit of the person's budget is reached (D58);
  /// [AssistantRefusedException.resetsAt] says when it resets.
  limitReached,

  /// The question names an effort the assistant doesn't offer: above the
  /// operator's highest, or where it has none to choose (D63).
  invalidEffort,

  /// The question holds an image, and the assistant reads none.
  imagesNotRead,

  /// The question can't be sent: a turn out of place, or a tool call's
  /// JSON unreadable.
  malformed,

  /// The question is larger than the instance forwards: its text, or an
  /// image.
  tooLarge,

  /// The person has as many questions on their way as they may at once.
  tooManyAtOnce,

  /// The provider refuses the instance's key or its account.
  providerKey,

  /// The provider is busy or overloaded for now;
  /// [AssistantRefusedException.retryAfterSeconds] may say for how long.
  providerBusy,

  /// The provider refused the question: too long for the model, say.
  providerRefused,

  /// The provider failed, couldn't be reached, or answered unreadably.
  providerFailed;

  static AssistantRefusal fromJson(String name) {
    switch (name) {
      case 'notGranted':
        return AssistantRefusal.notGranted;
      case 'notAgreed':
        return AssistantRefusal.notAgreed;
      case 'limitReached':
        return AssistantRefusal.limitReached;
      case 'invalidEffort':
        return AssistantRefusal.invalidEffort;
      case 'imagesNotRead':
        return AssistantRefusal.imagesNotRead;
      case 'malformed':
        return AssistantRefusal.malformed;
      case 'tooLarge':
        return AssistantRefusal.tooLarge;
      case 'tooManyAtOnce':
        return AssistantRefusal.tooManyAtOnce;
      case 'providerKey':
        return AssistantRefusal.providerKey;
      case 'providerBusy':
        return AssistantRefusal.providerBusy;
      case 'providerRefused':
        return AssistantRefusal.providerRefused;
      case 'providerFailed':
        return AssistantRefusal.providerFailed;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "AssistantRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
