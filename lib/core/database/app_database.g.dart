// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $NetworksTable extends Networks with TableInfo<$NetworksTable, Network> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NetworksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE COLLATE NOCASE',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'networks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Network> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Network map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Network(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $NetworksTable createAlias(String alias) {
    return $NetworksTable(attachedDatabase, alias);
  }
}

class Network extends DataClass implements Insertable<Network> {
  final int id;
  final String name;
  final DateTime createdAt;
  const Network({
    required this.id,
    required this.name,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  NetworksCompanion toCompanion(bool nullToAbsent) {
    return NetworksCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory Network.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Network(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Network copyWith({int? id, String? name, DateTime? createdAt}) => Network(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
  );
  Network copyWithCompanion(NetworksCompanion data) {
    return Network(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Network(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Network &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class NetworksCompanion extends UpdateCompanion<Network> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  const NetworksCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  NetworksCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.createdAt = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Network> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  NetworksCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
  }) {
    return NetworksCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NetworksCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions with TableInfo<$SessionsTable, Session> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _networkIdMeta = const VerificationMeta(
    'networkId',
  );
  @override
  late final GeneratedColumn<int> networkId = GeneratedColumn<int>(
    'network_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES networks (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  @override
  late final GeneratedColumn<DateTime> startTime = GeneratedColumn<DateTime>(
    'start_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endTimeMeta = const VerificationMeta(
    'endTime',
  );
  @override
  late final GeneratedColumn<DateTime> endTime = GeneratedColumn<DateTime>(
    'end_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationSecondsMeta = const VerificationMeta(
    'durationSeconds',
  );
  @override
  late final GeneratedColumn<int> durationSeconds = GeneratedColumn<int>(
    'duration_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _downloadBytesMeta = const VerificationMeta(
    'downloadBytes',
  );
  @override
  late final GeneratedColumn<int> downloadBytes = GeneratedColumn<int>(
    'download_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uploadBytesMeta = const VerificationMeta(
    'uploadBytes',
  );
  @override
  late final GeneratedColumn<int> uploadBytes = GeneratedColumn<int>(
    'upload_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceUuidMeta = const VerificationMeta(
    'sourceUuid',
  );
  @override
  late final GeneratedColumn<String> sourceUuid = GeneratedColumn<String>(
    'source_uuid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _connectionPeriodIdMeta =
      const VerificationMeta('connectionPeriodId');
  @override
  late final GeneratedColumn<String> connectionPeriodId =
      GeneratedColumn<String>(
        'connection_period_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _recordTypeMeta = const VerificationMeta(
    'recordType',
  );
  @override
  late final GeneratedColumn<String> recordType = GeneratedColumn<String>(
    'record_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('measured'),
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasExactTimestampsMeta =
      const VerificationMeta('hasExactTimestamps');
  @override
  late final GeneratedColumn<bool> hasExactTimestamps = GeneratedColumn<bool>(
    'has_exact_timestamps',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_exact_timestamps" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    networkId,
    startTime,
    endTime,
    durationSeconds,
    downloadBytes,
    uploadBytes,
    totalBytes,
    sourceUuid,
    connectionPeriodId,
    recordType,
    notes,
    hasExactTimestamps,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Session> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('network_id')) {
      context.handle(
        _networkIdMeta,
        networkId.isAcceptableOrUnknown(data['network_id']!, _networkIdMeta),
      );
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_startTimeMeta);
    }
    if (data.containsKey('end_time')) {
      context.handle(
        _endTimeMeta,
        endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_endTimeMeta);
    }
    if (data.containsKey('duration_seconds')) {
      context.handle(
        _durationSecondsMeta,
        durationSeconds.isAcceptableOrUnknown(
          data['duration_seconds']!,
          _durationSecondsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_durationSecondsMeta);
    }
    if (data.containsKey('download_bytes')) {
      context.handle(
        _downloadBytesMeta,
        downloadBytes.isAcceptableOrUnknown(
          data['download_bytes']!,
          _downloadBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_downloadBytesMeta);
    }
    if (data.containsKey('upload_bytes')) {
      context.handle(
        _uploadBytesMeta,
        uploadBytes.isAcceptableOrUnknown(
          data['upload_bytes']!,
          _uploadBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_uploadBytesMeta);
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_totalBytesMeta);
    }
    if (data.containsKey('source_uuid')) {
      context.handle(
        _sourceUuidMeta,
        sourceUuid.isAcceptableOrUnknown(data['source_uuid']!, _sourceUuidMeta),
      );
    }
    if (data.containsKey('connection_period_id')) {
      context.handle(
        _connectionPeriodIdMeta,
        connectionPeriodId.isAcceptableOrUnknown(
          data['connection_period_id']!,
          _connectionPeriodIdMeta,
        ),
      );
    }
    if (data.containsKey('record_type')) {
      context.handle(
        _recordTypeMeta,
        recordType.isAcceptableOrUnknown(data['record_type']!, _recordTypeMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('has_exact_timestamps')) {
      context.handle(
        _hasExactTimestampsMeta,
        hasExactTimestamps.isAcceptableOrUnknown(
          data['has_exact_timestamps']!,
          _hasExactTimestampsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Session map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Session(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      networkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}network_id'],
      ),
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_time'],
      )!,
      endTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_time'],
      )!,
      durationSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_seconds'],
      )!,
      downloadBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}download_bytes'],
      )!,
      uploadBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}upload_bytes'],
      )!,
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      )!,
      sourceUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_uuid'],
      ),
      connectionPeriodId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}connection_period_id'],
      ),
      recordType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_type'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      hasExactTimestamps: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_exact_timestamps'],
      )!,
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class Session extends DataClass implements Insertable<Session> {
  final int id;
  final int? networkId;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final int downloadBytes;
  final int uploadBytes;
  final int totalBytes;

  /// UUID assigned by the native service. Used for idempotent import.
  /// Null for sessions created directly from Flutter (Phases 1–6).
  final String? sourceUuid;

  /// Identifier of the Wi-Fi connection period this segment belongs to.
  ///
  /// A connection period starts when the device joins a Wi-Fi network and ends
  /// when it disconnects or joins another one. One period can contain several
  /// segments (for example "unassigned before confirmation" and "assigned
  /// after confirmation"); grouping them makes it explicit that they describe
  /// the same physical connection. Null for rows imported before v4.
  final String? connectionPeriodId;

  /// Classification of the session record:
  /// - `measured`: automatically captured live by native monitoring
  /// - `recovered`: restored from an unexpected interruption (NFR-07)
  /// - `manual`: user-entered historical usage (MAN-04)
  final String recordType;

  /// Optional user notes for manual entries.
  final String? notes;

  /// True when the user supplied specific start and end timestamps.
  /// False for date-only manual entries (where internal startTime anchor is used).
  final bool hasExactTimestamps;
  const Session({
    required this.id,
    this.networkId,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.downloadBytes,
    required this.uploadBytes,
    required this.totalBytes,
    this.sourceUuid,
    this.connectionPeriodId,
    required this.recordType,
    this.notes,
    required this.hasExactTimestamps,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || networkId != null) {
      map['network_id'] = Variable<int>(networkId);
    }
    map['start_time'] = Variable<DateTime>(startTime);
    map['end_time'] = Variable<DateTime>(endTime);
    map['duration_seconds'] = Variable<int>(durationSeconds);
    map['download_bytes'] = Variable<int>(downloadBytes);
    map['upload_bytes'] = Variable<int>(uploadBytes);
    map['total_bytes'] = Variable<int>(totalBytes);
    if (!nullToAbsent || sourceUuid != null) {
      map['source_uuid'] = Variable<String>(sourceUuid);
    }
    if (!nullToAbsent || connectionPeriodId != null) {
      map['connection_period_id'] = Variable<String>(connectionPeriodId);
    }
    map['record_type'] = Variable<String>(recordType);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['has_exact_timestamps'] = Variable<bool>(hasExactTimestamps);
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      networkId: networkId == null && nullToAbsent
          ? const Value.absent()
          : Value(networkId),
      startTime: Value(startTime),
      endTime: Value(endTime),
      durationSeconds: Value(durationSeconds),
      downloadBytes: Value(downloadBytes),
      uploadBytes: Value(uploadBytes),
      totalBytes: Value(totalBytes),
      sourceUuid: sourceUuid == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceUuid),
      connectionPeriodId: connectionPeriodId == null && nullToAbsent
          ? const Value.absent()
          : Value(connectionPeriodId),
      recordType: Value(recordType),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      hasExactTimestamps: Value(hasExactTimestamps),
    );
  }

