import 'dart:developer';
import 'dart:ffi';
import 'dart:io';
import 'dart:math' show Random, min;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:file_picker/file_picker.dart' as file_picker;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:halkyone_app/src/files/file_saver.dart';
import 'package:path/path.dart' as p;

/// [FileSaver] with the platform's own dialog: `file_selector`'s on the
/// desktop; on Android and iOS, where that has none, the system's through
/// `file_picker` (Android's Storage Access Framework, iOS's document picker).
///
/// What it saves may be secret (a recovery phrase, recovery codes, an
/// archive with a person's progress), so on the desktop the file is the own
/// user's alone ([writePrivately]), and on iOS the copy the picker leaves in
/// the app's temporary folder goes once it is done ([forgetPickerCopy]).
class PlatformFileSaver() implements FileSaver {
  @override
  Future<bool> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        return await file_picker.FilePicker.saveFile(
              fileName: name,
              bytes: bytes,
              mimeType: mimeType,
            ) !=
            null;
      } finally {
        if (Platform.isIOS) {
          await forgetPickerCopy(name);
        }
      }
    }
    final location = await getSaveLocation(suggestedName: name);
    if (location == null) {
      return false;
    }
    await writePrivately(location.path, bytes);
    return true;
  }
}

/// Writes [bytes] to [path] so that nobody but the own user ever reads them
/// (the reading of the fixes), where the platform has modes (Linux, macOS).
///
/// On Linux into a new file beside it, made 0600 as it is created (`O_EXCL`,
/// so never one another user made first) and written through the
/// descriptor that made it, then renamed over [path], and the folder
/// flushed. So the file the person chose is replaced whole, never written
/// into: whoever held the old one open, or a link to it, reads only what it
/// held. Refused, with nothing written, where [path] is a symbolic link
/// (never followed) or a file another user owns.
///
/// On macOS in place ([inPlace]; the short reading's M1), as its sandbox
/// lets the app reach the file the person chose and nothing beside it: the
/// file is opened without following a link or waiting on a pipe, refused
/// with nothing written unless it is a file of the own user's, then made
/// 0600 and emptied before anything is written. Whoever held it open, or
/// a link to it, reads what is saved. The apps' sandbox grants reading and
/// writing the files the person chooses
/// (`com.apple.security.files.user-selected.read-write`), which Learn's
/// exports needed too.
///
/// Windows' files keep their folder's rights, a user's own folders being
/// theirs alone, and are written in place.
///
/// [FileSystemException] for a refusal or a failure.
Future<void> writePrivately(
  String path,
  Uint8List bytes, {
  @visibleForTesting bool? inPlace,
}) async {
  if (!Platform.isLinux && !Platform.isMacOS) {
    await File(path).writeAsBytes(bytes, flush: true);
    return;
  }
  if (inPlace ?? Platform.isMacOS) {
    _writeInPlace(path, bytes);
  } else {
    _writeAndRename(path, bytes);
  }
}

/// [writePrivately] on Linux: a new file beside [path], renamed over it.
void _writeAndRename(String path, Uint8List bytes) {
  _refuseLinkOrOthers(path);
  // Named apart from [path], so a name as long as the folder takes still
  // leaves room (the short reading).
  final temporary = p.join(p.dirname(path), '.halkyon-${_randomHex()}.tmp');
  try {
    final fd = _posix.open(temporary, _posix.newFileFlags);
    try {
      _posix
        ..makePrivate(fd, temporary)
        ..writeAll(fd, bytes, temporary)
        ..flush(fd, temporary);
    } finally {
      _posix.close(fd);
    }
    // Checked once more: a link put there meanwhile is replaced by the
    // rename, never followed, but the person is told.
    _refuseLinkOrOthers(path);
    _posix.rename(temporary, path);
  } on Object {
    _posix.unlinkQuietly(temporary);
    rethrow;
  }
  _posix.flushFolder(p.dirname(path));
}

/// [writePrivately] on macOS: [path] itself, checked through the
/// descriptor that opened it.
void _writeInPlace(String path, Uint8List bytes) {
  final fd = _posix.open(path, _posix.chosenFileFlags);
  try {
    final found = _posix.fstat(fd, path);
    if (!found.isFile) {
      throw FileSystemException('Not a file', path);
    }
    if (found.owner != _posix.geteuid()) {
      throw FileSystemException("Another user's file", path);
    }
    _posix
      ..makePrivate(fd, path)
      ..empty(fd, path)
      ..writeAll(fd, bytes, path)
      ..flush(fd, path);
  } finally {
    _posix.close(fd);
  }
}

