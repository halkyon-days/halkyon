import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/src/halkyon_client.dart';
import 'package:halkyone_vscode/src/js/vscode.dart';
import 'package:halkyone_vscode/src/multipass.dart';
import 'package:halkyone_vscode/src/ssh_access.dart';
import 'package:halkyone_vscode/src/vm_keeper.dart';

/// Node's modules, the parts used.
extension type NodeModules(JSObject _) implements JSObject {
  external _ChildProcess get childProcess;
  external _Http get http;
  external _Files get files;
  external _Os get os;
  external _Path get path;
}

extension type _ChildProcess(JSObject _) implements JSObject {
  external _Process spawn(
    String executable,
    JSArray<JSString> arguments,
    _SpawnOptions options,
  );
}

extension type _SpawnOptions._(JSObject _) implements JSObject {
  external factory({bool windowsHide});
}

extension type _Process(JSObject _) implements JSObject {
  external _Stream get stdin;
  external _Stream get stdout;
  external _Stream get stderr;
  external void on(String event, JSFunction listener);
}

extension type _Stream(JSObject _) implements JSObject {
  external void on(String event, JSFunction listener);
  external void setEncoding(String encoding);
  external void end([JSAny? data]);
}

extension type _Http(JSObject _) implements JSObject {
  external _Request request(_RequestOptions options, JSFunction onResponse);
}

extension type _RequestOptions._(JSObject _) implements JSObject {
  external factory({
    String host,
    int port,
    String path,
    String method,
    int timeout,
  });
}

extension type _Request(JSObject _) implements _Stream {
  external void destroy();
}

extension type _Response(JSObject _) implements _Stream {
  external int get statusCode;
}

/// `fs/promises`.
extension type _Files(JSObject _) implements JSObject {
  external JSPromise<JSString> readFile(String path, String encoding);
  external JSPromise<JSAny?> writeFile(
    String path,
    String text,
    _WriteOptions options,
  );
  external JSPromise<JSAny?> mkdir(String path, _MakeOptions options);
  external JSPromise<JSAny?> rm(String path, _RemoveOptions options);
}

extension type _WriteOptions._(JSObject _) implements JSObject {
  external factory({int mode});
}

extension type _MakeOptions._(JSObject _) implements JSObject {
  external factory({bool recursive, int mode});
}

extension type _RemoveOptions._(JSObject _) implements JSObject {
  external factory({bool force});
}

extension type _Os(JSObject _) implements JSObject {
  external String homedir();
}

extension type _Path(JSObject _) implements JSObject {
  external String join(String first, String second);
  external String dirname(String path);
}

/// An error of Node's, which says what it is in `code`.
extension type _NodeError(JSObject _) implements JSObject {
  external JSAny? get code;
}

NodeModules get _node => bridge.node;

/// 0600 and 0700: the learner's alone.
const _ownFile = 384;
const _ownFolder = 448;

/// Whether [error], thrown or handed over by Node, says that there is no
/// such file or program.
bool _isMissing(JSAny? error) =>
    error != null &&
    error.isA<JSObject>() &&
    _NodeError(error as JSObject).code.dartify() == 'ENOENT';

/// Runs programs through Node.
class const NodeCommandRunner() implements CommandRunner {
  /// Letters of output kept, its end: a script may never stop writing.
  static const _most = 1 << 20;

