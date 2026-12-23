/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:halkyone_base_server/halkyone_base_server.dart' as _ix7z5lt9;
import 'package:halkyone_myrmex_server/src/generated/future_calls.dart'
    as _inttl6t9;
import 'package:halkyone_myrmex_server/src/generated/search/place_point.dart'
    as _ihbhtl0q;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart'
    as _izehhkf5;

import '../search/search_endpoint.dart' as _i2f0v2ey;
import '../weather/weather_endpoint.dart' as _i8nd21di;
export 'future_calls.dart' show ServerpodFutureCallsGetter;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
    modules['halkyone_base'] = _ix7z5lt9.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_idp'] = _iais.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_offline_sync'] = _izehhkf5.Endpoints()
      ..initializeOwnEndpoints(server);
    modules['serverpod_auth_core'] = _iacs.Endpoints()
      ..initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'search': _i2f0v2ey.SearchEndpoint()
        ..initialize(
          server,
          'search',
          null,
        ),
      'weather': _i8nd21di.WeatherEndpoint()
        ..initialize(
          server,
          'weather',
          null,
        ),
    };
    connectors['search'] = _is.EndpointConnector(
      name: 'search',
      endpoint: endpoints['search']!,
      methodConnectors: {
        'offered': _is.MethodConnector(
          name: 'offered',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['search'] as _i2f0v2ey.SearchEndpoint)
                  .offered(session),
        ),
        'places': _is.MethodConnector(
          name: 'places',
          params: {
            'query': _is.ParameterDescription(
              name: 'query',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'near': _is.ParameterDescription(
              name: 'near',
              type: _is.getType<_ihbhtl0q.PlacePoint?>(),
              nullable: true,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['search'] as _i2f0v2ey.SearchEndpoint).places(
                    session,
                    params['query'],
                    near: params['near'],
                    language: params['language'],
                  ),
        ),
        'nearby': _is.MethodConnector(
          name: 'nearby',
          params: {
            'at': _is.ParameterDescription(
              name: 'at',
              type: _is.getType<_ihbhtl0q.PlacePoint>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['search'] as _i2f0v2ey.SearchEndpoint).nearby(
                    session,
                    params['at'],
                    language: params['language'],
                  ),
        ),
      },
    );
    connectors['weather'] = _is.EndpointConnector(
      name: 'weather',
      endpoint: endpoints['weather']!,
      methodConnectors: {
        'offered': _is.MethodConnector(
          name: 'offered',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['weather'] as _i8nd21di.WeatherEndpoint)
                  .offered(session),
        ),
        'forecast': _is.MethodConnector(
          name: 'forecast',
          params: {
            'lat': _is.ParameterDescription(
              name: 'lat',
              type: _is.getType<double>(),
              nullable: false,
            ),
            'lon': _is.ParameterDescription(
              name: 'lon',
              type: _is.getType<double>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['weather'] as _i8nd21di.WeatherEndpoint).forecast(
                    session,
                    lat: params['lat'],
                    lon: params['lon'],
                  ),
        ),
      },
    );
  }

  @override
  _is.FutureCallDispatch? get futureCalls {
    return _inttl6t9.FutureCalls();
  }
}
