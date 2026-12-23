import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:dart_mcp/stdio.dart';
import 'package:halkyone_halkyon_agent/src/agent_books.dart';
import 'package:halkyone_halkyon_agent/src/agent_home.dart';
import 'package:halkyone_halkyon_agent/src/agent_server.dart';
import 'package:halkyone_halkyon_agent/src/agent_writer.dart';
import 'package:halkyone_halkyon_agent/src/open_agent.dart';
import 'package:halkyone_halkyon_agent/src/serverpod_open_agent.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/find_jellyfin_server.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:http/http.dart' as http;

/// Halkyon's agent (Halkyon's ADR 0044, D50, D51): `sign-in` keeps
/// the token its owner made, `sync` syncs once, and `mcp` serves its tools
/// over stdio to Claude Code or another MCP client. Everything it says
/// goes to stderr, as stdout is the protocol's.
Future<void> main(List<String> arguments) async {
  final runner =
      CommandRunner<void>(
          'halkyon-agent',
          "Halkyon's agent: reads the studysets shared with it and "
              'suggests changes to them.',
        )
        ..argParser.addOption(
          'instance',
          help: 'The instance it is an agent on, e.g. https://halkyon.li.',
          mandatory: true,
        )
        ..addCommand(_SignIn())
        ..addCommand(_Sync())
        ..addCommand(_Jellyfin())
        ..addCommand(_Mcp());
  try {
    await runZoned(
      () => runner.run(arguments),
      zoneSpecification: ZoneSpecification(
        print: (self, parent, zone, line) => stderr.writeln(line),
      ),
    );
  } on UsageException catch (usage) {
    stderr.writeln(usage);
    exitCode = 64;
  } on AgentHomeRefused catch (refused) {
    stderr.writeln(refused.message);
    exitCode = 1;
  } on Exception catch (failure) {
    // The instance out of reach, the token refused, a sync failing: said
    // in one line, the exit code telling a script.
    stderr.writeln('halkyon-agent: $failure');
    exitCode = 1;
  }
}

/// The token given in the environment, as Claude Desktop hands over the
/// one pasted into its form (ADR 0068, D2); never an argument, which
/// others on the machine may see.
String? get _givenToken => Platform.environment['HALKYON_AGENT_TOKEN'];

/// The instance the command runs on, and its home.
Future<(Uri, AgentHome)> _homeOf(Command<void> command) async {
  final instance = Uri.parse(command.globalResults!.option('instance')!);
  return (instance, await AgentHome.open(AgentHome.defaultRoot(), instance));
}

/// The agent signed in on [instance] and open, with the token given in the
/// environment or the one `sign-in` kept.
Future<OpenAgent> _open(AgentHome home, Uri instance) =>
    openAgent(home, instance, token: _givenToken);

/// Keeps the token read from stdin, then signs in with it, making and
/// setting the agent's keys and syncing once.
final class _SignIn() extends Command<void> {
  @override
  String get name => 'sign-in';

  @override
  String get description =>
      'Keeps the token read from stdin (never an argument, which others on '
      'this machine may see), signs in and syncs.';

  @override
  Future<void> run() async {
    final (instance, home) = await _homeOf(this);
    final token = (await stdin.transform(utf8.decoder).join()).trim();
    if (token.isEmpty) {
      throw UsageException('No token on stdin.', usage);
    }
    await home.keepToken(token);
    final agent = await openAgent(home, instance);
    try {
      await agent.sync.syncNow();
      final shared = await agent.library.sharedStudysets();
      stderr.writeln(
        'Signed in on ${instance.host}; ${shared.length} studysets shared.',
      );
    } finally {
      await agent.close();
    }
  }
}

/// Syncs once.
final class _Sync() extends Command<void> {
  @override
  String get name => 'sync';

  @override
  String get description => 'Syncs the studysets shared with it, once.';

  @override
  Future<void> run() async {
    final (instance, home) = await _homeOf(this);
    final agent = await _open(home, instance);
    try {
      await agent.sync.syncNow();
    } finally {
      await agent.close();
    }
  }
}