  @override
  Future<CommandResult?> run(
    String executable,
    List<String> arguments, {
    String input = '',
  }) {
    final ended = Completer<CommandResult?>();
    final process = _node.childProcess.spawn(
      executable,
      [
        for (final argument in arguments) argument.toJS,
      ].toJS,
      _SpawnOptions(windowsHide: true),
    );
    final out = _Kept(process.stdout, _most);
    final err = _Kept(process.stderr, _most);
    process
      ..on(
        'error',
        ((JSObject error) {
          if (ended.isCompleted) {
            return;
          }
          if (_isMissing(error)) {
            ended.complete(null);
          } else {
            ended.complete((exitCode: 255, out: '', err: '$error'));
          }
        }).toJS,
      )
      ..on(
        'close',
        ((JSNumber? exitCode, JSAny? signal) {
          if (!ended.isCompleted) {
            ended.complete((
              exitCode: exitCode?.toDartInt ?? 255,
              out: out.text,
              err: err.text,
            ));
          }
        }).toJS,
      );
    process.stdin
      // it may end without reading its input
      ..on('error', ((JSAny? _) {}).toJS)
      ..end(input.toJS);
    return ended.future;
  }
}

/// The last of what a stream wrote.
class _Kept(_Stream stream, final int _most) {
  this {
    stream
      ..setEncoding('utf8')
      ..on(
        'data',
        ((JSString chunk) {
          text += chunk.toDart;
          if (text.length > 2 * _most) {
            text = text.substring(text.length - _most);
          }
        }).toJS,
      );
  }

  String text = '';
}

/// Posts to this machine's ports through Node.
class const NodeLinkTransport() implements LinkTransport {
  @override
  Future<PortAnswer?> post(int port, Uint8List body) {
    final answered = Completer<PortAnswer?>();
    void answer(PortAnswer? answer) {
      if (!answered.isCompleted) {
        answered.complete(answer);
      }
    }

    late final _Request request;
    request = _node.http.request(
      _RequestOptions(
        host: '127.0.0.1',
        port: port,
        path: practiceLinkPath,
        method: 'POST',
        timeout: 20000,
      ),
      ((_Response response) {
        final bytes = BytesBuilder(copy: false);
        response
          ..on(
            'data',
            ((JSUint8Array chunk) => bytes.add(chunk.toDart)).toJS,
          )
          ..on(
            'end',
            (() => answer((
              bytes: response.statusCode == 200 ? bytes.takeBytes() : null,
              refused: response.statusCode == 403,
            ))).toJS,
          )
          ..on('error', ((JSAny? _) => answer(null)).toJS);
      }).toJS,
    );
    request
      ..on('error', ((JSAny? _) => answer(null)).toJS)
      ..on(
        'timeout',
        (() {
          request.destroy();
          answer(null);
        }).toJS,
      )
      ..end(body.toJS);
    return answered.future;
  }
}

Future<String?> _read(String path) async {
  try {
    return (await _node.files.readFile(path, 'utf8').toDart).toDart;
    // thrown on as it is unless there is no such file: one that can't be
    // read must never be taken for empty and written over
  } on Object catch (error) {
    // a rejected promise throws the JavaScript error itself
    if (_isMissing(error.jsify())) {
      return null;
    }
    rethrow;
  }
}

Future<void> _write(String path, String text) async {
  await _node.files
      .mkdir(
        _node.path.dirname(path),
        _MakeOptions(recursive: true, mode: _ownFolder),
      )
      .toDart;
  await _node.files.writeFile(path, text, _WriteOptions(mode: _ownFile)).toDart;
}

/// The learner's `~/.ssh`.
class NodeSshFolder() implements SshFolder {
  late final _folder = _node.path.join(_node.os.homedir(), '.ssh');

  @override
  String absolute(String path) => _node.path.join(_folder, path);

  @override
  Future<String?> read(String path) => _read(absolute(path));

  @override
  Future<void> write(String path, String text) => _write(absolute(path), text);

  @override
  Future<void> delete(String path) async =>
      await _node.files.rm(absolute(path), _RemoveOptions(force: true)).toDart;
}

/// Files in the editor's folder for the extension, read anew each time, as
/// its other windows write them too.
class NodeStore(final String _folder) implements DeviceStore {
  String _pathOf(String key) => _node.path.join(_folder, '$key.json');

  @override
  Future<String?> read(String key) => _read(_pathOf(key));

  @override
  Future<void> write(String key, String value) => _write(_pathOf(key), value);
}
