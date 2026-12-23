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
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;
import 'package:serverpod_offline_sync_client/serverpod_offline_sync_client.dart'
    as _ipulbpi2;

import 'journal/dream.dart' as _is2va3v7;
import 'library/lesson_done.dart' as _iji1zgj1;
import 'library/library_audio.dart' as _i7e5zeo1;
import 'library/library_catalogue.dart' as _iy25urx6;
import 'library/library_category.dart' as _i5arxw0y;
import 'library/library_course.dart' as _iq670z17;
import 'library/library_item.dart' as _i68e1vb3;
import 'library/library_lesson.dart' as _io7s64zq;
import 'privacy/content_key.dart' as _imed3x5d;
import 'settings/enhydra_settings.dart' as _ic3ba26i;
import 'sitting/sitting.dart' as _ic8w2fbu;
export 'journal/dream.dart';
export 'library/lesson_done.dart';
export 'library/library_audio.dart';
export 'library/library_catalogue.dart';
export 'library/library_category.dart';
export 'library/library_course.dart';
export 'library/library_item.dart';
export 'library/library_lesson.dart';
export 'privacy/content_key.dart';
export 'settings/enhydra_settings.dart';
export 'sitting/sitting.dart';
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
          _isc.getType<_is2va3v7.Dream>,
          _isc.getType<_iji1zgj1.LessonDone>,
          _isc.getType<_i7e5zeo1.LibraryAudio>,
          _isc.getType<_iy25urx6.LibraryCatalogue>,
          _isc.getType<_i5arxw0y.LibraryCategory>,
          _isc.getType<_iq670z17.LibraryCourse>,
          _isc.getType<_i68e1vb3.LibraryItem>,
          _isc.getType<_io7s64zq.LibraryLesson>,
          _isc.getType<_imed3x5d.ContentKey>,
          _isc.getType<_ic3ba26i.EnhydraSettings>,
          _isc.getType<_ic8w2fbu.Sitting>,
          _isc.getType<_is2va3v7.Dream?>,
          _isc.getType<_iji1zgj1.LessonDone?>,
          _isc.getType<_i7e5zeo1.LibraryAudio?>,
          _isc.getType<_iy25urx6.LibraryCatalogue?>,
          _isc.getType<_i5arxw0y.LibraryCategory?>,
          _isc.getType<_iq670z17.LibraryCourse?>,
          _isc.getType<_i68e1vb3.LibraryItem?>,
          _isc.getType<_io7s64zq.LibraryLesson?>,
          _isc.getType<_imed3x5d.ContentKey?>,
          _isc.getType<_ic3ba26i.EnhydraSettings?>,
          _isc.getType<_ic8w2fbu.Sitting?>,
          _isc.getType<List<_i68e1vb3.LibraryItem>>,
          _isc.getType<List<_iq670z17.LibraryCourse>>,
          _isc.getType<List<_i5arxw0y.LibraryCategory>>,
          _isc.getType<List<_io7s64zq.LibraryLesson>>,
          _isc.getType<List<_i7e5zeo1.LibraryAudio>>,
        ],
        modules: const [
          _i4gzqx1y.Protocol.new,
          _iaic.Protocol.new,
          _ipulbpi2.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'Dream',
          'LessonDone',
          'LibraryAudio',
          'LibraryCatalogue',
          'LibraryCategory',
          'LibraryCourse',
          'LibraryItem',
          'LibraryLesson',
          'ContentKey',
          'EnhydraSettings',
          'Sitting',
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
      name: 'content_key',
      dartName: 'ContentKey',
      schema: 'public',
      module: 'halkyone_enhydra',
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
      name: 'dream',
      dartName: 'Dream',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'dream_fk_0',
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
          indexName: 'dream_space_idx',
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
      name: 'lesson_done',
      dartName: 'LessonDone',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'lesson_done_fk_0',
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
          indexName: 'lesson_done_space_idx',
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
      name: 'meditate_settings',
      dartName: 'EnhydraSettings',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'meditate_settings_fk_0',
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
          indexName: 'meditate_settings_space_idx',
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
      name: 'sitting',
      dartName: 'Sitting',
      schema: 'public',
      module: 'halkyone_enhydra',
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
          constraintName: 'sitting_fk_0',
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
          indexName: 'sitting_space_idx',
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

    if (t == _is2va3v7.Dream) {
      return _is2va3v7.Dream.fromJson(data) as T;
    }
    if (t == _iji1zgj1.LessonDone) {
      return _iji1zgj1.LessonDone.fromJson(data) as T;
    }
    if (t == _i7e5zeo1.LibraryAudio) {
      return _i7e5zeo1.LibraryAudio.fromJson(data) as T;
    }
    if (t == _iy25urx6.LibraryCatalogue) {
      return _iy25urx6.LibraryCatalogue.fromJson(data) as T;
    }
    if (t == _i5arxw0y.LibraryCategory) {
      return _i5arxw0y.LibraryCategory.fromJson(data) as T;
    }
    if (t == _iq670z17.LibraryCourse) {
      return _iq670z17.LibraryCourse.fromJson(data) as T;
    }
    if (t == _i68e1vb3.LibraryItem) {
      return _i68e1vb3.LibraryItem.fromJson(data) as T;
    }
    if (t == _io7s64zq.LibraryLesson) {
      return _io7s64zq.LibraryLesson.fromJson(data) as T;
    }
    if (t == _imed3x5d.ContentKey) {
      return _imed3x5d.ContentKey.fromJson(data) as T;
    }
    if (t == _ic3ba26i.EnhydraSettings) {
      return _ic3ba26i.EnhydraSettings.fromJson(data) as T;
    }
    if (t == _ic8w2fbu.Sitting) {
      return _ic8w2fbu.Sitting.fromJson(data) as T;
    }
    if (t == _isc.getType<_is2va3v7.Dream?>()) {
      return (data != null ? _is2va3v7.Dream.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iji1zgj1.LessonDone?>()) {
      return (data != null ? _iji1zgj1.LessonDone.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i7e5zeo1.LibraryAudio?>()) {
      return (data != null ? _i7e5zeo1.LibraryAudio.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iy25urx6.LibraryCatalogue?>()) {
      return (data != null ? _iy25urx6.LibraryCatalogue.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i5arxw0y.LibraryCategory?>()) {
      return (data != null ? _i5arxw0y.LibraryCategory.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iq670z17.LibraryCourse?>()) {
      return (data != null ? _iq670z17.LibraryCourse.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_i68e1vb3.LibraryItem?>()) {
      return (data != null ? _i68e1vb3.LibraryItem.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_io7s64zq.LibraryLesson?>()) {
      return (data != null ? _io7s64zq.LibraryLesson.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_imed3x5d.ContentKey?>()) {
      return (data != null ? _imed3x5d.ContentKey.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_ic3ba26i.EnhydraSettings?>()) {
      return (data != null ? _ic3ba26i.EnhydraSettings.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ic8w2fbu.Sitting?>()) {
      return (data != null ? _ic8w2fbu.Sitting.fromJson(data) : null) as T;
    }
    if (t == List<_i68e1vb3.LibraryItem>) {
      return (data as List)
              .map((e) => deserialize<_i68e1vb3.LibraryItem>(e))
              .toList()
          as T;
    }
    if (t == List<_iq670z17.LibraryCourse>) {
      return (data as List)
              .map((e) => deserialize<_iq670z17.LibraryCourse>(e))
              .toList()
          as T;
    }
    if (t == List<_i5arxw0y.LibraryCategory>) {
      return (data as List)
              .map((e) => deserialize<_i5arxw0y.LibraryCategory>(e))
              .toList()
          as T;
    }
    if (t == List<_io7s64zq.LibraryLesson>) {
      return (data as List)
              .map((e) => deserialize<_io7s64zq.LibraryLesson>(e))
              .toList()
          as T;
    }
    if (t == List<_i7e5zeo1.LibraryAudio>) {
      return (data as List)
              .map((e) => deserialize<_i7e5zeo1.LibraryAudio>(e))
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
      _is2va3v7.Dream => 'Dream',
      _iji1zgj1.LessonDone => 'LessonDone',
      _i7e5zeo1.LibraryAudio => 'LibraryAudio',
      _iy25urx6.LibraryCatalogue => 'LibraryCatalogue',
      _i5arxw0y.LibraryCategory => 'LibraryCategory',
      _iq670z17.LibraryCourse => 'LibraryCourse',
      _i68e1vb3.LibraryItem => 'LibraryItem',
      _io7s64zq.LibraryLesson => 'LibraryLesson',
      _imed3x5d.ContentKey => 'ContentKey',
      _ic3ba26i.EnhydraSettings => 'EnhydraSettings',
      _ic8w2fbu.Sitting => 'Sitting',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'halkyone_enhydra.',
        '',
      );
    }

    switch (data) {
      case _is2va3v7.Dream():
        return 'Dream';
      case _iji1zgj1.LessonDone():
        return 'LessonDone';
      case _i7e5zeo1.LibraryAudio():
        return 'LibraryAudio';
      case _iy25urx6.LibraryCatalogue():
        return 'LibraryCatalogue';
      case _i5arxw0y.LibraryCategory():
        return 'LibraryCategory';
      case _iq670z17.LibraryCourse():
        return 'LibraryCourse';
      case _i68e1vb3.LibraryItem():
        return 'LibraryItem';
      case _io7s64zq.LibraryLesson():
        return 'LibraryLesson';
      case _imed3x5d.ContentKey():
        return 'ContentKey';
      case _ic3ba26i.EnhydraSettings():
        return 'EnhydraSettings';
      case _ic8w2fbu.Sitting():
        return 'Sitting';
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
    if (dataClassName == 'Dream') {
      return deserialize<_is2va3v7.Dream>(data['data']);
    }
    if (dataClassName == 'LessonDone') {
      return deserialize<_iji1zgj1.LessonDone>(data['data']);
    }
    if (dataClassName == 'LibraryAudio') {
      return deserialize<_i7e5zeo1.LibraryAudio>(data['data']);
    }
    if (dataClassName == 'LibraryCatalogue') {
      return deserialize<_iy25urx6.LibraryCatalogue>(data['data']);
    }
    if (dataClassName == 'LibraryCategory') {
      return deserialize<_i5arxw0y.LibraryCategory>(data['data']);
    }
    if (dataClassName == 'LibraryCourse') {
      return deserialize<_iq670z17.LibraryCourse>(data['data']);
    }
    if (dataClassName == 'LibraryItem') {
      return deserialize<_i68e1vb3.LibraryItem>(data['data']);
    }
    if (dataClassName == 'LibraryLesson') {
      return deserialize<_io7s64zq.LibraryLesson>(data['data']);
    }
    if (dataClassName == 'ContentKey') {
      return deserialize<_imed3x5d.ContentKey>(data['data']);
    }
    if (dataClassName == 'EnhydraSettings') {
      return deserialize<_ic3ba26i.EnhydraSettings>(data['data']);
    }
    if (dataClassName == 'Sitting') {
      return deserialize<_ic8w2fbu.Sitting>(data['data']);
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
    _i4gzqx1y.Protocol().registerHostProtocol('halkyone_enhydra', this);
    _iaic.Protocol().registerHostProtocol('halkyone_enhydra', this);
    _ipulbpi2.Protocol().registerHostProtocol('halkyone_enhydra', this);
    _iacc.Protocol().registerHostProtocol('halkyone_enhydra', this);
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
      case _is2va3v7.Dream:
        return _is2va3v7.Dream.t;
      case _iji1zgj1.LessonDone:
        return _iji1zgj1.LessonDone.t;
      case _imed3x5d.ContentKey:
        return _imed3x5d.ContentKey.t;
      case _ic3ba26i.EnhydraSettings:
        return _ic3ba26i.EnhydraSettings.t;
      case _ic8w2fbu.Sitting:
        return _ic8w2fbu.Sitting.t;
    }
    return null;
  }

  @override
  List<_isd.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isd.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'halkyone_enhydra';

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
