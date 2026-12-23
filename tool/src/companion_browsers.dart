/// The reading companion opened in the pinned browsers (Halkyon's ADR 0047,
/// step 2e): each built folder loaded as an extension, its page opened, and
/// its first screen waited for. Chrome is driven through the DevTools
/// protocol, Firefox through WebDriver BiDi; package:test drives neither so.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'web_browsers.dart';

/// The ID Chromium gives an extension loaded from [folder]: the first 32 hex
/// digits of the SHA-256 of its manifest's [key] (the public key, base64),
/// or without one of the folder's absolute path, written with the letters a
/// to p.
String chromiumExtensionId(String folder, {String? key}) => [
  for (final digit
      in sha256
          .convert(key == null ? utf8.encode(folder) : base64Decode(key))
          .toString()
          .substring(0, 32)
          .split(''))
    String.fromCharCode('a'.codeUnitAt(0) + int.parse(digit, radix: 16)),
].join();

/// The address Firefox gives the companion in the check's profile
/// ([firefoxProfilePrefs]), as it otherwise picks one at random.
const firefoxCompanionUuid = '5a1c0e2e-0047-4c0e-9a1a-000000000047';

/// The check's Firefox profile's `user.js`: the companion's address fixed,
/// and WebGL off unless [webGl], as on the runner, which has none for
/// Firefox, and in a Firefox set to protect its privacy.
String firefoxProfilePrefs({bool webGl = true}) =>
    'user_pref("extensions.webextensions.uuids", '
    '${jsonEncode(jsonEncode({'companion@halkyon.li': firefoxCompanionUuid}))});\n'
    '${webGl ? '' : 'user_pref("webgl.disabled", true);\n'}';

/// What the page is asked until it answers true: Flutter's semantics turned
/// on (its placeholder clicked), so the screen's text is in the page, and
/// the first start's second tile there.
const companionDrawn = '''
new Promise((resolve) => {
  document.querySelector('flt-semantics-placeholder')?.click();
  setTimeout(
    () => resolve(document.body.innerHTML.includes('Another instance')),
    1000,
  );
})''';

/// How long the page may take to show its first screen: five minutes, as
/// the runner, its memory capped, swaps while it loads (CI's Firefox missed
/// two, 20 Nov 2026; the laptop's takes seconds).
const _drawnWithin = Duration(minutes: 5);

/// How many of the page's last console lines a failure tells.
const _toldLines = 20;

/// What a browser writes to its stdout and stderr, read as it comes and its
/// last [kept] lines kept for a failure to tell.
///
/// Read, as a pipe holds 64 KB on Linux: a browser writing more to one that
/// nobody reads blocks, and its page with it. Firefox on the runner never
/// drew the companion (20 Nov 2026), its sandbox's complaints unread.
class BrowserOutput(Process process) {
  this {
    done = Future.wait([_read(process.stdout), _read(process.stderr)])
        .then((_) {});
  }

  /// How many of the last lines are kept.
  static const kept = 20;

  final _lines = <String>[];

  /// Completes once both streams have ended, as the browser exits.
  late final Future<void> done;

  /// The last [kept] lines, from either stream, as they came.
  List<String> get lastLines => List.unmodifiable(_lines);

  Future<void> _read(Stream<List<int>> stream) => stream
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter())
      .forEach((line) {
        _lines.add(line);
        if (_lines.length > kept) {
          _lines.removeAt(0);
        }
      });
}

/// A line of what the page wrote to its console or threw, from a protocol
/// [event]: Firefox's `log.entryAdded` (WebDriver BiDi), Chrome's
/// `Runtime.consoleAPICalled` and `Runtime.exceptionThrown` (the DevTools
/// protocol); null for anything else.
String? pageLogLine(Map<String, Object?> event) {
  final params = event['params'];
  if (params is! Map) {
    return null;
  }
  switch (event['method']) {
    case 'log.entryAdded':
      return '${params['level']}: ${params['text']}';
    case 'Runtime.consoleAPICalled':
      final args = [
        for (final arg in (params['args'] as List?) ?? const <Object?>[])
          if (arg is Map) arg['value'] ?? arg['description'],
      ];
      return '${params['type']}: ${args.join(' ')}';
    case 'Runtime.exceptionThrown':
      final details = params['exceptionDetails'];
      if (details is! Map) {
        return null;
      }
      final exception = details['exception'];
      return 'exception: '
          '${exception is Map ? exception['description'] : details['text']}';
  }
  return null;
}

