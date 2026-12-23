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
import 'dart:async' as _ida;

import 'package:halkyone_base_client/halkyone_base_client.dart' as _i4gzqx1y;
import 'package:halkyone_myrmex_client/src/protocol/search/nearby.dart'
    as _izra7fi2;
import 'package:halkyone_myrmex_client/src/protocol/search/place.dart'
    as _ierm80ck;
import 'package:halkyone_myrmex_client/src/protocol/search/place_point.dart'
    as _iwj7bhpp;
import 'package:halkyone_myrmex_client/src/protocol/weather/forecast_hour.dart'
    as _i92c6xh6;
import 'package:http/http.dart' as _i85jenna;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;
import 'package:serverpod_offline_sync_client/serverpod_offline_sync_client.dart'
    as _ipulbpi2;

import 'protocol.dart' as _il2as5qe;
import 'sync_tables.dart' as _ii3f3u05;

import 'package:halkyone_myrmex_client/migrations/migration_registry.dart';

/// Places found by the instance's Photon (ADR 0033, D32), for those signed
/// in: Photon has no sign-in of its own, so the server alone reaches it.
/// Neither the query nor the places are kept or logged, and a task's location
/// stays in its sealed payload. Refusals are `SearchRefused`.
/// {@category Endpoint}
class EndpointSearch extends _isc.EndpointRef {
  EndpointSearch(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'search';

  /// Whether the instance searches for places.
  _ida.Future<bool> offered() => caller.callServerEndpoint<bool>(
    'search',
    'offered',
    {},
  );

  /// The places [query] finds, nearest [near] first (the map's centre, or
  /// the person), named in [language] (`en`, `de`; else each its own name).
  /// Refused where the instance has no Photon or it fails, for a query of
  /// fewer than `PlaceSearch.minQuery` or more than `PlaceSearch.maxQuery`
  /// characters, and beyond `PlaceSearch.perMinute` searches a minute.
  _ida.Future<List<_ierm80ck.Place>> places(
    String query, {
    _iwj7bhpp.PlacePoint? near,
    String? language,
  }) => caller.callServerEndpoint<List<_ierm80ck.Place>>(
    'search',
    'places',
    {
      'query': query,
      'near': near,
      'language': language,
    },
  );

  /// What is around [at], a point on the map, named in [language]: the
  /// address that names a pin and the places to go to. Refused as [places]
  /// is, and counted among its searches; the point is neither kept nor
  /// logged.
  _ida.Future<_izra7fi2.Nearby> nearby(
    _iwj7bhpp.PlacePoint at, {
    String? language,
  }) => caller.callServerEndpoint<_izra7fi2.Nearby>(
    'search',
    'nearby',
    {
      'at': at,
      'language': language,
    },
  );
}

/// A place's forecast from Open-Meteo (ADR 0033, D40), for those signed in:
/// the server asks in their place, so Open-Meteo never sees their address.
/// Neither the place nor the forecast is kept or logged. Refusals are
/// `WeatherRefused`.
/// {@category Endpoint}
class EndpointWeather extends _isc.EndpointRef {
  EndpointWeather(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'weather';

  /// Whether the instance answers forecasts.
  _ida.Future<bool> offered() => caller.callServerEndpoint<bool>(
    'weather',
    'offered',
    {},
  );

  /// The hours of the next `Forecasts.days` days at [lat], [lon] (rounded to
  /// about a kilometre). Refused where the operator switched the weather
  /// off, for a place off the earth, beyond `Forecasts.perMinute` requests a
  /// minute, and where Open-Meteo doesn't answer.
  _ida.Future<List<_i92c6xh6.ForecastHour>> forecast({
    required double lat,
    required double lon,
  }) => caller.callServerEndpoint<List<_i92c6xh6.ForecastHour>>(
    'weather',
    'forecast',
    {
      'lat': lat,
      'lon': lon,
    },
  );
}

class Modules {
  Modules(Client client) : _client = client;

  final Client _client;

  late final _i4gzqx1y.Caller base = _i4gzqx1y.Caller(_client);

  late final _iaic.Caller serverpod_auth_idp = _iaic.Caller(_client);

  late final _ipulbpi2.Caller offline_sync = _ipulbpi2.Caller(_client);

  late final _iacc.Caller serverpod_auth_core = _iacc.Caller(_client);
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointSearch search = EndpointSearch(this);

  late final EndpointWeather weather = EndpointWeather(this);

  late final Modules modules = Modules(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'search': search,
    'weather': weather,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {
    'base': modules.base,
    'serverpod_auth_idp': modules.serverpod_auth_idp,
    'offline_sync': modules.offline_sync,
    'serverpod_auth_core': modules.serverpod_auth_core,
  };

  /// Creates a new client-side database session for the given path.
  ///
  /// The [path] is the file path to the SQLite database file. Since SQLite uses
  /// WAL mode, note that `[path]-shm` and `[path]-wal` files might also exist
  /// transiently for the database while the session is open.
  ///
  /// If [runMigrations] is true, pending migrations will be applied when
  /// opening the database. Be careful when setting this to false, as it might
  /// lead to inconsistencies between the models and the database.
  ///
  /// If [isDebugMode] is true, the database integrity will be verified after
  /// the migrations are applied to provide feedback of possible issues. On a
  /// Flutter application, this should be set to [kDebugMode].
  _ida.Future<_isd.ClientDatabaseSession> createSession(
    String path, {
    bool runMigrations = true,
    bool isDebugMode = false,
  }) async {
    return await _isd.ClientDatabaseSession.open(
      path,
      _il2as5qe.Protocol(),
      clientMigrations: MigrationRegistry.migrations,
      runMigrations: runMigrations,
      isDebugMode: isDebugMode,
    );
  }

  /// Creates a new client-side database session for the given path, wrapped
  /// with the `serverpod_offline_sync` engine for the tables declared with
  /// `database: sync`. See [createSession] for the [path], [runMigrations] and
  /// [isDebugMode] parameters.
  ///
  /// The [persistentUserId] is the user all local operations belong to. When
  /// omitted, the user must be passed through the transaction.
  _ida.Future<_ipulbpi2.OfflineSyncDatabaseSession> createSyncSession(
    String path, {
    bool runMigrations = true,
    bool isDebugMode = false,
    _isc.UuidValue? persistentUserId,
  }) async {
    final session = _ipulbpi2.OfflineSyncDatabaseSession.wraps(
      await createSession(
        path,
        runMigrations: runMigrations,
        isDebugMode: isDebugMode,
      ),
      syncTables: _ii3f3u05.syncTables,
      persistentUserId: persistentUserId,
    );
    await session.db.initialize();
    return session;
  }
}
