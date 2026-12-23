import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

/// The wait the instance hands this device in place of a session (Halkyon
/// Halkyon's ADR 0021, D31), as the app keeps it.
AccountWaits accountWaitsOf(protocol.AccountWaitingException waiting) =>
    AccountWaits(
      AccountWait(
        pass: waiting.pass,
        words: List.unmodifiable(waiting.words),
        handle: waiting.handle,
        state: waiting.suspended
            ? AccountWaitState.suspended
            : AccountWaitState.waiting,
      ),
    );
