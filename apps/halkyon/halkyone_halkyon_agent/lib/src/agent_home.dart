import 'dart:convert';
import 'dart:io';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/file_documents.dart';
import 'package:halkyone_core/halkyone_core.dart' show DocumentShelf;
import 'package:halkyone_halkyon_agent/src/agent_drafts.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_state.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:path/path.dart' as p;

/// Why the agent's home wasn't opened or read: a folder or file others may
/// read or change, or an instance it wouldn't reach safely.
final class const AgentHomeRefused(
  /// What to tell the person running it.
  final String message,
) implements Exception {
  @override
  String toString() => message;
}

/// Where the agent keeps its token, keys and data for one instance
/// (Halkyon's ADR 0044, D50): `<root>/<host>[_<port>]`, mode 0700, its
/// files 0600, as ssh keeps keys: what others may read or change is
/// refused rather than read. The agent runs as a user of its own (D7),
/// whose boundary protects them.
final class AgentHome._(
  /// The instance's folder.
  final Directory folder,
) {
  /// The folder for [instance] in [root], made if it isn't there. Refused
  /// for an instance over plain HTTP other than this machine, and for a
  /// folder others may enter; refused on Windows ([windows]), whose files
  /// keep no POSIX modes to hold the token and keys to, before anything is
  /// made (the developer's, 30 Nov 2026: Linux and macOS, on Windows in
  /// WSL).
  static Future<AgentHome> open(
    Directory root,
    Uri instance, {
    bool? windows,
  }) async {
    if (windows ?? Platform.isWindows) {
      throw const AgentHomeRefused(
        "Halkyon's agent runs on Linux or macOS: it keeps its token and keys "
        "as ssh keeps keys, its user's alone, which Windows' files can't say. "
        'On Windows, run it in WSL.',
      );
    }
    final local = const {'localhost', '127.0.0.1', '::1'}.contains(
      instance.host,
    );
    if (instance.scheme != 'https' && !(instance.scheme == 'http' && local)) {
      throw AgentHomeRefused(
        'The instance $instance is reached over HTTPS only, or plain HTTP '
        'on this machine: the token would travel in the clear.',
      );
    }
    final name = instance.hasPort
        ? '${instance.host}_${instance.port}'
        : instance.host;
    final folder = Directory(p.join(root.path, name));
    if (!folder.existsSync()) {
      await _private(root, mode: '700');
      await folder.create(recursive: true);
      await _chmod(folder.path, '700');
    }
    _refuseShared(folder.path, 'The folder');
    return AgentHome._(folder);
  }

  /// The default root, where the system keeps an app's data (ADR 0068,
  /// D3): on Linux `$XDG_CONFIG_HOME/halkyon-agent`, else
  /// `~/.config/halkyon-agent`; on macOS `~/Library/Application
  /// Support/halkyon-agent`; on Windows `%APPDATA%\halkyon-agent`. [os]
  /// and [environment] are this machine's unless given.
  static Directory defaultRoot({String? os, Map<String, String>? environment}) {
    final env = environment ?? Platform.environment;
    final home = env['HOME'] ?? '.';
    return Directory(switch (os ?? Platform.operatingSystem) {
      'windows' => p.windows.join(
        env['APPDATA'] ??
            p.windows.join(env['USERPROFILE'] ?? '.', 'AppData', 'Roaming'),
        'halkyon-agent',
      ),
      'macos' => p.posix.join(
        home,
        'Library',
        'Application Support',
        'halkyon-agent',
      ),
      _ => p.posix.join(switch (env['XDG_CONFIG_HOME']) {
        final String config when config.isNotEmpty => config,
        _ => p.posix.join(home, '.config'),
      }, 'halkyon-agent'),
    });
  }

  File get _tokenFile => File(p.join(folder.path, 'token'));
  File get _keysFile => File(p.join(folder.path, 'keys.json'));
  File get _keysSetFile => File(p.join(folder.path, 'keys_set'));

  /// The local synced database.
  String get database => p.join(folder.path, 'sync.sqlite');

  /// Its small documents, as the app keeps a person's: the public keys
  /// pinned for the members of its spaces (`key_pins.json`), and what it saw
  /// of privacy, which the instance can't take back (`privacy.json`).
  DocumentShelf get shelf => FileDocumentShelf(folder);

  /// People's files, as the app keeps them.
  Directory get files => Directory(p.join(folder.path, 'files'));

  /// Its drafts (Halkyon's ADR 0065, D9): `drafts/<studyset>/draft.json`,
  /// each folder its user's alone, as everything else here.
  DraftStore get drafts =>
      _HomeDrafts(Directory(p.join(folder.path, 'drafts')));

  /// The token its owner made, kept by `sign-in`; null before.
  Future<String?> token() async => (await _read(_tokenFile))?.trim();

  /// Where books from Jellyfin are saved to be read, its user's alone; made
  /// where it isn't there.
  Future<Directory> books() async {
    final folder = Directory(p.join(this.folder.path, 'books'));
    await _private(folder, mode: '700');
    _refuseShared(folder.path, 'The folder');
    return folder;
  }

  File get _jellyfinFile => File(p.join(folder.path, 'jellyfin.json'));

  /// The agent's own Jellyfin account (Halkyon's ADR 0048), as
  /// [keepJellyfin] kept it; signed out where nothing was.
  Future<JellyfinState> jellyfin() async =>
      switch (await _read(_jellyfinFile)) {
        final String json => jellyfinStateFromJson(jsonDecode(json)),
        null => JellyfinState(deviceId: newJellyfinDeviceId()),
      };

  /// Keeps [state], its token with it, for its user alone.
  Future<void> keepJellyfin(JellyfinState state) =>
      _write(_jellyfinFile, jsonEncode(jellyfinStateToJson(state)));

  /// Keeps [token], for its user alone.
  Future<void> keepToken(String token) =>
      _write(_tokenFile, '${token.trim()}\n');

  /// The token to sign in with: [given] as it starts (Claude Desktop hands
  /// over the one pasted into its form, ADR 0068, D2), kept in place of
  /// the one before where it differs; else the one kept; null with
  /// neither.
  Future<String?> tokenFor(String? given) async {
    final kept = await token();
    final fresh = given?.trim() ?? '';
    if (fresh.isEmpty) {
      return kept;
    }
    if (fresh != kept) {
      await keepToken(fresh);
    }
    return fresh;
  }

  /// Its key pair, made on its first sign-in; null before.
  Future<UnlockedAccountKeys?> keys() async => switch (await _read(_keysFile)) {
    final String json => UnlockedAccountKeys.fromJson(
      jsonDecode(json) as Map<String, Object?>,
    ),
    null => null,
  };

  /// Keeps [keys], for its user alone.
  Future<void> keepKeys(UnlockedAccountKeys keys) =>
      _write(_keysFile, jsonEncode(keys.toJson()));

  /// Whether the register holds its keys' public halves, as noted.
  Future<bool> keysSet() async => await _read(_keysSetFile) != null;

  /// Notes that the register holds its keys' public halves.
  Future<void> noteKeysSet() => _write(_keysSetFile, '');

  /// [file]'s text; null where it isn't there; refused where others may
  /// read or change it.
  static Future<String?> _read(File file) async {
    if (!file.existsSync()) {
      return null;
    }
    _refuseShared(file.path, 'The file');
    return await file.readAsString();
  }

  /// Writes [text] into [file] made readable to its user alone first, so
  /// it is never readable to others, not even for a moment.
  static Future<void> _write(File file, String text) async {
    final temp = File('${file.path}.new');
    await temp.writeAsString('');
    await _chmod(temp.path, '600');
    await temp.writeAsString(text, flush: true);
    await temp.rename(file.path);
  }

  /// [directory] made, for its user alone where it is new.
  static Future<void> _private(
    Directory directory, {
    required String mode,
  }) async {
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
      await _chmod(directory.path, mode);
    }
  }

  static Future<void> _chmod(String path, String mode) async {
    // Windows has no POSIX modes: the user's profile folder, where the
    // home is (ADR 0068, D3), is theirs by its ACL.
    if (Platform.isWindows) {
      return;
    }
    final result = await Process.run('chmod', [mode, path]);
    if (result.exitCode != 0) {
      throw AgentHomeRefused("Couldn't make $path its user's alone.");
    }
  }

  /// Refuses [path] where its group or others may read, write or enter it.
  static void _refuseShared(String path, String what) {
    if (Platform.isWindows) {
      return;
    }
    if (FileStat.statSync(path).mode & 0x3f != 0) {
      throw AgentHomeRefused(
        "$what $path is open to others; make it its user's alone "
        '(chmod go-rwx) and its token new.',
      );
    }
  }
}

/// [AgentHome.drafts].
final class _HomeDrafts(final Directory _root) implements DraftStore {
  /// A studyset's id as a folder's name: nothing that leaves the folder.
  static final _name = RegExp(r'^[A-Za-z0-9_-]+$');

  File _file(String studysetId) {
    if (!_name.hasMatch(studysetId)) {
      throw AgentHomeRefused('Not a studyset: $studysetId.');
    }
    return File(p.join(_root.path, studysetId, 'draft.json'));
  }

  @override
  Future<Map<String, Object?>?> read(String studysetId) async =>
      switch (await AgentHome._read(_file(studysetId))) {
        final String json => jsonDecode(json) as Map<String, Object?>,
        null => null,
      };

  @override
  Future<void> write(String studysetId, Map<String, Object?> draft) async {
    final file = _file(studysetId);
    await AgentHome._private(_root, mode: '700');
    await AgentHome._private(file.parent, mode: '700');
    await AgentHome._write(file, jsonEncode(draft));
  }

  @override
  Future<void> delete(String studysetId) async {
    final folder = _file(studysetId).parent;
    if (folder.existsSync()) {
      await folder.delete(recursive: true);
    }
  }
}