/// Opens the companion built into [folder] in [browser] at [executable],
/// headless, and waits for its first screen; how long it took, or a
/// [ToolFailure] telling the page's last console lines and the browser's own
/// where it never shows.
///
/// Firefox goes without WebGL where not [webGl]; Chrome always has it, its
/// own in software.
Future<Duration> checkCompanion(
  WebBrowser browser,
  String executable,
  String folder, {
  bool webGl = true,
}) async {
  final profile = await Directory.systemTemp.createTemp('halkyon-companion-');
  final port = await _freePort();
  Process? process;
  BrowserOutput? output;
  try {
    switch (browser) {
      case WebBrowser.chrome:
        process = await Process.start(executable, [
          '--headless=new',
          '--user-data-dir=${profile.path}',
          '--disable-extensions-except=$folder',
          '--load-extension=$folder',
          '--remote-debugging-port=$port',
          '--enable-unsafe-swiftshader',
          'about:blank',
        ]);
        output = BrowserOutput(process);
        final manifest = jsonDecode(
          File('$folder/manifest.json').readAsStringSync(),
        ) as Map<String, Object?>;
        return await _inChrome(
          port,
          chromiumExtensionId(folder, key: manifest['key'] as String?),
        );
      case WebBrowser.firefox:
        File('${profile.path}/user.js')
            .writeAsStringSync(firefoxProfilePrefs(webGl: webGl));
        process = await Process.start(
          executable,
          [
            '--headless',
            '--profile',
            profile.path,
            '--remote-debugging-port=$port',
            '--no-remote',
          ],
          // BiDi reaches an extension's page only with it.
          environment: {'MOZ_REMOTE_ALLOW_SYSTEM_ACCESS': '1'},
        );
        output = BrowserOutput(process);
        return await _inFirefox(port, folder);
    }
  } on ToolFailure catch (failure) {
    final lines = output?.lastLines ?? const <String>[];
    throw ToolFailure(
      '${failure.reason}\n  ${browser.name} itself wrote'
      '${lines.isEmpty ? ' nothing' : ', last:\n'
                "${lines.map((line) => '    $line').join('\n')}"}',
    );
  } finally {
    if (process != null) {
      process.kill();
      await process.exitCode.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          process!.kill(ProcessSignal.sigkill);
          return -1;
        },
      );
    }
    await removeProfile(profile);
  }
}

/// Removes the browser's [profile] once it has been stopped: [delete]
/// again, [pause] apart, while the browser's helpers (Chrome's renderer, GPU
/// and crash reporter outlive it a moment) still write into it, for at most
/// [attempts] tries. One that never empties is left in the temporary folder
/// and [tell] says so, as what the browser showed is the check's result, not
/// its tidying up (on CI, 2 Dec 2026, the deletion had failed the check).
Future<void> removeProfile(
  Directory profile, {
  void Function(Directory) delete = _deleteRecursively,
  Duration pause = const Duration(milliseconds: 500),
  int attempts = 20,
  void Function(String) tell = _toStderr,
}) async {
  for (var attempt = 1; ; attempt++) {
    try {
      delete(profile);
      return;
    } on FileSystemException catch (error) {
      if (attempt >= attempts) {
        tell(
          'The browser profile ${profile.path} is left behind: '
          '${error.osError?.message ?? error.message}',
        );
        return;
      }
      await Future<void>.delayed(pause);
    }
  }
}

void _deleteRecursively(Directory directory) =>
    directory.deleteSync(recursive: true);

void _toStderr(String line) => stderr.writeln(line);

Future<Duration> _inChrome(int port, String id) async {
  final version = await _retried(() async {
    final request = await HttpClient().getUrl(
      Uri.parse('http://127.0.0.1:$port/json/version'),
    );
    return jsonDecode(
      await (await request.close()).transform(utf8.decoder).join(),
    ) as Map;
  });
  final browser = await _Protocol.connect(
    version['webSocketDebuggerUrl'] as String,
  );
  try {
    final target = await browser.send('Target.createTarget', {
      'url': 'chrome-extension://$id/index.html',
    });
    final attached = await browser.send('Target.attachToTarget', {
      'targetId': target['targetId'],
      'flatten': true,
    });
    final session = attached['sessionId']! as String;
    await browser.send('Runtime.enable', {}, session: session);
    return await _untilDrawn(browser, () async {
      final evaluated = await browser.send('Runtime.evaluate', {
        'expression': companionDrawn,
        'awaitPromise': true,
        'returnByValue': true,
      }, session: session);
      return (evaluated['result'] as Map?)?['value'] == true;
    }, 'Chrome');
  } finally {
    await browser.close();
  }
}