  factory Session.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<int>(json['id']),
      networkId: serializer.fromJson<int?>(json['networkId']),
      startTime: serializer.fromJson<DateTime>(json['startTime']),
      endTime: serializer.fromJson<DateTime>(json['endTime']),
      durationSeconds: serializer.fromJson<int>(json['durationSeconds']),
      downloadBytes: serializer.fromJson<int>(json['downloadBytes']),
      uploadBytes: serializer.fromJson<int>(json['uploadBytes']),
      totalBytes: serializer.fromJson<int>(json['totalBytes']),
      sourceUuid: serializer.fromJson<String?>(json['sourceUuid']),
      connectionPeriodId: serializer.fromJson<String?>(
        json['connectionPeriodId'],
      ),
      recordType: serializer.fromJson<String>(json['recordType']),
      notes: serializer.fromJson<String?>(json['notes']),
      hasExactTimestamps: serializer.fromJson<bool>(json['hasExactTimestamps']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'networkId': serializer.toJson<int?>(networkId),
      'startTime': serializer.toJson<DateTime>(startTime),
      'endTime': serializer.toJson<DateTime>(endTime),
      'durationSeconds': serializer.toJson<int>(durationSeconds),
      'downloadBytes': serializer.toJson<int>(downloadBytes),
      'uploadBytes': serializer.toJson<int>(uploadBytes),
      'totalBytes': serializer.toJson<int>(totalBytes),
      'sourceUuid': serializer.toJson<String?>(sourceUuid),
      'connectionPeriodId': serializer.toJson<String?>(connectionPeriodId),
      'recordType': serializer.toJson<String>(recordType),
      'notes': serializer.toJson<String?>(notes),
      'hasExactTimestamps': serializer.toJson<bool>(hasExactTimestamps),
    };
  }

  Session copyWith({
    int? id,
    Value<int?> networkId = const Value.absent(),
    DateTime? startTime,
    DateTime? endTime,
    int? durationSeconds,
    int? downloadBytes,
    int? uploadBytes,
    int? totalBytes,
    Value<String?> sourceUuid = const Value.absent(),
    Value<String?> connectionPeriodId = const Value.absent(),
    String? recordType,
    Value<String?> notes = const Value.absent(),
    bool? hasExactTimestamps,
  }) => Session(
    id: id ?? this.id,
    networkId: networkId.present ? networkId.value : this.networkId,
    startTime: startTime ?? this.startTime,
    endTime: endTime ?? this.endTime,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    downloadBytes: downloadBytes ?? this.downloadBytes,
    uploadBytes: uploadBytes ?? this.uploadBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    sourceUuid: sourceUuid.present ? sourceUuid.value : this.sourceUuid,
    connectionPeriodId: connectionPeriodId.present
        ? connectionPeriodId.value
        : this.connectionPeriodId,
    recordType: recordType ?? this.recordType,
    notes: notes.present ? notes.value : this.notes,
    hasExactTimestamps: hasExactTimestamps ?? this.hasExactTimestamps,
  );
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      networkId: data.networkId.present ? data.networkId.value : this.networkId,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      durationSeconds: data.durationSeconds.present
          ? data.durationSeconds.value
          : this.durationSeconds,
      downloadBytes: data.downloadBytes.present
          ? data.downloadBytes.value
          : this.downloadBytes,
      uploadBytes: data.uploadBytes.present
          ? data.uploadBytes.value
          : this.uploadBytes,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      sourceUuid: data.sourceUuid.present
          ? data.sourceUuid.value
          : this.sourceUuid,
      connectionPeriodId: data.connectionPeriodId.present
          ? data.connectionPeriodId.value
          : this.connectionPeriodId,
      recordType: data.recordType.present
          ? data.recordType.value
          : this.recordType,
      notes: data.notes.present ? data.notes.value : this.notes,
      hasExactTimestamps: data.hasExactTimestamps.present
          ? data.hasExactTimestamps.value
          : this.hasExactTimestamps,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('networkId: $networkId, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('downloadBytes: $downloadBytes, ')
          ..write('uploadBytes: $uploadBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('sourceUuid: $sourceUuid, ')
          ..write('connectionPeriodId: $connectionPeriodId, ')
          ..write('recordType: $recordType, ')
          ..write('notes: $notes, ')
          ..write('hasExactTimestamps: $hasExactTimestamps')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    networkId,
    startTime,
    endTime,
    durationSeconds,
    downloadBytes,
    uploadBytes,
    totalBytes,
    sourceUuid,
    connectionPeriodId,
    recordType,
    notes,
    hasExactTimestamps,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session &&
          other.id == this.id &&
          other.networkId == this.networkId &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.durationSeconds == this.durationSeconds &&
          other.downloadBytes == this.downloadBytes &&
          other.uploadBytes == this.uploadBytes &&
          other.totalBytes == this.totalBytes &&
          other.sourceUuid == this.sourceUuid &&
          other.connectionPeriodId == this.connectionPeriodId &&
          other.recordType == this.recordType &&
          other.notes == this.notes &&
          other.hasExactTimestamps == this.hasExactTimestamps);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<int> id;
  final Value<int?> networkId;
  final Value<DateTime> startTime;
  final Value<DateTime> endTime;
  final Value<int> durationSeconds;
  final Value<int> downloadBytes;
  final Value<int> uploadBytes;
  final Value<int> totalBytes;
  final Value<String?> sourceUuid;
  final Value<String?> connectionPeriodId;
  final Value<String> recordType;
  final Value<String?> notes;
  final Value<bool> hasExactTimestamps;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.networkId = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.durationSeconds = const Value.absent(),
    this.downloadBytes = const Value.absent(),
    this.uploadBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.sourceUuid = const Value.absent(),
    this.connectionPeriodId = const Value.absent(),
    this.recordType = const Value.absent(),
    this.notes = const Value.absent(),
    this.hasExactTimestamps = const Value.absent(),
  });
  SessionsCompanion.insert({
    this.id = const Value.absent(),
    this.networkId = const Value.absent(),
    required DateTime startTime,
    required DateTime endTime,
    required int durationSeconds,
    required int downloadBytes,
    required int uploadBytes,
    required int totalBytes,
    this.sourceUuid = const Value.absent(),
    this.connectionPeriodId = const Value.absent(),
    this.recordType = const Value.absent(),
    this.notes = const Value.absent(),
    this.hasExactTimestamps = const Value.absent(),
  }) : startTime = Value(startTime),
       endTime = Value(endTime),
       durationSeconds = Value(durationSeconds),
       downloadBytes = Value(downloadBytes),
       uploadBytes = Value(uploadBytes),
       totalBytes = Value(totalBytes);
  static Insertable<Session> custom({
    Expression<int>? id,
    Expression<int>? networkId,
    Expression<DateTime>? startTime,
    Expression<DateTime>? endTime,
    Expression<int>? durationSeconds,
    Expression<int>? downloadBytes,
    Expression<int>? uploadBytes,
    Expression<int>? totalBytes,
    Expression<String>? sourceUuid,
    Expression<String>? connectionPeriodId,
    Expression<String>? recordType,
    Expression<String>? notes,
    Expression<bool>? hasExactTimestamps,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (networkId != null) 'network_id': networkId,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (downloadBytes != null) 'download_bytes': downloadBytes,
      if (uploadBytes != null) 'upload_bytes': uploadBytes,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (sourceUuid != null) 'source_uuid': sourceUuid,
      if (connectionPeriodId != null)
        'connection_period_id': connectionPeriodId,
      if (recordType != null) 'record_type': recordType,
      if (notes != null) 'notes': notes,
      if (hasExactTimestamps != null)
        'has_exact_timestamps': hasExactTimestamps,
    });
  }

  SessionsCompanion copyWith({
    Value<int>? id,
    Value<int?>? networkId,
    Value<DateTime>? startTime,
    Value<DateTime>? endTime,
    Value<int>? durationSeconds,
    Value<int>? downloadBytes,
    Value<int>? uploadBytes,
    Value<int>? totalBytes,
    Value<String?>? sourceUuid,
    Value<String?>? connectionPeriodId,
    Value<String>? recordType,
    Value<String?>? notes,
    Value<bool>? hasExactTimestamps,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      networkId: networkId ?? this.networkId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      downloadBytes: downloadBytes ?? this.downloadBytes,
      uploadBytes: uploadBytes ?? this.uploadBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      sourceUuid: sourceUuid ?? this.sourceUuid,
      connectionPeriodId: connectionPeriodId ?? this.connectionPeriodId,
      recordType: recordType ?? this.recordType,
      notes: notes ?? this.notes,
      hasExactTimestamps: hasExactTimestamps ?? this.hasExactTimestamps,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (networkId.present) {
      map['network_id'] = Variable<int>(networkId.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<DateTime>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<DateTime>(endTime.value);
    }
    if (durationSeconds.present) {
      map['duration_seconds'] = Variable<int>(durationSeconds.value);
    }
    if (downloadBytes.present) {
      map['download_bytes'] = Variable<int>(downloadBytes.value);
    }
    if (uploadBytes.present) {
      map['upload_bytes'] = Variable<int>(uploadBytes.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
    }
    if (sourceUuid.present) {
      map['source_uuid'] = Variable<String>(sourceUuid.value);
    }
    if (connectionPeriodId.present) {
      map['connection_period_id'] = Variable<String>(connectionPeriodId.value);
    }
    if (recordType.present) {
      map['record_type'] = Variable<String>(recordType.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (hasExactTimestamps.present) {
      map['has_exact_timestamps'] = Variable<bool>(hasExactTimestamps.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('networkId: $networkId, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('downloadBytes: $downloadBytes, ')
          ..write('uploadBytes: $uploadBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('sourceUuid: $sourceUuid, ')
          ..write('connectionPeriodId: $connectionPeriodId, ')
          ..write('recordType: $recordType, ')
          ..write('notes: $notes, ')
          ..write('hasExactTimestamps: $hasExactTimestamps')
          ..write(')'))
        .toString();
  }
}

class $ReassignmentOpsTable extends ReassignmentOps
    with TableInfo<$ReassignmentOpsTable, ReassignmentOp> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReassignmentOpsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _targetNetworkIdMeta = const VerificationMeta(
    'targetNetworkId',
  );
  @override
  late final GeneratedColumn<int> targetNetworkId = GeneratedColumn<int>(
    'target_network_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES networks (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _undoneAtMeta = const VerificationMeta(
    'undoneAt',
  );
  @override
  late final GeneratedColumn<DateTime> undoneAt = GeneratedColumn<DateTime>(
    'undone_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    targetNetworkId,
    undoneAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reassignment_ops';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReassignmentOp> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('target_network_id')) {
      context.handle(
        _targetNetworkIdMeta,
        targetNetworkId.isAcceptableOrUnknown(
          data['target_network_id']!,
          _targetNetworkIdMeta,
        ),
      );
    }
    if (data.containsKey('undone_at')) {
      context.handle(
        _undoneAtMeta,
        undoneAt.isAcceptableOrUnknown(data['undone_at']!, _undoneAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReassignmentOp map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReassignmentOp(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      targetNetworkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_network_id'],
      ),
      undoneAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}undone_at'],
      ),
    );
  }

  @override
  $ReassignmentOpsTable createAlias(String alias) {
    return $ReassignmentOpsTable(attachedDatabase, alias);
  }
}

class ReassignmentOp extends DataClass implements Insertable<ReassignmentOp> {
  final int id;
  final DateTime createdAt;

  /// Network the sessions were moved to (null would mean Unassigned, which the
  /// UI never creates — Unassigned → Unassigned is a no-op).
  final int? targetNetworkId;

  /// Set when the operation was undone. Kept forever as local audit history.
  final DateTime? undoneAt;
  const ReassignmentOp({
    required this.id,
    required this.createdAt,
    this.targetNetworkId,
    this.undoneAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || targetNetworkId != null) {
      map['target_network_id'] = Variable<int>(targetNetworkId);
    }
    if (!nullToAbsent || undoneAt != null) {
      map['undone_at'] = Variable<DateTime>(undoneAt);
    }
    return map;
  }

  ReassignmentOpsCompanion toCompanion(bool nullToAbsent) {
    return ReassignmentOpsCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      targetNetworkId: targetNetworkId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetNetworkId),
      undoneAt: undoneAt == null && nullToAbsent
          ? const Value.absent()
          : Value(undoneAt),
    );
  }

  factory ReassignmentOp.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReassignmentOp(
      id: serializer.fromJson<int>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      targetNetworkId: serializer.fromJson<int?>(json['targetNetworkId']),
      undoneAt: serializer.fromJson<DateTime?>(json['undoneAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'targetNetworkId': serializer.toJson<int?>(targetNetworkId),
      'undoneAt': serializer.toJson<DateTime?>(undoneAt),
    };
  }

  ReassignmentOp copyWith({
    int? id,
    DateTime? createdAt,
    Value<int?> targetNetworkId = const Value.absent(),
    Value<DateTime?> undoneAt = const Value.absent(),
  }) => ReassignmentOp(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    targetNetworkId: targetNetworkId.present
        ? targetNetworkId.value
        : this.targetNetworkId,
    undoneAt: undoneAt.present ? undoneAt.value : this.undoneAt,
  );
  ReassignmentOp copyWithCompanion(ReassignmentOpsCompanion data) {
    return ReassignmentOp(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      targetNetworkId: data.targetNetworkId.present
          ? data.targetNetworkId.value
          : this.targetNetworkId,
      undoneAt: data.undoneAt.present ? data.undoneAt.value : this.undoneAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReassignmentOp(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('targetNetworkId: $targetNetworkId, ')
          ..write('undoneAt: $undoneAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, createdAt, targetNetworkId, undoneAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReassignmentOp &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.targetNetworkId == this.targetNetworkId &&
          other.undoneAt == this.undoneAt);
}

class ReassignmentOpsCompanion extends UpdateCompanion<ReassignmentOp> {
  final Value<int> id;
  final Value<DateTime> createdAt;
  final Value<int?> targetNetworkId;
  final Value<DateTime?> undoneAt;
  const ReassignmentOpsCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.targetNetworkId = const Value.absent(),
    this.undoneAt = const Value.absent(),
  });
  ReassignmentOpsCompanion.insert({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.targetNetworkId = const Value.absent(),
    this.undoneAt = const Value.absent(),
  });
  static Insertable<ReassignmentOp> custom({
    Expression<int>? id,
    Expression<DateTime>? createdAt,
    Expression<int>? targetNetworkId,
    Expression<DateTime>? undoneAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (targetNetworkId != null) 'target_network_id': targetNetworkId,
      if (undoneAt != null) 'undone_at': undoneAt,
    });
  }

  ReassignmentOpsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? createdAt,
    Value<int?>? targetNetworkId,
    Value<DateTime?>? undoneAt,
  }) {
    return ReassignmentOpsCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      targetNetworkId: targetNetworkId ?? this.targetNetworkId,
      undoneAt: undoneAt ?? this.undoneAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (targetNetworkId.present) {
      map['target_network_id'] = Variable<int>(targetNetworkId.value);
    }
    if (undoneAt.present) {
      map['undone_at'] = Variable<DateTime>(undoneAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReassignmentOpsCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('targetNetworkId: $targetNetworkId, ')
          ..write('undoneAt: $undoneAt')
          ..write(')'))
        .toString();
  }
}

class $ReassignmentItemsTable extends ReassignmentItems
    with TableInfo<$ReassignmentItemsTable, ReassignmentItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReassignmentItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<int> operationId = GeneratedColumn<int>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reassignment_ops (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _previousNetworkIdMeta = const VerificationMeta(
    'previousNetworkId',
  );
  @override
  late final GeneratedColumn<int> previousNetworkId = GeneratedColumn<int>(
    'previous_network_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newNetworkIdMeta = const VerificationMeta(
    'newNetworkId',
  );
  @override
  late final GeneratedColumn<int> newNetworkId = GeneratedColumn<int>(
    'new_network_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    operationId,
    sessionId,
    previousNetworkId,
    newNetworkId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reassignment_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReassignmentItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('previous_network_id')) {
      context.handle(
        _previousNetworkIdMeta,
        previousNetworkId.isAcceptableOrUnknown(
          data['previous_network_id']!,
          _previousNetworkIdMeta,
        ),
      );
    }
    if (data.containsKey('new_network_id')) {
      context.handle(
        _newNetworkIdMeta,
        newNetworkId.isAcceptableOrUnknown(
          data['new_network_id']!,
          _newNetworkIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReassignmentItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReassignmentItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}operation_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      )!,
      previousNetworkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}previous_network_id'],
      ),
      newNetworkId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}new_network_id'],
      ),
    );
  }

  @override
  $ReassignmentItemsTable createAlias(String alias) {
    return $ReassignmentItemsTable(attachedDatabase, alias);
  }
}

