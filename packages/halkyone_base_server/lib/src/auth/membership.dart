import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:serverpod/serverpod.dart';

/// Whether [pod] is a member of its instance's register (ADR 0016), so what
/// the register links it makes true here too.
bool isMember(Serverpod pod) =>
    HalkyonBase.maybeOf(pod)?.accounts is MemberOfRegister;