Future<Duration> _inFirefox(int port, String folder) async {
  final browser = await _retried(
    () => _Protocol.connect('ws://127.0.0.1:$port/session'),
  );
  try {
    await browser.send('session.new', {'capabilities': <String, Object>{}});
    await browser.send('session.subscribe', {
      'events': ['log.entryAdded'],
    });
    await browser.send('webExtension.install', {
      'extensionData': {'type': 'path', 'path': folder},
    });
    final created = await browser.send('browsingContext.create', {
      'type': 'tab',
    });
    final context = created['context'];
    await browser.send('browsingContext.navigate', {
      'context': context,
      'url': 'moz-extension://$firefoxCompanionUuid/index.html',
      'wait': 'complete',
    });
    return await _untilDrawn(browser, () async {
      final evaluated = await browser.send('script.evaluate', {
        'expression': companionDrawn,
        'target': {'context': context},
        'awaitPromise': true,
      });
      return (evaluated['result'] as Map?)?['value'] == true;
    }, 'Firefox');
  } finally {
    await browser.close();
  }
}

Future<Duration> _untilDrawn(
  _Protocol protocol,
  Future<bool> Function() drawn,
  String browser,
) async {
  final started = DateTime.now();
  final until = started.add(_drawnWithin);
  while (DateTime.now().isBefore(until)) {
    if (await drawn()) {
      return DateTime.now().difference(started);
    }
    await Future<void>.delayed(const Duration(seconds: 2));
  }
  final lines = protocol.logLines;
  final told = lines.length > _toldLines
      ? lines.sublist(lines.length - _toldLines)
      : lines;
  throw ToolFailure(
    'the companion showed no first screen in $browser within '
    '${_drawnWithin.inMinutes} minutes; '
    '${told.isEmpty ? 'its page wrote nothing to its console' : 'its page '
              "wrote, last:\n${told.map((line) => '    $line').join('\n')}"}',
  );
}

/// [attempt] until it succeeds, as the browser opens its port, for at most
/// 30 seconds.
Future<T> _retried<T>(Future<T> Function() attempt) async {
  final until = DateTime.now().add(const Duration(seconds: 30));
  while (true) {
    try {
      return await attempt();
    } on Object {
      if (DateTime.now().isAfter(until)) {
        rethrow;
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }
}

Future<int> _freePort() async {
  final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final port = socket.port;
  await socket.close();
  return port;
}

/// A JSON protocol over a WebSocket answering each command by its id: the
/// DevTools protocol's and WebDriver BiDi's alike.
class _Protocol._(final WebSocket _socket) {
  static Future<_Protocol> connect(String url) async {
    final protocol = _Protocol._(await WebSocket.connect(url));
    protocol._socket.listen(protocol._received, onDone: protocol._closed);
    return protocol;
  }

  final _waiting = <int, Completer<Map<String, Object?>>>{};
  var _last = 0;

  /// What the page wrote to its console or threw, as [pageLogLine] tells it.
  final logLines = <String>[];

  void _received(Object? message) {
    final json = jsonDecode(message! as String) as Map<String, Object?>;
    if (pageLogLine(json) case final line?) {
      logLines.add(line);
    }
    final waiting = _waiting.remove(json['id']);
    if (waiting == null) {
      return;
    }
    if (json['error'] case final error?) {
      waiting.completeError(ToolFailure('the browser answered: $error'));
    } else {
      waiting.complete((json['result'] as Map<String, Object?>?) ?? const {});
    }
  }

  void _closed() {
    for (final waiting in _waiting.values) {
      waiting.completeError(const ToolFailure('the browser went away'));
    }
    _waiting.clear();
  }

  Future<Map<String, Object?>> send(
    String method,
    Map<String, Object?> params, {
    String? session,
  }) {
    final id = ++_last;
    final answer = _waiting[id] = Completer();
    _socket.add(
      jsonEncode({
        'id': id,
        'method': method,
        'params': params,
        'sessionId': ?session,
      }),
    );
    return answer.future.timeout(const Duration(minutes: 1));
  }

  Future<void> close() => _socket.close();
}
