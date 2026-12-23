import 'package:flutter/foundation.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/feature/jellyfin/data/find_jellyfin_server.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/subtitles.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_store.dart';

/// The device's way to the person's own Jellyfin server: signing in and
/// out, its libraries, and its videos with their subtitles to learn from.
/// Nothing is asked of a server until the person opens what needs it, and
/// its address and token never reach the instance.
class JellyfinRepository(
  final JellyfinGateway Function(JellyfinDevice device) _gatewayFor,
  final JellyfinStore _store, {
  required final String deviceName,
  required final String appVersion,
}) {
  final _state = ValueNotifier<JellyfinState?>(null);
  final _writes = SerialQueue();
  JellyfinGateway? _gateway;

  /// What the device keeps of Jellyfin; null until [open] read it.
  ValueListenable<JellyfinState?> get state => _state;

  /// The account signed in with; null signed out, or before [open].
  JellyfinAccount? get account => _state.value?.account;

  /// Reads what the device keeps, once.
  Future<void> open() async {
    if (_state.value == null) {
      final state = await _store.read();
      _state.value ??= state;
    }
  }

  Future<JellyfinGateway> _ready() async {
    await open();
    return _gateway ??= _gatewayFor((
      id: _state.value!.deviceId,
      name: deviceName,
      version: appVersion,
    ));
  }

  Future<void> _keep(JellyfinState state) {
    _state.value = state;
    return _writes.run(() => _store.write(state));
  }

  /// The server at [address], as typed ([findJellyfinServer]).
  Future<JellyfinServer> find(String address) async =>
      await findJellyfinServer(await _ready(), address);

  /// Signs in to [server] as [user] with [password].
  Future<void> signIn(
    JellyfinServer server,
    String user,
    String password,
  ) async {
    final account = await (await _ready()).signIn(server, user, password);
    await _keep(_state.value!.withAccount(account));
  }

  /// The people [server] shows on its login screen; none where it can't
  /// say.
  Future<List<JellyfinPublicUser>> publicUsers(JellyfinServer server) async {
    try {
      return await (await _ready()).publicUsers(server);
    } on JellyfinException {
      return const [];
    }
  }

  /// Whether [server] lets devices sign in with a code.
  Future<bool> quickConnectEnabled(JellyfinServer server) async =>
      await (await _ready()).quickConnectEnabled(server);

  /// A code to approve in another of the person's Jellyfin apps, and the
  /// secret to sign in with once it is.
  Future<({String code, String secret})> startQuickConnect(
    JellyfinServer server,
  ) async => await (await _ready()).startQuickConnect(server);

  /// Signs in with [secret] if its code was approved; false while it isn't.
  Future<bool> finishQuickConnect(JellyfinServer server, String secret) async {
    final gateway = await _ready();
    if (!await gateway.quickConnectApproved(server, secret)) {
      return false;
    }
    final account = await gateway.finishQuickConnect(server, secret);
    await _keep(_state.value!.withAccount(account));
    return true;
  }

  /// Signs out: the server forgets the token if it can be reached, and the
  /// device in any case.
  Future<void> signOut() async {
    final account = this.account;
    if (account == null) {
      return;
    }
    await _keep(_state.value!.withAccount(null));
    try {
      await (await _ready()).signOut(account);
    } on JellyfinException {
      // Unreachable, or signed out there already.
    }
  }

  /// [call] with the account, or [JellyfinProblem.signedOut] without one; a
  /// token the server no longer takes signs the device out too.
  Future<T> _signedIn<T>(
    Future<T> Function(JellyfinGateway gateway, JellyfinAccount account) call,
  ) async {
    final gateway = await _ready();
    final account = this.account;
    if (account == null) {
      throw JellyfinException(problem: JellyfinProblem.signedOut);
    }
    try {
      return await call(gateway, account);
    } on JellyfinException catch (error) {
      if (error.problem == JellyfinProblem.signedOut &&
          this.account == account) {
        await _keep(_state.value!.withAccount(null));
      }
      rethrow;
    }
  }

  /// The libraries the account sees.
  Future<List<JellyfinItem>> libraries() =>
      _signedIn((gateway, account) => gateway.libraries(account));

  /// What [parentId] holds.
  Future<List<JellyfinItem>> children(String parentId) =>
      _signedIn((gateway, account) => gateway.children(account, parentId));

  /// Shows, films, episodes and videos whose name has [term].
  Future<List<JellyfinItem>> search(String term) => term.trim().isEmpty
      ? Future.value(const [])
      : _signedIn((gateway, account) => gateway.search(account, term.trim()));

  /// The libraries of books the account sees (Halkyon's ADR 0048).
  Future<List<JellyfinItem>> bookLibraries() =>
      _signedIn((gateway, account) => gateway.bookLibraries(account));

  /// The folders and books [parentId] holds.
  Future<List<JellyfinItem>> books(String parentId) =>
      _signedIn((gateway, account) => gateway.books(account, parentId));

  /// Every book within [parentId], at any depth; in every library of books
  /// without one.
  Future<List<JellyfinItem>> allBooks({String? parentId}) => _signedIn(
    (gateway, account) => gateway.allBooks(account, parentId: parentId),
  );

  /// How much larger a sealed file may be than what it holds (ADR 0019):
  /// the server's own allowance for an encrypted upload.
  static const sealedOverhead = 4096;

  /// The book whose file is named [fileName] (whatever its case) and is
  /// [byteSize] bytes, or for a [sealed] row's up to [sealedOverhead]
  /// smaller; any of that name where the server doesn't say its size. Null
  /// signed out, or for none (the developer's, 27 Nov 2026: a PDF this
  /// device lacks, found on the person's own server). What is found is
  /// checked by its hash once downloaded.
  Future<JellyfinItem?> bookHolding({
    required String fileName,
    required int byteSize,
    required bool sealed,
  }) async {
    await open();
    if (account == null) {
      return null;
    }
    final name = fileName.toLowerCase();
    for (final book in await allBooks()) {
      if (book.fileName?.toLowerCase() != name) {
        continue;
      }
      if (switch (book.size) {
        null => true,
        final size when sealed =>
          size <= byteSize && size >= byteSize - sealedOverhead,
        final size => size == byteSize,
      }) {
        return book;
      }
    }
    return null;
  }

  /// The file of the book [itemId], as it comes.
  Future<JellyfinDownload> download(String itemId) =>
      _signedIn((gateway, account) => gateway.download(account, itemId));

  /// The item [id].
  Future<JellyfinItem> item(String id) =>
      _signedIn((gateway, account) => gateway.item(account, id));

  /// What watching [itemId] takes.
  Future<JellyfinPlayback> playback(String itemId) =>
      _signedIn((gateway, account) => gateway.playback(account, itemId));

  /// Where [playback]'s video streams from, and the headers to ask with.
  ({Uri url, Map<String, String> headers})? streamOf(
    JellyfinPlayback playback,
  ) => switch ((_gateway, account)) {
    (final gateway?, final account?) => (
      url: gateway.streamOf(account, playback),
      headers: gateway.headersOf(account),
    ),
    _ => null,
  };

  /// The picture of [item], [height] pixels high, and the headers to ask
  /// with; null signed out.
  ({Uri url, Map<String, String> headers})? imageOf(
    JellyfinItem item, {
    int height = 360,
  }) => switch ((_gateway, account)) {
    (final gateway?, final account?) => (
      url: gateway.imageOf(account, item, height: height),
      headers: gateway.headersOf(account),
    ),
    _ => null,
  };

  /// The cues of [track] of [playback].
  Future<List<SubtitleCue>> subtitles(
    JellyfinPlayback playback,
    JellyfinSubtitleTrack track,
  ) => _signedIn(
    (gateway, account) async =>
        parseSubtitles(await gateway.subtitles(account, playback, track)),
  );

  /// The lyrics of the song [itemId] as lines: timed (`synced`) each from
  /// when it is sung to when the next is, or as text alone, all of them at
  /// the start; none without lyrics. Empty lines (pauses) are left out.
  Future<({List<SubtitleCue> lines, bool synced})> lyrics(
    String itemId, {
    Duration? runTime,
  }) => _signedIn((gateway, account) async {
    final lines = [
      for (final line in await gateway.lyrics(account, itemId))
        if (line.text.trim().isNotEmpty) line,
    ];
    final synced =
        lines.isNotEmpty && lines.every((line) => line.start != null);
    return (
      lines: [
        for (final (index, line) in lines.indexed)
          SubtitleCue(
            text: line.text.trim(),
            start: synced ? line.start! : Duration.zero,
            end: !synced
                ? Duration.zero
                : index + 1 < lines.length
                ? lines[index + 1].start!
                : (runTime != null && runTime > line.start!
                      ? runTime
                      : line.start! + const Duration(seconds: 8)),
          ),
      ],
      synced: synced,
    );
  });

  /// Tells the server how far [playback] went: it keeps where to resume.
  /// Failures are left unsaid: watching goes on without.
  Future<void> report(
    JellyfinPlayback playback,
    Duration position, {
    bool paused = false,
    bool started = false,
    bool stopped = false,
  }) async {
    try {
      await _signedIn(
        (gateway, account) => gateway.report(
          account,
          playback,
          position,
          paused: paused,
          started: started,
          stopped: stopped,
        ),
      );
    } on JellyfinException {
      // Progress is a convenience: never in the way of watching.
    }
  }
}