/// Removes the copy of the file named [name] that file_picker (checked with
/// file_picker_darwin v2.1.2) writes into the app's temporary folder
/// ([temporary], `NSTemporaryDirectory()`, Dart's [Directory.systemTemp] on
/// iOS) for the system's picker to export, and never removes, whether the
/// person saved or cancelled.
Future<void> forgetPickerCopy(String name, {Directory? temporary}) async {
  final copy = File(p.join((temporary ?? Directory.systemTemp).path, name));
  try {
    if (copy.existsSync()) {
      await copy.delete();
    }
  } on FileSystemException catch (error) {
    log(
      "The picker's copy stayed: ${error.osError?.errorCode}",
      name: 'Files',
    );
  }
}

String _randomHex() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 8; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Refuses [path] when it is a symbolic link or a file another user owns;
/// nothing there passes.
void _refuseLinkOrOthers(String path) {
  final found = _posix.lstat(path);
  if (found == null) {
    return;
  }
  if (found.isLink) {
    throw FileSystemException('A symbolic link: never followed', path);
  }
  if (found.owner != _posix.geteuid()) {
    throw FileSystemException("Another user's file", path);
  }
}

final _posix = _Posix();

/// A file's type and owner, as `stat` reads them.
typedef _Found = ({bool isLink, bool isFile, int owner});

/// The few calls of the C library [writePrivately] needs, through the
/// library already in the process: dart:io sets no modes, creates nothing
/// exclusively, and running chmod(1) would leave a sandboxed macOS app
/// without the file's access. Each is a leaf call, so no Dart runs between
/// a call and reading its `errno`.
final class _Posix() {
  final DynamicLibrary _library = DynamicLibrary.process();

