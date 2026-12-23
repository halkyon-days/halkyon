import 'dart:io';

import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/network/loopback.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/device_dictionary.dart';
import 'package:http/http.dart' as http;

/// The boundary to the files the instance offers devices (ADR 0012): which
/// there are, and each file's bytes. Tests replace it with a fake.
abstract interface class DeviceDictionaryGateway() {
  /// The files a device cutting [language] into words downloads; none when
  /// the instance offers none.
  Future<List<DeviceFile>> files(String language);

  /// The bytes of the file at [url], as they come.
  Stream<List<int>> download(Uri url);
}

/// [DeviceDictionaryGateway] asking the instance through the Serverpod
/// client, and downloading from its web server over HTTPS (or plain HTTP
/// to this machine, as a local instance serves).
class ServerpodDeviceDictionaryGateway(
  final protocol.Client _client,
  final http.Client _http,
) implements DeviceDictionaryGateway {
  @override
  Future<List<DeviceFile>> files(String language) async => [
    for (final file in await _client.dictionary.deviceFiles(language))
      if (Uri.tryParse(file.url) case final url?)
        DeviceFile(
          name: file.name,
          url: url,
          sha256: file.sha256,
          size: file.size,
        ),
  ];

  @override
  Stream<List<int>> download(Uri url) async* {
    if (url.scheme != 'https' && !isLoopback(url)) {
      throw HttpException('Not over HTTPS', uri: url);
    }
    final response = await _http.send(http.Request('GET', url));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Status ${response.statusCode}', uri: url);
    }
    yield* response.stream;
  }
}