class ReassignmentItem extends DataClass
    implements Insertable<ReassignmentItem> {
  final int id;
  final int operationId;
  final int sessionId;
  final int? previousNetworkId;
  final int? newNetworkId;
  const ReassignmentItem({
    required this.id,
    required this.operationId,
    required this.sessionId,
    this.previousNetworkId,
    this.newNetworkId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['operation_id'] = Variable<int>(operationId);
    map['session_id'] = Variable<int>(sessionId);
    if (!nullToAbsent || previousNetworkId != null) {
      map['previous_network_id'] = Variable<int>(previousNetworkId);
    }
    if (!nullToAbsent || newNetworkId != null) {
      map['new_network_id'] = Variable<int>(newNetworkId);
    }
    return map;
  }

  ReassignmentItemsCompanion toCompanion(bool nullToAbsent) {
    return ReassignmentItemsCompanion(
      id: Value(id),
      operationId: Value(operationId),
      sessionId: Value(sessionId),
      previousNetworkId: previousNetworkId == null && nullToAbsent
          ? const Value.absent()
          : Value(previousNetworkId),
      newNetworkId: newNetworkId == null && nullToAbsent
          ? const Value.absent()
          : Value(newNetworkId),
    );
  }

  factory ReassignmentItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReassignmentItem(
      id: serializer.fromJson<int>(json['id']),
      operationId: serializer.fromJson<int>(json['operationId']),
      sessionId: serializer.fromJson<int>(json['sessionId']),
      previousNetworkId: serializer.fromJson<int?>(json['previousNetworkId']),
      newNetworkId: serializer.fromJson<int?>(json['newNetworkId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'operationId': serializer.toJson<int>(operationId),
      'sessionId': serializer.toJson<int>(sessionId),
      'previousNetworkId': serializer.toJson<int?>(previousNetworkId),
      'newNetworkId': serializer.toJson<int?>(newNetworkId),
    };
  }

  ReassignmentItem copyWith({
    int? id,
    int? operationId,
    int? sessionId,
    Value<int?> previousNetworkId = const Value.absent(),
    Value<int?> newNetworkId = const Value.absent(),
  }) => ReassignmentItem(
    id: id ?? this.id,
    operationId: operationId ?? this.operationId,
    sessionId: sessionId ?? this.sessionId,
    previousNetworkId: previousNetworkId.present
        ? previousNetworkId.value
        : this.previousNetworkId,
    newNetworkId: newNetworkId.present ? newNetworkId.value : this.newNetworkId,
  );
  ReassignmentItem copyWithCompanion(ReassignmentItemsCompanion data) {
    return ReassignmentItem(
      id: data.id.present ? data.id.value : this.id,
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      previousNetworkId: data.previousNetworkId.present
          ? data.previousNetworkId.value
          : this.previousNetworkId,
      newNetworkId: data.newNetworkId.present
          ? data.newNetworkId.value
          : this.newNetworkId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReassignmentItem(')
          ..write('id: $id, ')
          ..write('operationId: $operationId, ')
          ..write('sessionId: $sessionId, ')
          ..write('previousNetworkId: $previousNetworkId, ')
          ..write('newNetworkId: $newNetworkId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, operationId, sessionId, previousNetworkId, newNetworkId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReassignmentItem &&
          other.id == this.id &&
          other.operationId == this.operationId &&
          other.sessionId == this.sessionId &&
          other.previousNetworkId == this.previousNetworkId &&
          other.newNetworkId == this.newNetworkId);
}

class ReassignmentItemsCompanion extends UpdateCompanion<ReassignmentItem> {
  final Value<int> id;
  final Value<int> operationId;
  final Value<int> sessionId;
  final Value<int?> previousNetworkId;
  final Value<int?> newNetworkId;
  const ReassignmentItemsCompanion({
    this.id = const Value.absent(),
    this.operationId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.previousNetworkId = const Value.absent(),
    this.newNetworkId = const Value.absent(),
  });
  ReassignmentItemsCompanion.insert({
    this.id = const Value.absent(),
    required int operationId,
    required int sessionId,
    this.previousNetworkId = const Value.absent(),
    this.newNetworkId = const Value.absent(),
  }) : operationId = Value(operationId),
       sessionId = Value(sessionId);
  static Insertable<ReassignmentItem> custom({
    Expression<int>? id,
    Expression<int>? operationId,
    Expression<int>? sessionId,
    Expression<int>? previousNetworkId,
    Expression<int>? newNetworkId,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (operationId != null) 'operation_id': operationId,
      if (sessionId != null) 'session_id': sessionId,
      if (previousNetworkId != null) 'previous_network_id': previousNetworkId,
      if (newNetworkId != null) 'new_network_id': newNetworkId,
    });
  }

  ReassignmentItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? operationId,
    Value<int>? sessionId,
    Value<int?>? previousNetworkId,
    Value<int?>? newNetworkId,
  }) {
    return ReassignmentItemsCompanion(
      id: id ?? this.id,
      operationId: operationId ?? this.operationId,
      sessionId: sessionId ?? this.sessionId,
      previousNetworkId: previousNetworkId ?? this.previousNetworkId,
      newNetworkId: newNetworkId ?? this.newNetworkId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<int>(operationId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (previousNetworkId.present) {
      map['previous_network_id'] = Variable<int>(previousNetworkId.value);
    }
    if (newNetworkId.present) {
      map['new_network_id'] = Variable<int>(newNetworkId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReassignmentItemsCompanion(')
          ..write('id: $id, ')
          ..write('operationId: $operationId, ')
          ..write('sessionId: $sessionId, ')
          ..write('previousNetworkId: $previousNetworkId, ')
          ..write('newNetworkId: $newNetworkId')
          ..write(')'))
        .toString();
  }
}

class $DailyAlertSettingsTable extends DailyAlertSettings
    with TableInfo<$DailyAlertSettingsTable, DailyAlertSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyAlertSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alertsEnabledMeta = const VerificationMeta(
    'alertsEnabled',
  );
  @override
  late final GeneratedColumn<bool> alertsEnabled = GeneratedColumn<bool>(
    'alerts_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("alerts_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _dailyLimitBytesMeta = const VerificationMeta(
    'dailyLimitBytes',
  );
  @override
  late final GeneratedColumn<int> dailyLimitBytes = GeneratedColumn<int>(
    'daily_limit_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thresholdsJsonMeta = const VerificationMeta(
    'thresholdsJson',
  );
  @override
  late final GeneratedColumn<String> thresholdsJson = GeneratedColumn<String>(
    'thresholds_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[50,80,100]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    alertsEnabled,
    dailyLimitBytes,
    thresholdsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_alert_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyAlertSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('alerts_enabled')) {
      context.handle(
        _alertsEnabledMeta,
        alertsEnabled.isAcceptableOrUnknown(
          data['alerts_enabled']!,
          _alertsEnabledMeta,
        ),
      );
    }
    if (data.containsKey('daily_limit_bytes')) {
      context.handle(
        _dailyLimitBytesMeta,
        dailyLimitBytes.isAcceptableOrUnknown(
          data['daily_limit_bytes']!,
          _dailyLimitBytesMeta,
        ),
      );
    }
    if (data.containsKey('thresholds_json')) {
      context.handle(
        _thresholdsJsonMeta,
        thresholdsJson.isAcceptableOrUnknown(
          data['thresholds_json']!,
          _thresholdsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DailyAlertSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyAlertSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      alertsEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}alerts_enabled'],
      )!,
      dailyLimitBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_limit_bytes'],
      ),
      thresholdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thresholds_json'],
      )!,
    );
  }

  @override
  $DailyAlertSettingsTable createAlias(String alias) {
    return $DailyAlertSettingsTable(attachedDatabase, alias);
  }
}

class DailyAlertSetting extends DataClass
    implements Insertable<DailyAlertSetting> {
  final int id;
  final bool alertsEnabled;
  final int? dailyLimitBytes;
  final String thresholdsJson;
  const DailyAlertSetting({
    required this.id,
    required this.alertsEnabled,
    this.dailyLimitBytes,
    required this.thresholdsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['alerts_enabled'] = Variable<bool>(alertsEnabled);
    if (!nullToAbsent || dailyLimitBytes != null) {
      map['daily_limit_bytes'] = Variable<int>(dailyLimitBytes);
    }
    map['thresholds_json'] = Variable<String>(thresholdsJson);
    return map;
  }

  DailyAlertSettingsCompanion toCompanion(bool nullToAbsent) {
    return DailyAlertSettingsCompanion(
      id: Value(id),
      alertsEnabled: Value(alertsEnabled),
      dailyLimitBytes: dailyLimitBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyLimitBytes),
      thresholdsJson: Value(thresholdsJson),
    );
  }

  factory DailyAlertSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyAlertSetting(
      id: serializer.fromJson<int>(json['id']),
      alertsEnabled: serializer.fromJson<bool>(json['alertsEnabled']),
      dailyLimitBytes: serializer.fromJson<int?>(json['dailyLimitBytes']),
      thresholdsJson: serializer.fromJson<String>(json['thresholdsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'alertsEnabled': serializer.toJson<bool>(alertsEnabled),
      'dailyLimitBytes': serializer.toJson<int?>(dailyLimitBytes),
      'thresholdsJson': serializer.toJson<String>(thresholdsJson),
    };
  }

  DailyAlertSetting copyWith({
    int? id,
    bool? alertsEnabled,
    Value<int?> dailyLimitBytes = const Value.absent(),
    String? thresholdsJson,
  }) => DailyAlertSetting(
    id: id ?? this.id,
    alertsEnabled: alertsEnabled ?? this.alertsEnabled,
    dailyLimitBytes: dailyLimitBytes.present
        ? dailyLimitBytes.value
        : this.dailyLimitBytes,
    thresholdsJson: thresholdsJson ?? this.thresholdsJson,
  );
  DailyAlertSetting copyWithCompanion(DailyAlertSettingsCompanion data) {
    return DailyAlertSetting(
      id: data.id.present ? data.id.value : this.id,
      alertsEnabled: data.alertsEnabled.present
          ? data.alertsEnabled.value
          : this.alertsEnabled,
      dailyLimitBytes: data.dailyLimitBytes.present
          ? data.dailyLimitBytes.value
          : this.dailyLimitBytes,
      thresholdsJson: data.thresholdsJson.present
          ? data.thresholdsJson.value
          : this.thresholdsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyAlertSetting(')
          ..write('id: $id, ')
          ..write('alertsEnabled: $alertsEnabled, ')
          ..write('dailyLimitBytes: $dailyLimitBytes, ')
          ..write('thresholdsJson: $thresholdsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, alertsEnabled, dailyLimitBytes, thresholdsJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyAlertSetting &&
          other.id == this.id &&
          other.alertsEnabled == this.alertsEnabled &&
          other.dailyLimitBytes == this.dailyLimitBytes &&
          other.thresholdsJson == this.thresholdsJson);
}

class DailyAlertSettingsCompanion extends UpdateCompanion<DailyAlertSetting> {
  final Value<int> id;
  final Value<bool> alertsEnabled;
  final Value<int?> dailyLimitBytes;
  final Value<String> thresholdsJson;
  const DailyAlertSettingsCompanion({
    this.id = const Value.absent(),
    this.alertsEnabled = const Value.absent(),
    this.dailyLimitBytes = const Value.absent(),
    this.thresholdsJson = const Value.absent(),
  });
  DailyAlertSettingsCompanion.insert({
    required int id,
    this.alertsEnabled = const Value.absent(),
    this.dailyLimitBytes = const Value.absent(),
    this.thresholdsJson = const Value.absent(),
  }) : id = Value(id);
  static Insertable<DailyAlertSetting> custom({
    Expression<int>? id,
    Expression<bool>? alertsEnabled,
    Expression<int>? dailyLimitBytes,
    Expression<String>? thresholdsJson,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (alertsEnabled != null) 'alerts_enabled': alertsEnabled,
      if (dailyLimitBytes != null) 'daily_limit_bytes': dailyLimitBytes,
      if (thresholdsJson != null) 'thresholds_json': thresholdsJson,
    });
  }

  DailyAlertSettingsCompanion copyWith({
    Value<int>? id,
    Value<bool>? alertsEnabled,
    Value<int?>? dailyLimitBytes,
    Value<String>? thresholdsJson,
  }) {
    return DailyAlertSettingsCompanion(
      id: id ?? this.id,
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      dailyLimitBytes: dailyLimitBytes ?? this.dailyLimitBytes,
      thresholdsJson: thresholdsJson ?? this.thresholdsJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (alertsEnabled.present) {
      map['alerts_enabled'] = Variable<bool>(alertsEnabled.value);
    }
    if (dailyLimitBytes.present) {
      map['daily_limit_bytes'] = Variable<int>(dailyLimitBytes.value);
    }
    if (thresholdsJson.present) {
      map['thresholds_json'] = Variable<String>(thresholdsJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyAlertSettingsCompanion(')
          ..write('id: $id, ')
          ..write('alertsEnabled: $alertsEnabled, ')
          ..write('dailyLimitBytes: $dailyLimitBytes, ')
          ..write('thresholdsJson: $thresholdsJson')
          ..write(')'))
        .toString();
  }
}

class $DailyAlertDeliveriesTable extends DailyAlertDeliveries
    with TableInfo<$DailyAlertDeliveriesTable, DailyAlertDelivery> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailyAlertDeliveriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _reportingDayMeta = const VerificationMeta(
    'reportingDay',
  );
  @override
  late final GeneratedColumn<String> reportingDay = GeneratedColumn<String>(
    'reporting_day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thresholdPercentMeta = const VerificationMeta(
    'thresholdPercent',
  );
  @override
  late final GeneratedColumn<int> thresholdPercent = GeneratedColumn<int>(
    'threshold_percent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notificationIdMeta = const VerificationMeta(
    'notificationId',
  );
  @override
  late final GeneratedColumn<int> notificationId = GeneratedColumn<int>(
    'notification_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deliveredAtMeta = const VerificationMeta(
    'deliveredAt',
  );
  @override
  late final GeneratedColumn<DateTime> deliveredAt = GeneratedColumn<DateTime>(
    'delivered_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    reportingDay,
    thresholdPercent,
    notificationId,
    deliveredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_alert_deliveries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailyAlertDelivery> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('reporting_day')) {
      context.handle(
        _reportingDayMeta,
        reportingDay.isAcceptableOrUnknown(
          data['reporting_day']!,
          _reportingDayMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reportingDayMeta);
    }
    if (data.containsKey('threshold_percent')) {
      context.handle(
        _thresholdPercentMeta,
        thresholdPercent.isAcceptableOrUnknown(
          data['threshold_percent']!,
          _thresholdPercentMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_thresholdPercentMeta);
    }
    if (data.containsKey('notification_id')) {
      context.handle(
        _notificationIdMeta,
        notificationId.isAcceptableOrUnknown(
          data['notification_id']!,
          _notificationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notificationIdMeta);
    }
    if (data.containsKey('delivered_at')) {
      context.handle(
        _deliveredAtMeta,
        deliveredAt.isAcceptableOrUnknown(
          data['delivered_at']!,
          _deliveredAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_deliveredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {reportingDay, thresholdPercent};
  @override
  DailyAlertDelivery map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailyAlertDelivery(
      reportingDay: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reporting_day'],
      )!,
      thresholdPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}threshold_percent'],
      )!,
      notificationId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notification_id'],
      )!,
      deliveredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}delivered_at'],
      )!,
    );
  }

  @override
  $DailyAlertDeliveriesTable createAlias(String alias) {
    return $DailyAlertDeliveriesTable(attachedDatabase, alias);
  }
}

class DailyAlertDelivery extends DataClass
    implements Insertable<DailyAlertDelivery> {
  final String reportingDay;
  final int thresholdPercent;
  final int notificationId;
  final DateTime deliveredAt;
  const DailyAlertDelivery({
    required this.reportingDay,
    required this.thresholdPercent,
    required this.notificationId,
    required this.deliveredAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['reporting_day'] = Variable<String>(reportingDay);
    map['threshold_percent'] = Variable<int>(thresholdPercent);
    map['notification_id'] = Variable<int>(notificationId);
    map['delivered_at'] = Variable<DateTime>(deliveredAt);
    return map;
  }

  DailyAlertDeliveriesCompanion toCompanion(bool nullToAbsent) {
    return DailyAlertDeliveriesCompanion(
      reportingDay: Value(reportingDay),
      thresholdPercent: Value(thresholdPercent),
      notificationId: Value(notificationId),
      deliveredAt: Value(deliveredAt),
    );
  }

  factory DailyAlertDelivery.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailyAlertDelivery(
      reportingDay: serializer.fromJson<String>(json['reportingDay']),
      thresholdPercent: serializer.fromJson<int>(json['thresholdPercent']),
      notificationId: serializer.fromJson<int>(json['notificationId']),
      deliveredAt: serializer.fromJson<DateTime>(json['deliveredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'reportingDay': serializer.toJson<String>(reportingDay),
      'thresholdPercent': serializer.toJson<int>(thresholdPercent),
      'notificationId': serializer.toJson<int>(notificationId),
      'deliveredAt': serializer.toJson<DateTime>(deliveredAt),
    };
  }

  DailyAlertDelivery copyWith({
    String? reportingDay,
    int? thresholdPercent,
    int? notificationId,
    DateTime? deliveredAt,
  }) => DailyAlertDelivery(
    reportingDay: reportingDay ?? this.reportingDay,
    thresholdPercent: thresholdPercent ?? this.thresholdPercent,
    notificationId: notificationId ?? this.notificationId,
    deliveredAt: deliveredAt ?? this.deliveredAt,
  );
  DailyAlertDelivery copyWithCompanion(DailyAlertDeliveriesCompanion data) {
    return DailyAlertDelivery(
      reportingDay: data.reportingDay.present
          ? data.reportingDay.value
          : this.reportingDay,
      thresholdPercent: data.thresholdPercent.present
          ? data.thresholdPercent.value
          : this.thresholdPercent,
      notificationId: data.notificationId.present
          ? data.notificationId.value
          : this.notificationId,
      deliveredAt: data.deliveredAt.present
          ? data.deliveredAt.value
          : this.deliveredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailyAlertDelivery(')
          ..write('reportingDay: $reportingDay, ')
          ..write('thresholdPercent: $thresholdPercent, ')
          ..write('notificationId: $notificationId, ')
          ..write('deliveredAt: $deliveredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(reportingDay, thresholdPercent, notificationId, deliveredAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailyAlertDelivery &&
          other.reportingDay == this.reportingDay &&
          other.thresholdPercent == this.thresholdPercent &&
          other.notificationId == this.notificationId &&
          other.deliveredAt == this.deliveredAt);
}

class DailyAlertDeliveriesCompanion
    extends UpdateCompanion<DailyAlertDelivery> {
  final Value<String> reportingDay;
  final Value<int> thresholdPercent;
  final Value<int> notificationId;
  final Value<DateTime> deliveredAt;
  const DailyAlertDeliveriesCompanion({
    this.reportingDay = const Value.absent(),
    this.thresholdPercent = const Value.absent(),
    this.notificationId = const Value.absent(),
    this.deliveredAt = const Value.absent(),
  });
  DailyAlertDeliveriesCompanion.insert({
    required String reportingDay,
    required int thresholdPercent,
    required int notificationId,
    required DateTime deliveredAt,
  }) : reportingDay = Value(reportingDay),
       thresholdPercent = Value(thresholdPercent),
       notificationId = Value(notificationId),
       deliveredAt = Value(deliveredAt);
  static Insertable<DailyAlertDelivery> custom({
    Expression<String>? reportingDay,
    Expression<int>? thresholdPercent,
    Expression<int>? notificationId,
    Expression<DateTime>? deliveredAt,
  }) {
    return RawValuesInsertable({
      if (reportingDay != null) 'reporting_day': reportingDay,
      if (thresholdPercent != null) 'threshold_percent': thresholdPercent,
      if (notificationId != null) 'notification_id': notificationId,
      if (deliveredAt != null) 'delivered_at': deliveredAt,
    });
  }

  DailyAlertDeliveriesCompanion copyWith({
    Value<String>? reportingDay,
    Value<int>? thresholdPercent,
    Value<int>? notificationId,
    Value<DateTime>? deliveredAt,
  }) {
    return DailyAlertDeliveriesCompanion(
      reportingDay: reportingDay ?? this.reportingDay,
      thresholdPercent: thresholdPercent ?? this.thresholdPercent,
      notificationId: notificationId ?? this.notificationId,
      deliveredAt: deliveredAt ?? this.deliveredAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (reportingDay.present) {
      map['reporting_day'] = Variable<String>(reportingDay.value);
    }
    if (thresholdPercent.present) {
      map['threshold_percent'] = Variable<int>(thresholdPercent.value);
    }
    if (notificationId.present) {
      map['notification_id'] = Variable<int>(notificationId.value);
    }
    if (deliveredAt.present) {
      map['delivered_at'] = Variable<DateTime>(deliveredAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailyAlertDeliveriesCompanion(')
          ..write('reportingDay: $reportingDay, ')
          ..write('thresholdPercent: $thresholdPercent, ')
          ..write('notificationId: $notificationId, ')
          ..write('deliveredAt: $deliveredAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $NetworksTable networks = $NetworksTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $ReassignmentOpsTable reassignmentOps = $ReassignmentOpsTable(
    this,
  );
  late final $ReassignmentItemsTable reassignmentItems =
      $ReassignmentItemsTable(this);
  late final $DailyAlertSettingsTable dailyAlertSettings =
      $DailyAlertSettingsTable(this);
  late final $DailyAlertDeliveriesTable dailyAlertDeliveries =
      $DailyAlertDeliveriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    networks,
    sessions,
    reassignmentOps,
    reassignmentItems,
    dailyAlertSettings,
    dailyAlertDeliveries,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'networks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'networks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reassignment_ops', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reassignment_ops',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reassignment_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reassignment_items', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$NetworksTableCreateCompanionBuilder =
    NetworksCompanion Function({
      Value<int> id,
      required String name,
      Value<DateTime> createdAt,
    });
typedef $$NetworksTableUpdateCompanionBuilder =
    NetworksCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<DateTime> createdAt,
    });

final class $$NetworksTableReferences
    extends BaseReferences<_$AppDatabase, $NetworksTable, Network> {
  $$NetworksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SessionsTable, List<Session>> _sessionsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sessions,
    aliasName: 'networks__id__sessions__network_id',
  );

  $$SessionsTableProcessedTableManager get sessionsRefs {
    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.networkId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ReassignmentOpsTable, List<ReassignmentOp>>
  _reassignmentOpsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reassignmentOps,
    aliasName: 'networks__id__reassignment_ops__target_network_id',
  );

  $$ReassignmentOpsTableProcessedTableManager get reassignmentOpsRefs {
    final manager = $$ReassignmentOpsTableTableManager(
      $_db,
      $_db.reassignmentOps,
    ).filter((f) => f.targetNetworkId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _reassignmentOpsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$NetworksTableFilterComposer
    extends Composer<_$AppDatabase, $NetworksTable> {
  $$NetworksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sessionsRefs(
    Expression<bool> Function($$SessionsTableFilterComposer f) f,
  ) {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.networkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> reassignmentOpsRefs(
    Expression<bool> Function($$ReassignmentOpsTableFilterComposer f) f,
  ) {
    final $$ReassignmentOpsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reassignmentOps,
      getReferencedColumn: (t) => t.targetNetworkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReassignmentOpsTableFilterComposer(
            $db: $db,
            $table: $db.reassignmentOps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$NetworksTableOrderingComposer
    extends Composer<_$AppDatabase, $NetworksTable> {
  $$NetworksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$NetworksTableAnnotationComposer
    extends Composer<_$AppDatabase, $NetworksTable> {
  $$NetworksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> sessionsRefs<T extends Object>(
    Expression<T> Function($$SessionsTableAnnotationComposer a) f,
  ) {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.networkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> reassignmentOpsRefs<T extends Object>(
    Expression<T> Function($$ReassignmentOpsTableAnnotationComposer a) f,
  ) {
    final $$ReassignmentOpsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reassignmentOps,
      getReferencedColumn: (t) => t.targetNetworkId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReassignmentOpsTableAnnotationComposer(
            $db: $db,
            $table: $db.reassignmentOps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$NetworksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NetworksTable,
          Network,
          $$NetworksTableFilterComposer,
          $$NetworksTableOrderingComposer,
          $$NetworksTableAnnotationComposer,
          $$NetworksTableCreateCompanionBuilder,
          $$NetworksTableUpdateCompanionBuilder,
          (Network, $$NetworksTableReferences),
          Network,
          PrefetchHooks Function({bool sessionsRefs, bool reassignmentOpsRefs})
        > {
  $$NetworksTableTableManager(_$AppDatabase db, $NetworksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$NetworksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$NetworksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$NetworksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => NetworksCompanion(id: id, name: name, createdAt: createdAt),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<DateTime> createdAt = const Value.absent(),
              }) => NetworksCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$NetworksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({sessionsRefs = false, reassignmentOpsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionsRefs) db.sessions,
                    if (reassignmentOpsRefs) db.reassignmentOps,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionsRefs)
                        await $_getPrefetchedData<
                          Network,
                          $NetworksTable,
                          Session
                        >(
                          currentTable: table,
                          referencedTable: $$NetworksTableReferences
                              ._sessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$NetworksTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.networkId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (reassignmentOpsRefs)
                        await $_getPrefetchedData<
                          Network,
                          $NetworksTable,
                          ReassignmentOp
                        >(
                          currentTable: table,
                          referencedTable: $$NetworksTableReferences
                              ._reassignmentOpsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$NetworksTableReferences(
                                db,
                                table,
                                p0,
                              ).reassignmentOpsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.targetNetworkId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$NetworksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NetworksTable,
      Network,
      $$NetworksTableFilterComposer,
      $$NetworksTableOrderingComposer,
      $$NetworksTableAnnotationComposer,
      $$NetworksTableCreateCompanionBuilder,
      $$NetworksTableUpdateCompanionBuilder,
      (Network, $$NetworksTableReferences),
      Network,
      PrefetchHooks Function({bool sessionsRefs, bool reassignmentOpsRefs})
    >;
typedef $$SessionsTableCreateCompanionBuilder =
    SessionsCompanion Function({
      Value<int> id,
      Value<int?> networkId,
      required DateTime startTime,
      required DateTime endTime,
      required int durationSeconds,
      required int downloadBytes,
      required int uploadBytes,
      required int totalBytes,
      Value<String?> sourceUuid,
      Value<String?> connectionPeriodId,
      Value<String> recordType,
      Value<String?> notes,
      Value<bool> hasExactTimestamps,
    });
typedef $$SessionsTableUpdateCompanionBuilder =
    SessionsCompanion Function({
      Value<int> id,
      Value<int?> networkId,
      Value<DateTime> startTime,
      Value<DateTime> endTime,
      Value<int> durationSeconds,
      Value<int> downloadBytes,
      Value<int> uploadBytes,
      Value<int> totalBytes,
      Value<String?> sourceUuid,
      Value<String?> connectionPeriodId,
      Value<String> recordType,
      Value<String?> notes,
      Value<bool> hasExactTimestamps,
    });

final class $$SessionsTableReferences
    extends BaseReferences<_$AppDatabase, $SessionsTable, Session> {
  $$SessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $NetworksTable _networkIdTable(_$AppDatabase db) =>
      db.networks.createAlias('sessions__network_id__networks__id');

  $$NetworksTableProcessedTableManager? get networkId {
    final $_column = $_itemColumn<int>('network_id');
    if ($_column == null) return null;
    final manager = $$NetworksTableTableManager(
      $_db,
      $_db.networks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_networkIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ReassignmentItemsTable, List<ReassignmentItem>>
  _reassignmentItemsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.reassignmentItems,
        aliasName: 'sessions__id__reassignment_items__session_id',
      );

  $$ReassignmentItemsTableProcessedTableManager get reassignmentItemsRefs {
    final manager = $$ReassignmentItemsTableTableManager(
      $_db,
      $_db.reassignmentItems,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _reassignmentItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get downloadBytes => $composableBuilder(
    column: $table.downloadBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uploadBytes => $composableBuilder(
    column: $table.uploadBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceUuid => $composableBuilder(
    column: $table.sourceUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get connectionPeriodId => $composableBuilder(
    column: $table.connectionPeriodId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordType => $composableBuilder(
    column: $table.recordType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasExactTimestamps => $composableBuilder(
    column: $table.hasExactTimestamps,
    builder: (column) => ColumnFilters(column),
  );

  $$NetworksTableFilterComposer get networkId {
    final $$NetworksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.networkId,
      referencedTable: $db.networks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NetworksTableFilterComposer(
            $db: $db,
            $table: $db.networks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> reassignmentItemsRefs(
    Expression<bool> Function($$ReassignmentItemsTableFilterComposer f) f,
  ) {
    final $$ReassignmentItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reassignmentItems,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReassignmentItemsTableFilterComposer(
            $db: $db,
            $table: $db.reassignmentItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get downloadBytes => $composableBuilder(
    column: $table.downloadBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uploadBytes => $composableBuilder(
    column: $table.uploadBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceUuid => $composableBuilder(
    column: $table.sourceUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get connectionPeriodId => $composableBuilder(
    column: $table.connectionPeriodId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordType => $composableBuilder(
    column: $table.recordType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasExactTimestamps => $composableBuilder(
    column: $table.hasExactTimestamps,
    builder: (column) => ColumnOrderings(column),
  );

  $$NetworksTableOrderingComposer get networkId {
    final $$NetworksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.networkId,
      referencedTable: $db.networks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NetworksTableOrderingComposer(
            $db: $db,
            $table: $db.networks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<DateTime> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumn<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get downloadBytes => $composableBuilder(
    column: $table.downloadBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get uploadBytes => $composableBuilder(
    column: $table.uploadBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceUuid => $composableBuilder(
    column: $table.sourceUuid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get connectionPeriodId => $composableBuilder(
    column: $table.connectionPeriodId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recordType => $composableBuilder(
    column: $table.recordType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get hasExactTimestamps => $composableBuilder(
    column: $table.hasExactTimestamps,
    builder: (column) => column,
  );

  $$NetworksTableAnnotationComposer get networkId {
    final $$NetworksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.networkId,
      referencedTable: $db.networks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NetworksTableAnnotationComposer(
            $db: $db,
            $table: $db.networks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> reassignmentItemsRefs<T extends Object>(
    Expression<T> Function($$ReassignmentItemsTableAnnotationComposer a) f,
  ) {
    final $$ReassignmentItemsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.reassignmentItems,
          getReferencedColumn: (t) => t.sessionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ReassignmentItemsTableAnnotationComposer(
                $db: $db,
                $table: $db.reassignmentItems,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          Session,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (Session, $$SessionsTableReferences),
          Session,
          PrefetchHooks Function({bool networkId, bool reassignmentItemsRefs})
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> networkId = const Value.absent(),
                Value<DateTime> startTime = const Value.absent(),
                Value<DateTime> endTime = const Value.absent(),
                Value<int> durationSeconds = const Value.absent(),
                Value<int> downloadBytes = const Value.absent(),
                Value<int> uploadBytes = const Value.absent(),
                Value<int> totalBytes = const Value.absent(),
                Value<String?> sourceUuid = const Value.absent(),
                Value<String?> connectionPeriodId = const Value.absent(),
                Value<String> recordType = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> hasExactTimestamps = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                networkId: networkId,
                startTime: startTime,
                endTime: endTime,
                durationSeconds: durationSeconds,
                downloadBytes: downloadBytes,
                uploadBytes: uploadBytes,
                totalBytes: totalBytes,
                sourceUuid: sourceUuid,
                connectionPeriodId: connectionPeriodId,
                recordType: recordType,
                notes: notes,
                hasExactTimestamps: hasExactTimestamps,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> networkId = const Value.absent(),
                required DateTime startTime,
                required DateTime endTime,
                required int durationSeconds,
                required int downloadBytes,
                required int uploadBytes,
                required int totalBytes,
                Value<String?> sourceUuid = const Value.absent(),
                Value<String?> connectionPeriodId = const Value.absent(),
                Value<String> recordType = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<bool> hasExactTimestamps = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                networkId: networkId,
                startTime: startTime,
                endTime: endTime,
                durationSeconds: durationSeconds,
                downloadBytes: downloadBytes,
                uploadBytes: uploadBytes,
                totalBytes: totalBytes,
                sourceUuid: sourceUuid,
                connectionPeriodId: connectionPeriodId,
                recordType: recordType,
                notes: notes,
                hasExactTimestamps: hasExactTimestamps,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({networkId = false, reassignmentItemsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (reassignmentItemsRefs) db.reassignmentItems,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (networkId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.networkId,
                                    referencedTable: $$SessionsTableReferences
                                        ._networkIdTable(db),
                                    referencedColumn: $$SessionsTableReferences
                                        ._networkIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (reassignmentItemsRefs)
                        await $_getPrefetchedData<
                          Session,
                          $SessionsTable,
                          ReassignmentItem
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._reassignmentItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).reassignmentItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      Session,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (Session, $$SessionsTableReferences),
      Session,
      PrefetchHooks Function({bool networkId, bool reassignmentItemsRefs})
    >;
typedef $$ReassignmentOpsTableCreateCompanionBuilder =
    ReassignmentOpsCompanion Function({
      Value<int> id,
      Value<DateTime> createdAt,
      Value<int?> targetNetworkId,
      Value<DateTime?> undoneAt,
    });
typedef $$ReassignmentOpsTableUpdateCompanionBuilder =
    ReassignmentOpsCompanion Function({
      Value<int> id,
      Value<DateTime> createdAt,
      Value<int?> targetNetworkId,
      Value<DateTime?> undoneAt,
    });

final class $$ReassignmentOpsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ReassignmentOpsTable, ReassignmentOp> {
  $$ReassignmentOpsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $NetworksTable _targetNetworkIdTable(_$AppDatabase db) => db.networks
      .createAlias('reassignment_ops__target_network_id__networks__id');

  $$NetworksTableProcessedTableManager? get targetNetworkId {
    final $_column = $_itemColumn<int>('target_network_id');
    if ($_column == null) return null;
    final manager = $$NetworksTableTableManager(
      $_db,
      $_db.networks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_targetNetworkIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ReassignmentItemsTable, List<ReassignmentItem>>
  _reassignmentItemsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.reassignmentItems,
        aliasName: 'reassignment_ops__id__reassignment_items__operation_id',
      );

  $$ReassignmentItemsTableProcessedTableManager get reassignmentItemsRefs {
    final manager = $$ReassignmentItemsTableTableManager(
      $_db,
      $_db.reassignmentItems,
    ).filter((f) => f.operationId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _reassignmentItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ReassignmentOpsTableFilterComposer
    extends Composer<_$AppDatabase, $ReassignmentOpsTable> {
  $$ReassignmentOpsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get undoneAt => $composableBuilder(
    column: $table.undoneAt,
    builder: (column) => ColumnFilters(column),
  );

  $$NetworksTableFilterComposer get targetNetworkId {
    final $$NetworksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetNetworkId,
      referencedTable: $db.networks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NetworksTableFilterComposer(
            $db: $db,
            $table: $db.networks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> reassignmentItemsRefs(
    Expression<bool> Function($$ReassignmentItemsTableFilterComposer f) f,
  ) {
    final $$ReassignmentItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reassignmentItems,
      getReferencedColumn: (t) => t.operationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReassignmentItemsTableFilterComposer(
            $db: $db,
            $table: $db.reassignmentItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ReassignmentOpsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReassignmentOpsTable> {
  $$ReassignmentOpsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get undoneAt => $composableBuilder(
    column: $table.undoneAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$NetworksTableOrderingComposer get targetNetworkId {
    final $$NetworksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetNetworkId,
      referencedTable: $db.networks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NetworksTableOrderingComposer(
            $db: $db,
            $table: $db.networks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReassignmentOpsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReassignmentOpsTable> {
  $$ReassignmentOpsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get undoneAt =>
      $composableBuilder(column: $table.undoneAt, builder: (column) => column);

  $$NetworksTableAnnotationComposer get targetNetworkId {
    final $$NetworksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetNetworkId,
      referencedTable: $db.networks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NetworksTableAnnotationComposer(
            $db: $db,
            $table: $db.networks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> reassignmentItemsRefs<T extends Object>(
    Expression<T> Function($$ReassignmentItemsTableAnnotationComposer a) f,
  ) {
    final $$ReassignmentItemsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.reassignmentItems,
          getReferencedColumn: (t) => t.operationId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ReassignmentItemsTableAnnotationComposer(
                $db: $db,
                $table: $db.reassignmentItems,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ReassignmentOpsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReassignmentOpsTable,
          ReassignmentOp,
          $$ReassignmentOpsTableFilterComposer,
          $$ReassignmentOpsTableOrderingComposer,
          $$ReassignmentOpsTableAnnotationComposer,
          $$ReassignmentOpsTableCreateCompanionBuilder,
          $$ReassignmentOpsTableUpdateCompanionBuilder,
          (ReassignmentOp, $$ReassignmentOpsTableReferences),
          ReassignmentOp,
          PrefetchHooks Function({
            bool targetNetworkId,
            bool reassignmentItemsRefs,
          })
        > {
  $$ReassignmentOpsTableTableManager(
    _$AppDatabase db,
    $ReassignmentOpsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReassignmentOpsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReassignmentOpsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReassignmentOpsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int?> targetNetworkId = const Value.absent(),
                Value<DateTime?> undoneAt = const Value.absent(),
              }) => ReassignmentOpsCompanion(
                id: id,
                createdAt: createdAt,
                targetNetworkId: targetNetworkId,
                undoneAt: undoneAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int?> targetNetworkId = const Value.absent(),
                Value<DateTime?> undoneAt = const Value.absent(),
              }) => ReassignmentOpsCompanion.insert(
                id: id,
                createdAt: createdAt,
                targetNetworkId: targetNetworkId,
                undoneAt: undoneAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReassignmentOpsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({targetNetworkId = false, reassignmentItemsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (reassignmentItemsRefs) db.reassignmentItems,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (targetNetworkId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.targetNetworkId,
                                    referencedTable:
                                        $$ReassignmentOpsTableReferences
                                            ._targetNetworkIdTable(db),
                                    referencedColumn:
                                        $$ReassignmentOpsTableReferences
                                            ._targetNetworkIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (reassignmentItemsRefs)
                        await $_getPrefetchedData<
                          ReassignmentOp,
                          $ReassignmentOpsTable,
                          ReassignmentItem
                        >(
                          currentTable: table,
                          referencedTable: $$ReassignmentOpsTableReferences
                              ._reassignmentItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReassignmentOpsTableReferences(
                                db,
                                table,
                                p0,
                              ).reassignmentItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.operationId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ReassignmentOpsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReassignmentOpsTable,
      ReassignmentOp,
      $$ReassignmentOpsTableFilterComposer,
      $$ReassignmentOpsTableOrderingComposer,
      $$ReassignmentOpsTableAnnotationComposer,
      $$ReassignmentOpsTableCreateCompanionBuilder,
      $$ReassignmentOpsTableUpdateCompanionBuilder,
      (ReassignmentOp, $$ReassignmentOpsTableReferences),
      ReassignmentOp,
      PrefetchHooks Function({bool targetNetworkId, bool reassignmentItemsRefs})
    >;
typedef $$ReassignmentItemsTableCreateCompanionBuilder =
    ReassignmentItemsCompanion Function({
      Value<int> id,
      required int operationId,
      required int sessionId,
      Value<int?> previousNetworkId,
      Value<int?> newNetworkId,
    });
typedef $$ReassignmentItemsTableUpdateCompanionBuilder =
    ReassignmentItemsCompanion Function({
      Value<int> id,
      Value<int> operationId,
      Value<int> sessionId,
      Value<int?> previousNetworkId,
      Value<int?> newNetworkId,
    });

final class $$ReassignmentItemsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ReassignmentItemsTable,
          ReassignmentItem
        > {
  $$ReassignmentItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ReassignmentOpsTable _operationIdTable(_$AppDatabase db) => db
      .reassignmentOps
      .createAlias('reassignment_items__operation_id__reassignment_ops__id');

  $$ReassignmentOpsTableProcessedTableManager get operationId {
    final $_column = $_itemColumn<int>('operation_id')!;

    final manager = $$ReassignmentOpsTableTableManager(
      $_db,
      $_db.reassignmentOps,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_operationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('reassignment_items__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<int>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReassignmentItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ReassignmentItemsTable> {
  $$ReassignmentItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get previousNetworkId => $composableBuilder(
    column: $table.previousNetworkId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get newNetworkId => $composableBuilder(
    column: $table.newNetworkId,
    builder: (column) => ColumnFilters(column),
  );

  $$ReassignmentOpsTableFilterComposer get operationId {
    final $$ReassignmentOpsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.operationId,
      referencedTable: $db.reassignmentOps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReassignmentOpsTableFilterComposer(
            $db: $db,
            $table: $db.reassignmentOps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReassignmentItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReassignmentItemsTable> {
  $$ReassignmentItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get previousNetworkId => $composableBuilder(
    column: $table.previousNetworkId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get newNetworkId => $composableBuilder(
    column: $table.newNetworkId,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReassignmentOpsTableOrderingComposer get operationId {
    final $$ReassignmentOpsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.operationId,
      referencedTable: $db.reassignmentOps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReassignmentOpsTableOrderingComposer(
            $db: $db,
            $table: $db.reassignmentOps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReassignmentItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReassignmentItemsTable> {
  $$ReassignmentItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get previousNetworkId => $composableBuilder(
    column: $table.previousNetworkId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get newNetworkId => $composableBuilder(
    column: $table.newNetworkId,
    builder: (column) => column,
  );

  $$ReassignmentOpsTableAnnotationComposer get operationId {
    final $$ReassignmentOpsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.operationId,
      referencedTable: $db.reassignmentOps,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReassignmentOpsTableAnnotationComposer(
            $db: $db,
            $table: $db.reassignmentOps,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReassignmentItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReassignmentItemsTable,
          ReassignmentItem,
          $$ReassignmentItemsTableFilterComposer,
          $$ReassignmentItemsTableOrderingComposer,
          $$ReassignmentItemsTableAnnotationComposer,
          $$ReassignmentItemsTableCreateCompanionBuilder,
          $$ReassignmentItemsTableUpdateCompanionBuilder,
          (ReassignmentItem, $$ReassignmentItemsTableReferences),
          ReassignmentItem,
          PrefetchHooks Function({bool operationId, bool sessionId})
        > {
  $$ReassignmentItemsTableTableManager(
    _$AppDatabase db,
    $ReassignmentItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReassignmentItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReassignmentItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReassignmentItemsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> operationId = const Value.absent(),
                Value<int> sessionId = const Value.absent(),
                Value<int?> previousNetworkId = const Value.absent(),
                Value<int?> newNetworkId = const Value.absent(),
              }) => ReassignmentItemsCompanion(
                id: id,
                operationId: operationId,
                sessionId: sessionId,
                previousNetworkId: previousNetworkId,
                newNetworkId: newNetworkId,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int operationId,
                required int sessionId,
                Value<int?> previousNetworkId = const Value.absent(),
                Value<int?> newNetworkId = const Value.absent(),
              }) => ReassignmentItemsCompanion.insert(
                id: id,
                operationId: operationId,
                sessionId: sessionId,
                previousNetworkId: previousNetworkId,
                newNetworkId: newNetworkId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReassignmentItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({operationId = false, sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (operationId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.operationId,
                                referencedTable:
                                    $$ReassignmentItemsTableReferences
                                        ._operationIdTable(db),
                                referencedColumn:
                                    $$ReassignmentItemsTableReferences
                                        ._operationIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable:
                                    $$ReassignmentItemsTableReferences
                                        ._sessionIdTable(db),
                                referencedColumn:
                                    $$ReassignmentItemsTableReferences
                                        ._sessionIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReassignmentItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReassignmentItemsTable,
      ReassignmentItem,
      $$ReassignmentItemsTableFilterComposer,
      $$ReassignmentItemsTableOrderingComposer,
      $$ReassignmentItemsTableAnnotationComposer,
      $$ReassignmentItemsTableCreateCompanionBuilder,
      $$ReassignmentItemsTableUpdateCompanionBuilder,
      (ReassignmentItem, $$ReassignmentItemsTableReferences),
      ReassignmentItem,
      PrefetchHooks Function({bool operationId, bool sessionId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$NetworksTableTableManager get networks =>
      $$NetworksTableTableManager(_db, _db.networks);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$ReassignmentOpsTableTableManager get reassignmentOps =>
      $$ReassignmentOpsTableTableManager(_db, _db.reassignmentOps);
  $$ReassignmentItemsTableTableManager get reassignmentItems =>
      $$ReassignmentItemsTableTableManager(_db, _db.reassignmentItems);
}
