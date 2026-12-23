import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

/// What the instance's [reason] for refusing a handle means; null for none
/// a handle's check meets (a profile's other fields).
HandleProblem? handleProblemOf(protocol.ProfileRefusal reason) =>
    switch (reason) {
      protocol.ProfileRefusal.handleInvalid => HandleProblem.invalid,
      protocol.ProfileRefusal.handleReserved => HandleProblem.reserved,
      protocol.ProfileRefusal.handleTaken => HandleProblem.taken,
      protocol.ProfileRefusal.tooManyHandleChecks =>
        HandleProblem.tooManyChecks,
      _ => null,
    };
