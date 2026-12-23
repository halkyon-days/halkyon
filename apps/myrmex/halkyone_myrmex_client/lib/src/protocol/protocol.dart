/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:halkyone_base_client/halkyone_base_client.dart' as _i4gzqx1y;
import 'package:halkyone_myrmex_client/src/protocol/search/place.dart'
    as _ierm80ck;
import 'package:halkyone_myrmex_client/src/protocol/weather/forecast_hour.dart'
    as _i92c6xh6;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;
import 'package:serverpod_offline_sync_client/serverpod_offline_sync_client.dart'
    as _ipulbpi2;

import 'attachment/attachment.dart' as _imhw6pbz;
import 'comment/task_comment.dart' as _i68ws957;
import 'filter/saved_filter.dart' as _i9q9fhid;
import 'label/label.dart' as _ivak08z4;
import 'own/own_setting.dart' as _imd0pwmx;
import 'privacy/content_key.dart' as _imed3x5d;
import 'project/project.dart' as _i9c44spp;
import 'project/section.dart' as _imadkvi9;
import 'search/nearby.dart' as _ispk4ita;
import 'search/place.dart' as _iadh29yw;
import 'search/place_point.dart' as _itf0ur2u;
import 'search/search_refused.dart' as _ihbxkwke;
import 'settings/myrmex_settings.dart' as _iu6dd61h;
import 'task/task.dart' as _ib4f8uyw;
import 'weather/forecast_hour.dart' as _i1l0g3o2;
import 'weather/weather_refused.dart' as _ieu1vbq0;
export 'attachment/attachment.dart';
export 'comment/task_comment.dart';
export 'filter/saved_filter.dart';
export 'label/label.dart';
export 'own/own_setting.dart';
export 'privacy/content_key.dart';
export 'project/project.dart';
export 'project/section.dart';
export 'search/nearby.dart';
export 'search/place.dart';
export 'search/place_point.dart';
export 'search/search_refused.dart';
export 'settings/myrmex_settings.dart';
export 'task/task.dart';
export 'weather/forecast_hour.dart';
export 'weather/weather_refused.dart';
export 'client.dart';
export 'sync_tables.dart';

