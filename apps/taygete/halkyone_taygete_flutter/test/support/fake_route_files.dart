import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/route/data/route_files.dart';

/// [RouteFiles] in memory: the file [picked] next, files handed over with
/// [open], and the files shared kept in [shared], their types in
/// [sharedTypes].
class FakeRouteFiles({@override final bool shares = true})
    implements RouteFiles {
  final _opened = StreamController<OpenedFile>.broadcast();

  /// What [pick] gives next; null: the person cancels.
  OpenedFile? picked;

  final shared = <OpenedFile>[];
  final sharedTypes = <String>[];

  /// A file opened with Taygete or shared to it.
  void open(OpenedFile file) => _opened.add(file);

  @override
  Stream<OpenedFile> get opened => _opened.stream;

  @override
  Future<OpenedFile?> pick() async => picked;

  @override
  Future<bool> share({
    required String name,
    required Uint8List bytes,
    String mimeType = gpxMimeType,
  }) async {
    shared.add((name: name, bytes: bytes));
    sharedTypes.add(mimeType);
    return true;
  }
}
