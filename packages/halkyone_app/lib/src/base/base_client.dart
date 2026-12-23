import 'package:halkyone_base_client/halkyone_base_client.dart' as base_client;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as core;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as idp;
import 'package:serverpod_client/serverpod_client.dart';

/// A client of an instance's halkyone_base alone, apart from an app's own
/// client: to ask an instance about itself before the app moves there, and
/// to sign in as another person than the one the app's client holds (it
/// holds no session unless given one, `authSessionManager`, which finds
/// Serverpod's auth module among [moduleLookup]).
class BaseClient(String host, {super.httpClientOverride})
    extends ServerpodClientShared {
  this
    : super(
        host,
        BaseProtocol(),
        streamingConnectionTimeout: null,
        connectionTimeout: null,
      );

  /// halkyone_base's endpoints.
  late final modules = base_client.Caller(this);

  /// Serverpod's auth module, which a session manager given to this client
  /// signs in and out through.
  late final _authCore = core.Caller(this);

  @override
  Map<String, EndpointRef> get endpointRefLookup => const {};

  @override
  Map<String, ModuleEndpointCaller> get moduleLookup => {
    'base': modules,
    'serverpod_auth_core': _authCore,
  };
}

/// How a [BaseClient] reads what the instance sends: halkyone_base's models,
/// and those of the auth modules beneath it. The instance names each by its
/// module (`halkyone_base.EmailSignInRefusedException`), as an app's own
/// generated protocol reads them; halkyone_base's own generated protocol
/// reads only its own.
class BaseProtocol() extends SerializationManager {
  static const _modules = {
    'halkyone_base.': base_client.Protocol.new,
    'serverpod_auth_idp.': idp.Protocol.new,
    'serverpod_auth_core.': core.Protocol.new,
  };

  final _base = base_client.Protocol();

  @override
  T deserialize<T>(dynamic data, [Type? t]) => _base.deserialize<T>(data, t);

  @override
  String? getClassNameForObject(Object? data) =>
      _base.getClassNameForObject(data);

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    if (data['className'] case final String name) {
      for (final MapEntry(key: prefix, value: protocol) in _modules.entries) {
        if (name.startsWith(prefix)) {
          return protocol().deserializeByClassName({
            ...data,
            'className': name.substring(prefix.length),
          });
        }
      }
    }
    return _base.deserializeByClassName(data);
  }
}
