import 'package:serverpod/serverpod.dart';

/// People with a way in, every account since anonymous ones went (ADR 0020,
/// D25), unlike an anonymous account left from before. Granted as a way in
/// becomes theirs (see `grantIdentified`).
///
/// Endpoints that involve other people or several devices require it through
/// `requiredScopes`, never through checks of their own.
const identified = Scope('identified');

/// An instance's operators (Halkyon's ADR 0021, D20 and D32), on the
/// register: they approve, refuse and suspend accounts, and name other
/// operators. The first is made by SQL; an operator never waits.
const instanceOperator = Scope('operator');

/// Agents (Halkyon's ADR 0044, D6, D45): accounts a person made, signing in
/// with a token alone. Their sessions carry it beside [identified], and the
/// module refuses them what only people do.
const agentScope = Scope('agent');