/// Jellyfin over [client], which lists the agent among its user's devices as
/// [state] names this one.
JellyfinGateway _jellyfinOn(http.Client client, JellyfinState state) =>
    HttpJellyfinGateway(
      client,
      device: (id: state.deviceId, name: "Halkyon's agent", version: '0.1.0'),
    );

/// Signs the agent in to its own Jellyfin account, or out.
final class _Jellyfin() extends Command<void> {
  this {
    argParser.addFlag(
      'sign-out',
      negatable: false,
      help: 'Ends the sign-in, here and on Jellyfin.',
    );
  }

  @override
  String get name => 'jellyfin';

  @override
  String get description =>
      'Signs it in to a Jellyfin account of its own, for the books there.';

  @override
  String get invocation => 'halkyon-agent --instance URL jellyfin <address>';

  @override
  Future<void> run() async {
    final (_, home) = await _homeOf(this);
    final state = await home.jellyfin();
    final client = http.Client();
    final jellyfin = _jellyfinOn(client, state);
    Future<void> signOut() async {
      if (state.account case final account?) {
        try {
          await jellyfin.signOut(account);
        } on JellyfinException {
          stderr.writeln(
            'Jellyfin was not told: end "Halkyon\'s agent" there under Devices.',
          );
        }
      }
    }

    try {
      if (argResults!.flag('sign-out')) {
        await home.keepJellyfin(state.withAccount(null));
        await signOut();
        stderr.writeln('Signed out.');
        return;
      }
      final address =
          argResults!.rest.singleOrNull ??
          (throw UsageException('Name the Jellyfin server.', usage));
      if (!stdin.hasTerminal) {
        throw const AgentHomeRefused(
          'Run it in a terminal: it asks for the password there, unseen.',
        );
      }
      final server = await findJellyfinServer(jellyfin, address);
      stderr
        ..writeln(
          'Sign in with a user made for the agent on ${server.address}: no '
          'administrator, its book libraries alone, media downloads allowed.',
        )
        ..write('User: ');
      final user = stdin.readLineSync()?.trim() ?? '';
      stderr.write('Password (unseen): ');
      final String password;
      stdin.echoMode = false;
      try {
        password = stdin.readLineSync() ?? '';
      } finally {
        stdin.echoMode = true;
        stderr.writeln();
      }
      final account = await jellyfin.signIn(server, user, password);
      await home.keepJellyfin(state.withAccount(account));
      if (state.account?.token != account.token) {
        await signOut();
      }
      final books = await jellyfin.allBooks(account);
      stderr.writeln(
        'Signed in as ${account.userName}; it sees ${books.length} books. Its '
        'tools are there once its MCP client starts it again.',
      );
    } on JellyfinException catch (failure) {
      throw AgentHomeRefused(jellyfinSays(failure.problem));
    } finally {
      client.close();
    }
  }
}

/// Serves its tools over stdio until the client goes.
final class _Mcp() extends Command<void> {
  @override
  String get name => 'mcp';

  @override
  String get description =>
      'Serves its tools to an MCP client over stdio, e.g. '
      '`claude mcp add halkyon -- halkyon-agent --instance URL mcp`.';

  @override
  Future<void> run() async {
    final (instance, home) = await _homeOf(this);
    final jellyfin = await home.jellyfin();
    final agent = await _open(home, instance);
    final client = http.Client();
    final server = AgentServer(
      stdioChannel(input: stdin, output: stdout),
      agent.library,
      sync: agent.sync.syncNow,
      drafts: agent.drafts,
      books: switch (jellyfin.account) {
        final account? => AgentBooks(
          jellyfin: _jellyfinOn(client, jellyfin),
          account: account,
          writer: AgentWriter(agent.library),
          pdfs: agent.library.pdfs,
          folder: home.books,
          upload: agent.uploadFiles,
        ),
        null => null,
      },
    );
    try {
      await server.done;
    } finally {
      client.close();
      await agent.close();
    }
  }
}
