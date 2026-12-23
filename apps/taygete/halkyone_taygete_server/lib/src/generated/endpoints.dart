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
import 'package:halkyone_taygete_server/src/generated/future_calls.dart'
    as _ilugg3fl;
import 'package:halkyone_taygete_server/src/generated/routing/route_point.dart'
    as _ioe1p1wo;
import 'package:halkyone_taygete_server/src/generated/routing/route_profile.dart'
    as _i13twurz;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart'
    as _izehhkf5;

import '../firmware/firmware_endpoint.dart' as _id2y0j3h;
import '../map/map_endpoint.dart' as _i35zr6r3;
import '../routing/routing_endpoint.dart' as _ivjydyye;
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
      'firmware': _id2y0j3h.FirmwareEndpoint()
        ..initialize(
          server,
          'firmware',
          null,
        ),
      'map': _i35zr6r3.MapEndpoint()
        ..initialize(
          server,
          'map',
          null,
        ),
      'routing': _ivjydyye.RoutingEndpoint()
        ..initialize(
          server,
          'routing',
          null,
        ),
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
    connectors['firmware'] = _is.EndpointConnector(
      name: 'firmware',
      endpoint: endpoints['firmware']!,
      methodConnectors: {
        'offered': _is.MethodConnector(
          name: 'offered',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['firmware'] as _id2y0j3h.FirmwareEndpoint)
                  .offered(session),
        ),
        'check': _is.MethodConnector(
          name: 'check',
          params: {
            'uuid': _is.ParameterDescription(
              name: 'uuid',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'firmwareVersion': _is.ParameterDescription(
              name: 'firmwareVersion',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'hardwareCode': _is.ParameterDescription(
              name: 'hardwareCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['firmware'] as _id2y0j3h.FirmwareEndpoint).check(
                    session,
                    params['uuid'],
                    params['firmwareVersion'],
                    params['hardwareCode'],
                  ),
        ),
        'download': _is.MethodConnector(
          name: 'download',
          params: {
            'hardwareCode': _is.ParameterDescription(
              name: 'hardwareCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'version': _is.ParameterDescription(
              name: 'version',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['firmware'] as _id2y0j3h.FirmwareEndpoint)
                  .download(
                    session,
                    params['hardwareCode'],
                    params['version'],
                  ),
        ),
      },
    );
    connectors['map'] = _is.EndpointConnector(
      name: 'map',
      endpoint: endpoints['map']!,
      methodConnectors: {
        'source': _is.MethodConnector(
          name: 'source',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['map'] as _i35zr6r3.MapEndpoint).source(session),
        ),
      },
    );
    connectors['routing'] = _is.EndpointConnector(
      name: 'routing',
      endpoint: endpoints['routing']!,
      methodConnectors: {
        'offered': _is.MethodConnector(
          name: 'offered',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['routing'] as _ivjydyye.RoutingEndpoint)
                  .offered(session),
        ),
        'plan': _is.MethodConnector(
          name: 'plan',
          params: {
            'waypoints': _is.ParameterDescription(
              name: 'waypoints',
              type: _is.getType<List<_ioe1p1wo.RoutePoint>>(),
              nullable: false,
            ),
            'profile': _is.ParameterDescription(
              name: 'profile',
              type: _is.getType<_i13twurz.RouteProfile>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['routing'] as _ivjydyye.RoutingEndpoint).plan(
                    session,
                    params['waypoints'],
                    params['profile'],
                  ),
        ),
      },
    );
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
              type: _is.getType<_ioe1p1wo.RoutePoint?>(),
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
        'hours': _is.MethodConnector(
          name: 'hours',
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
            'from': _is.ParameterDescription(
              name: 'from',
              type: _is.getType<DateTime>(),
              nullable: false,
            ),
            'to': _is.ParameterDescription(
              name: 'to',
              type: _is.getType<DateTime>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['weather'] as _i8nd21di.WeatherEndpoint).hours(
                    session,
                    lat: params['lat'],
                    lon: params['lon'],
                    from: params['from'],
                    to: params['to'],
                  ),
        ),
      },
    );
  }

  @override
  _is.FutureCallDispatch? get futureCalls {
    return _ilugg3fl.FutureCalls();
  }
}