  /// open(2), whose mode comes among its variable arguments: Apple's Arm
  /// passes those on the stack, not in a register, so a mode bound as a
  /// fixed argument reached it as whatever the stack held (the short
  /// reading's H1).
  late final _open = _library
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Int32, VarArgs<(Uint32,)>),
        int Function(Pointer<Utf8>, int, int)
      >('open', isLeaf: true);
  late final _write = _library
      .lookupFunction<
        IntPtr Function(Int32, Pointer<Uint8>, IntPtr),
        int Function(int, Pointer<Uint8>, int)
      >('write', isLeaf: true);
  late final _fsync = _library
      .lookupFunction<Int32 Function(Int32), int Function(int)>(
        'fsync',
        isLeaf: true,
      );
  late final _fchmod = _library
      .lookupFunction<Int32 Function(Int32, Uint32), int Function(int, int)>(
        'fchmod',
        isLeaf: true,
      );
  late final _ftruncate = _library
      .lookupFunction<Int32 Function(Int32, Int64), int Function(int, int)>(
        'ftruncate',
        isLeaf: true,
      );
  late final _close = _library
      .lookupFunction<Int32 Function(Int32), int Function(int)>(
        'close',
        isLeaf: true,
      );
  late final _rename = _library
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Pointer<Utf8>),
        int Function(Pointer<Utf8>, Pointer<Utf8>)
      >('rename', isLeaf: true);
  late final _unlink = _library
      .lookupFunction<
        Int32 Function(Pointer<Utf8>),
        int Function(Pointer<Utf8>)
      >('unlink', isLeaf: true);
  late final geteuid = _library
      .lookupFunction<Uint32 Function(), int Function()>(
        'geteuid',
        isLeaf: true,
      );

  /// Where this thread's `errno` is.
  late final _errnoAt = _library
      .lookupFunction<Pointer<Int32> Function(), Pointer<Int32> Function()>(
        Platform.isMacOS ? '__error' : '__errno_location',
        isLeaf: true,
      );

  /// `EINTR`, alike on Linux and macOS.
  static const _interrupted = 4;

  /// [call] again while a signal interrupts it, a few hundred times at most.
  int _again(int Function() call) {
    for (var tries = 0; ; tries++) {
      final result = call();
      if (result != -1 || tries >= 300 || _errnoAt().value != _interrupted) {
        return result;
      }
    }
  }

  bool get _arm64Linux => Abi.current() == Abi.linuxArm64;

  /// `O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC`, as each
  /// system numbers them: a new file, never one there or a link's.
  int get newFileFlags => Platform.isMacOS
      ? 0x1 | 0x200 | 0x800 | 0x100 | 0x1000000
      : 0x1 | 0x40 | 0x80 | _linuxNoFollow | 0x80000;

  /// `O_WRONLY | O_CREAT | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC`: the file
  /// chosen, made if none is there, never a link's, and a pipe without a
  /// reader refused rather than waited on. Not `O_TRUNC`: nothing of a file
  /// that is refused is touched.
  int get chosenFileFlags => Platform.isMacOS
      ? 0x1 | 0x200 | 0x100 | 0x4 | 0x1000000
      : 0x1 | 0x40 | _linuxNoFollow | 0x800 | 0x80000;

  /// `O_NOFOLLOW`: Arm's Linux numbers it otherwise than the generic one.
  int get _linuxNoFollow => _arm64Linux ? 0x8000 : 0x20000;

  /// `O_RDONLY | O_CLOEXEC`, for a folder.
  int get _folderFlags => Platform.isMacOS ? 0x1000000 : 0x80000;

  /// A descriptor of [path] opened with [flags], a file it makes 0600.
  int open(String path, int flags) {
    final native = path.toNativeUtf8();
    try {
      final fd = _again(() => _open(native, flags, 0x180));
      if (fd < 0) {
        throw FileSystemException('Opening it failed', path);
      }
      return fd;
    } finally {
      malloc.free(native);
    }
  }

  /// Makes [fd]'s file 0600, whatever the umask or the mode it had.
  void makePrivate(int fd, String path) {
    if (_again(() => _fchmod(fd, 0x180)) != 0) {
      throw FileSystemException('Making it private failed', path);
    }
  }

  /// Empties [fd]'s file.
  void empty(int fd, String path) {
    if (_again(() => _ftruncate(fd, 0)) != 0) {
      throw FileSystemException('Emptying it failed', path);
    }
  }

  /// Writes all of [bytes] through [fd], a mebibyte a call, and wipes the
  /// copy made for it, which may hold a secret, whatever happens.
  void writeAll(int fd, Uint8List bytes, String path) {
    final buffer = malloc<Uint8>(bytes.isEmpty ? 1 : bytes.length);
    final copy = buffer.asTypedList(bytes.length);
    try {
      copy.setAll(0, bytes);
      var written = 0;
      while (written < bytes.length) {
        final chunk = min(bytes.length - written, 1 << 20);
        final wrote = _again(() => _write(fd, buffer + written, chunk));
        if (wrote <= 0) {
          throw FileSystemException('Writing failed', path);
        }
        written += wrote;
      }
    } finally {
      copy.fillRange(0, bytes.length, 0);
      malloc.free(buffer);
    }
  }

  /// Waits until [fd]'s file is on the disk.
  void flush(int fd, String path) {
    if (_again(() => _fsync(fd)) != 0) {
      throw FileSystemException('Flushing failed', path);
    }
  }

  /// Waits until [folder]'s entries, a file renamed into it, are on the
  /// disk; a folder that can't be read (one written to without reading) is
  /// left as it is, the file in it saved all the same.
  void flushFolder(String folder) {
    final native = folder.toNativeUtf8();
    try {
      final fd = _again(() => _open(native, _folderFlags, 0));
      if (fd < 0) {
        log('The folder could not be flushed', name: 'Files');
        return;
      }
      try {
        if (_again(() => _fsync(fd)) != 0) {
          log('The folder could not be flushed', name: 'Files');
        }
      } finally {
        _close(fd);
      }
    } finally {
      malloc.free(native);
    }
  }

  /// Closes [fd]; never again on an interruption, which closed it already.
  void close(int fd) => _close(fd);

  void rename(String from, String to) {
    final nativeFrom = from.toNativeUtf8();
    final nativeTo = to.toNativeUtf8();
    try {
      if (_again(() => _rename(nativeFrom, nativeTo)) != 0) {
        throw FileSystemException('Renaming failed', to);
      }
    } finally {
      malloc
        ..free(nativeFrom)
        ..free(nativeTo);
    }
  }

  void unlinkQuietly(String path) {
    final native = path.toNativeUtf8();
    try {
      _unlink(native);
    } finally {
      malloc.free(native);
    }
  }

  /// [path]'s type and owner, not following a link; null where nothing is.
  _Found? lstat(String path) {
    final native = path.toNativeUtf8();
    try {
      return _stat(path, (buffer) => _lstat(native, buffer));
    } finally {
      malloc.free(native);
    }
  }

  /// The type and owner of [fd]'s file, [path].
  _Found fstat(int fd, String path) =>
      _stat(path, (buffer) => _fstat(fd, buffer)) ??
      (throw FileSystemException('Its owner is unknown', path));

  /// What [call] reads into a buffer of `stat`'s; null where nothing is.
  _Found? _stat(String path, int Function(Pointer<Uint8>) call) {
    // Where `struct stat` (macOS) or `struct statx` (Linux, alike on every
    // architecture) keeps the mode and the owner.
    final (:mode, :owner) = Platform.isMacOS
        ? (mode: 4, owner: 16)
        : (mode: 28, owner: 20);
    final buffer = calloc<Uint8>(256);
    try {
      if (_again(() => call(buffer)) != 0) {
        // `ENOENT`, alike on Linux and macOS; anything else refuses.
        if (_errnoAt().value == 2) {
          return null;
        }
        throw FileSystemException('Its owner is unknown', path);
      }
      final view = ByteData.sublistView(buffer.asTypedList(256));
      final type = view.getUint16(mode, Endian.host) & 0xf000;
      return (
        isLink: type == 0xa000,
        isFile: type == 0x8000,
        owner: view.getUint32(owner, Endian.host),
      );
    } finally {
      calloc.free(buffer);
    }
  }

  /// lstat(2): on Intel Macs its 64-bit inode variant, whose layout Arm's
  /// has; on Linux statx(2), whose layout is the same everywhere (glibc 2.28
  /// on, older than any Flutter runs on), where `lstat` itself is a symbol
  /// only from glibc 2.33 and `__lxstat`'s versions differ by architecture.
  late final int Function(Pointer<Utf8>, Pointer<Uint8>) _lstat =
      Platform.isMacOS
      ? _macStat<Pointer<Utf8>>('lstat')
      : (path, buffer) => _statx(_atCurrentFolder, path, _noFollow, buffer);

  /// fstat(2), as [_lstat].
  late final int Function(int, Pointer<Uint8>) _fstat = Platform.isMacOS
      ? _macStat<int>('fstat')
      : (fd, buffer) => _statx(fd, _noPath, _emptyPath, buffer);

  /// The Mac's [name] (`lstat` or `fstat`), its 64-bit inode variant on
  /// Intel.
  int Function(T, Pointer<Uint8>) _macStat<T>(String name) {
    final found = _library.providesSymbol('$name\$INODE64')
        ? '$name\$INODE64'
        : name;
    if (T == int) {
      final call = _library
          .lookupFunction<
            Int32 Function(Int32, Pointer<Uint8>),
            int Function(int, Pointer<Uint8>)
          >(found, isLeaf: true);
      return (at, buffer) => call(at as int, buffer);
    }
    final call = _library
        .lookupFunction<
          Int32 Function(Pointer<Utf8>, Pointer<Uint8>),
          int Function(Pointer<Utf8>, Pointer<Uint8>)
        >(found, isLeaf: true);
    return (at, buffer) => call(at as Pointer<Utf8>, buffer);
  }

  late final int Function(int, Pointer<Utf8>, int, Pointer<Uint8>) _statx = () {
    final statx = _library
        .lookupFunction<
          Int32 Function(Int32, Pointer<Utf8>, Int32, Uint32, Pointer<Uint8>),
          int Function(int, Pointer<Utf8>, int, int, Pointer<Uint8>)
        >('statx', isLeaf: true);
    // `STATX_TYPE | STATX_MODE | STATX_UID`.
    return (int at, Pointer<Utf8> path, int flags, Pointer<Uint8> buffer) =>
        statx(at, path, flags, 0x1 | 0x2 | 0x8, buffer);
  }();

  /// `AT_FDCWD`.
  static const _atCurrentFolder = -100;

  /// `AT_SYMLINK_NOFOLLOW`.
  static const _noFollow = 0x100;

  /// `AT_EMPTY_PATH`, the descriptor's own file.
  static const _emptyPath = 0x1000;

  /// The empty path [_emptyPath] reads, kept for the process.
  late final Pointer<Utf8> _noPath = ''.toNativeUtf8();
}
