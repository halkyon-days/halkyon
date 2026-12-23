import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_myrmex_server/src/myrmex_base.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../test_tools/serverpod_test_tools.dart';

/// Sets the server up as it runs (lib/server.dart): halkyone_base as Todo
/// configures it (ADR 0014), and authentication. On the pod [sessionBuilder]'s
/// sessions run on, not on `Serverpod.instance`: that is the pod made last.
void useMyrmexBase(TestSessionBuilder sessionBuilder) {
  final pod = sessionBuilder.build().serverpod;
  HalkyonBase.configure(pod, myrmexBase());
  AuthServices.set(
    tokenManagerBuilders: tokenManagerBuilders,
  );
}
