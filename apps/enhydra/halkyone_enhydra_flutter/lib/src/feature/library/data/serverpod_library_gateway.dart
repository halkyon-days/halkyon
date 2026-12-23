import 'package:halkyone_enhydra_client/halkyone_enhydra_client.dart'
    as protocol;
import 'package:halkyone_enhydra_flutter/src/feature/library/data/library_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';

/// [LibraryGateway] on Enhydra's server (`LibraryEndpoint`), its catalogue
/// read as the app's own through the JSON both share (ADR 0080, D3).
class const ServerpodLibraryGateway(final protocol.Client _client)
    implements LibraryGateway {
  @override
  Future<LibraryCatalogue> catalogue() async =>
      LibraryCatalogue.fromJson((await _client.library.catalogue()).toJson());
}