class Protocol extends _isd.DatabaseSerializationManager
    implements _isd.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_imhw6pbz.Attachment>,
          _isc.getType<_i68ws957.TaskComment>,
          _isc.getType<_i9q9fhid.SavedFilter>,
          _isc.getType<_ivak08z4.Label>,
          _isc.getType<_imd0pwmx.OwnSetting>,
          _isc.getType<_imed3x5d.ContentKey>,
          _isc.getType<_i9c44spp.Project>,
          _isc.getType<_imadkvi9.Section>,
          _isc.getType<_ispk4ita.Nearby>,
          _isc.getType<_iadh29yw.Place>,
          _isc.getType<_itf0ur2u.PlacePoint>,
          _isc.getType<_ihbxkwke.SearchRefused>,
          _isc.getType<_iu6dd61h.MyrmexSettings>,
          _isc.getType<_ib4f8uyw.Task>,
          _isc.getType<_i1l0g3o2.ForecastHour>,
          _isc.getType<_ieu1vbq0.WeatherRefused>,
          _isc.getType<_imhw6pbz.Attachment?>,
          _isc.getType<_i68ws957.TaskComment?>,
          _isc.getType<_i9q9fhid.SavedFilter?>,
          _isc.getType<_ivak08z4.Label?>,
          _isc.getType<_imd0pwmx.OwnSetting?>,
          _isc.getType<_imed3x5d.ContentKey?>,
          _isc.getType<_i9c44spp.Project?>,
          _isc.getType<_imadkvi9.Section?>,
          _isc.getType<_ispk4ita.Nearby?>,
          _isc.getType<_iadh29yw.Place?>,
          _isc.getType<_itf0ur2u.PlacePoint?>,
          _isc.getType<_ihbxkwke.SearchRefused?>,
          _isc.getType<_iu6dd61h.MyrmexSettings?>,
          _isc.getType<_ib4f8uyw.Task?>,
          _isc.getType<_i1l0g3o2.ForecastHour?>,
          _isc.getType<_ieu1vbq0.WeatherRefused?>,
          _isc.getType<List<_iadh29yw.Place>>,
          _isc.getType<List<_ierm80ck.Place>>,
          _isc.getType<List<_i92c6xh6.ForecastHour>>,
        ],
        modules: const [
          _i4gzqx1y.Protocol.new,
          _iaic.Protocol.new,
          _ipulbpi2.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'Attachment',
          'TaskComment',
          'SavedFilter',
          'Label',
          'OwnSetting',
          'ContentKey',
          'Project',
          'Section',
          'Nearby',
          'Place',
          'PlacePoint',
          'SearchRefused',
          'MyrmexSettings',
          'Task',
          'ForecastHour',
          'WeatherRefused',
        ],
      );

  static List<_isd.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._i4gzqx1y.Protocol() is _isd.DatabaseSerializationManager
        ? (_i4gzqx1y.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
    ..._iaic.Protocol() is _isd.DatabaseSerializationManager
        ? (_iaic.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
    ..._ipulbpi2.Protocol() is _isd.DatabaseSerializationManager
        ? (_ipulbpi2.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
    ..._iacc.Protocol() is _isd.DatabaseSerializationManager
        ? (_iacc.Protocol() as _isd.DatabaseSerializationManager)
              .getOwnTableDefinitions()
        : [],
  ];

  static List<_isd.TableDefinition> get _ownTableDefinitions => [
    _isd.TableDefinition(
      name: 'attachment',
      dartName: 'Attachment',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'sha256',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'attachment_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'attachment_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isd.IndexDefinition(
          indexName: 'attachment_hash_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'sha256',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'content_key',
      dartName: 'ContentKey',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'dataKeyId',
          columnType: _isd.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isd.ColumnDefinition(
          name: 'sealedKey',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'content_key_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'content_key_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'label',
      dartName: 'Label',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'label_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'label_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'own_setting',
      dartName: 'OwnSetting',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'own_setting_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'own_setting_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'project',
      dartName: 'Project',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'project_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'project_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'saved_filter',
      dartName: 'SavedFilter',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'saved_filter_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'saved_filter_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'section',
      dartName: 'Section',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'section_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'section_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'task',
      dartName: 'Task',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'task_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'task_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'task_comment',
      dartName: 'TaskComment',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'task_comment_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'task_comment_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isd.TableDefinition(
      name: 'todo_settings',
      dartName: 'MyrmexSettings',
      schema: 'public',
      module: 'halkyone_myrmex',
      columns: [
        _isd.ColumnDefinition(
          name: 'id',
          columnType: _isd.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isd.ColumnDefinition(
          name: 'spaceId',
          columnType: _isd.ColumnType.bigint,
          isNullable: true,
          dartType: 'int?',
        ),
        _isd.ColumnDefinition(
          name: 'keyId',
          columnType: _isd.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isd.ColumnDefinition(
          name: 'payload',
          columnType: _isd.ColumnType.bytea,
          isNullable: false,
          dartType: 'dart:typed_data:ByteData',
        ),
        _isd.ColumnDefinition(
          name: 'nonce',
          columnType: _isd.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
      ],
      foreignKeys: [
        _isd.ForeignKeyDefinition(
          constraintName: 'todo_settings_fk_0',
          columns: ['spaceId'],
          referenceTable: 'offline_sync_spaces',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isd.ForeignKeyAction.noAction,
          onDelete: _isd.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isd.IndexDefinition(
          indexName: 'todo_settings_space_idx',
          tableSpace: null,
          elements: [
            _isd.IndexElementDefinition(
              type: _isd.IndexElementDefinitionType.column,
              definition: 'spaceId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _imhw6pbz.Attachment) {
      return _imhw6pbz.Attachment.fromJson(data) as T;
    }
    if (t == _i68ws957.TaskComment) {
      return _i68ws957.TaskComment.fromJson(data) as T;
    }
    if (t == _i9q9fhid.SavedFilter) {
      return _i9q9fhid.SavedFilter.fromJson(data) as T;
    }
    if (t == _ivak08z4.Label) {
      return _ivak08z4.Label.fromJson(data) as T;
    }
    if (t == _imd0pwmx.OwnSetting) {
      return _imd0pwmx.OwnSetting.fromJson(data) as T;
    }
    if (t == _imed3x5d.ContentKey) {
      return _imed3x5d.ContentKey.fromJson(data) as T;
    }
    if (t == _i9c44spp.Project) {
      return _i9c44spp.Project.fromJson(data) as T;
    }
    if (t == _imadkvi9.Section) {
      return _imadkvi9.Section.fromJson(data) as T;
    }
    if (t == _ispk4ita.Nearby) {
      return _ispk4ita.Nearby.fromJson(data) as T;
    }
    if (t == _iadh29yw.Place) {
      return _iadh29yw.Place.fromJson(data) as T;
    }
    if (t == _itf0ur2u.PlacePoint) {
      return _itf0ur2u.PlacePoint.fromJson(data) as T;
    }
    if (t == _ihbxkwke.SearchRefused) {
      return _ihbxkwke.SearchRefused.fromJson(data) as T;
    }
    if (t == _iu6dd61h.MyrmexSettings) {
      return _iu6dd61h.MyrmexSettings.fromJson(data) as T;
    }
    if (t == _ib4f8uyw.Task) {
      return _ib4f8uyw.Task.fromJson(data) as T;
    }
    if (t == _i1l0g3o2.ForecastHour) {
      return _i1l0g3o2.ForecastHour.fromJson(data) as T;
    }
    if (t == _ieu1vbq0.WeatherRefused) {
      return _ieu1vbq0.WeatherRefused.fromJson(data) as T;
    }
    if (t == _isc.getType<_imhw6pbz.Attachment?>()) {
      return (data != null ? _imhw6pbz.Attachment.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i68ws957.TaskComment?>()) {
      return (data != null ? _i68ws957.TaskComment.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9q9fhid.SavedFilter?>()) {
      return (data != null ? _i9q9fhid.SavedFilter.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ivak08z4.Label?>()) {
      return (data != null ? _ivak08z4.Label.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_imd0pwmx.OwnSetting?>()) {
      return (data != null ? _imd0pwmx.OwnSetting.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_imed3x5d.ContentKey?>()) {
      return (data != null ? _imed3x5d.ContentKey.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9c44spp.Project?>()) {
      return (data != null ? _i9c44spp.Project.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_imadkvi9.Section?>()) {
      return (data != null ? _imadkvi9.Section.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ispk4ita.Nearby?>()) {
      return (data != null ? _ispk4ita.Nearby.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iadh29yw.Place?>()) {
      return (data != null ? _iadh29yw.Place.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_itf0ur2u.PlacePoint?>()) {
      return (data != null ? _itf0ur2u.PlacePoint.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ihbxkwke.SearchRefused?>()) {
      return (data != null ? _ihbxkwke.SearchRefused.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iu6dd61h.MyrmexSettings?>()) {
      return (data != null ? _iu6dd61h.MyrmexSettings.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ib4f8uyw.Task?>()) {
      return (data != null ? _ib4f8uyw.Task.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i1l0g3o2.ForecastHour?>()) {
      return (data != null ? _i1l0g3o2.ForecastHour.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ieu1vbq0.WeatherRefused?>()) {
      return (data != null ? _ieu1vbq0.WeatherRefused.fromJson(data) : null)
          as T;
    }
    if (t == List<_iadh29yw.Place>) {
      return (data as List).map((e) => deserialize<_iadh29yw.Place>(e)).toList()
          as T;
    }
    if (t == List<_ierm80ck.Place>) {
      return (data as List).map((e) => deserialize<_ierm80ck.Place>(e)).toList()
          as T;
    }
    if (t == List<_i92c6xh6.ForecastHour>) {
      return (data as List)
              .map((e) => deserialize<_i92c6xh6.ForecastHour>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _imhw6pbz.Attachment => 'Attachment',
      _i68ws957.TaskComment => 'TaskComment',
      _i9q9fhid.SavedFilter => 'SavedFilter',
      _ivak08z4.Label => 'Label',
      _imd0pwmx.OwnSetting => 'OwnSetting',
      _imed3x5d.ContentKey => 'ContentKey',
      _i9c44spp.Project => 'Project',
      _imadkvi9.Section => 'Section',
      _ispk4ita.Nearby => 'Nearby',
      _iadh29yw.Place => 'Place',
      _itf0ur2u.PlacePoint => 'PlacePoint',
      _ihbxkwke.SearchRefused => 'SearchRefused',
      _iu6dd61h.MyrmexSettings => 'MyrmexSettings',
      _ib4f8uyw.Task => 'Task',
      _i1l0g3o2.ForecastHour => 'ForecastHour',
      _ieu1vbq0.WeatherRefused => 'WeatherRefused',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'halkyone_myrmex.',
        '',
      );
    }

    switch (data) {
      case _imhw6pbz.Attachment():
        return 'Attachment';
      case _i68ws957.TaskComment():
        return 'TaskComment';
      case _i9q9fhid.SavedFilter():
        return 'SavedFilter';
      case _ivak08z4.Label():
        return 'Label';
      case _imd0pwmx.OwnSetting():
        return 'OwnSetting';
      case _imed3x5d.ContentKey():
        return 'ContentKey';
      case _i9c44spp.Project():
        return 'Project';
      case _imadkvi9.Section():
        return 'Section';
      case _ispk4ita.Nearby():
        return 'Nearby';
      case _iadh29yw.Place():
        return 'Place';
      case _itf0ur2u.PlacePoint():
        return 'PlacePoint';
      case _ihbxkwke.SearchRefused():
        return 'SearchRefused';
      case _iu6dd61h.MyrmexSettings():
        return 'MyrmexSettings';
      case _ib4f8uyw.Task():
        return 'Task';
      case _i1l0g3o2.ForecastHour():
        return 'ForecastHour';
      case _ieu1vbq0.WeatherRefused():
        return 'WeatherRefused';
    }
    className = _i4gzqx1y.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'halkyone_base.$className';
    }
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _ipulbpi2.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_offline_sync.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'Attachment') {
      return deserialize<_imhw6pbz.Attachment>(data['data']);
    }
    if (dataClassName == 'TaskComment') {
      return deserialize<_i68ws957.TaskComment>(data['data']);
    }
    if (dataClassName == 'SavedFilter') {
      return deserialize<_i9q9fhid.SavedFilter>(data['data']);
    }
    if (dataClassName == 'Label') {
      return deserialize<_ivak08z4.Label>(data['data']);
    }
    if (dataClassName == 'OwnSetting') {
      return deserialize<_imd0pwmx.OwnSetting>(data['data']);
    }
    if (dataClassName == 'ContentKey') {
      return deserialize<_imed3x5d.ContentKey>(data['data']);
    }
    if (dataClassName == 'Project') {
      return deserialize<_i9c44spp.Project>(data['data']);
    }
    if (dataClassName == 'Section') {
      return deserialize<_imadkvi9.Section>(data['data']);
    }
    if (dataClassName == 'Nearby') {
      return deserialize<_ispk4ita.Nearby>(data['data']);
    }
    if (dataClassName == 'Place') {
      return deserialize<_iadh29yw.Place>(data['data']);
    }
    if (dataClassName == 'PlacePoint') {
      return deserialize<_itf0ur2u.PlacePoint>(data['data']);
    }
    if (dataClassName == 'SearchRefused') {
      return deserialize<_ihbxkwke.SearchRefused>(data['data']);
    }
    if (dataClassName == 'MyrmexSettings') {
      return deserialize<_iu6dd61h.MyrmexSettings>(data['data']);
    }
    if (dataClassName == 'Task') {
      return deserialize<_ib4f8uyw.Task>(data['data']);
    }
    if (dataClassName == 'ForecastHour') {
      return deserialize<_i1l0g3o2.ForecastHour>(data['data']);
    }
    if (dataClassName == 'WeatherRefused') {
      return deserialize<_ieu1vbq0.WeatherRefused>(data['data']);
    }
    if (dataClassName.startsWith('halkyone_base.')) {
      return _i4gzqx1y.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(14),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_offline_sync.')) {
      return _ipulbpi2.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(23),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _i4gzqx1y.Protocol().registerHostProtocol('halkyone_myrmex', this);
    _iaic.Protocol().registerHostProtocol('halkyone_myrmex', this);
    _ipulbpi2.Protocol().registerHostProtocol('halkyone_myrmex', this);
    _iacc.Protocol().registerHostProtocol('halkyone_myrmex', this);
  }

  @override
  _isd.Table? getTableForType(Type t) {
    {
      var protocol = _i4gzqx1y.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    {
      var protocol = _iaic.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    {
      var protocol = _ipulbpi2.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    {
      var protocol = _iacc.Protocol();
      var table = protocol is _isd.DatabaseSerializationManager
          ? (protocol as _isd.DatabaseSerializationManager).getTableForType(t)
          : null;
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _imhw6pbz.Attachment:
        return _imhw6pbz.Attachment.t;
      case _i68ws957.TaskComment:
        return _i68ws957.TaskComment.t;
      case _i9q9fhid.SavedFilter:
        return _i9q9fhid.SavedFilter.t;
      case _ivak08z4.Label:
        return _ivak08z4.Label.t;
      case _imd0pwmx.OwnSetting:
        return _imd0pwmx.OwnSetting.t;
      case _imed3x5d.ContentKey:
        return _imed3x5d.ContentKey.t;
      case _i9c44spp.Project:
        return _i9c44spp.Project.t;
      case _imadkvi9.Section:
        return _imadkvi9.Section.t;
      case _iu6dd61h.MyrmexSettings:
        return _iu6dd61h.MyrmexSettings.t;
      case _ib4f8uyw.Task:
        return _ib4f8uyw.Task.t;
    }
    return null;
  }

  @override
  List<_isd.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isd.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'halkyone_myrmex';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _i4gzqx1y.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _ipulbpi2.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
