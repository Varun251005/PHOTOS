// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ImportedPhotosTable extends ImportedPhotos
    with TableInfo<$ImportedPhotosTable, ImportedPhotoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportedPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceAssetIdMeta = const VerificationMeta(
    'sourceAssetId',
  );
  @override
  late final GeneratedColumn<String> sourceAssetId = GeneratedColumn<String>(
    'source_asset_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<DateTime> capturedAt = GeneratedColumn<DateTime>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMeta = const VerificationMeta('width');
  @override
  late final GeneratedColumn<int> width = GeneratedColumn<int>(
    'width',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _heightMeta = const VerificationMeta('height');
  @override
  late final GeneratedColumn<int> height = GeneratedColumn<int>(
    'height',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thumbnailPathMeta = const VerificationMeta(
    'thumbnailPath',
  );
  @override
  late final GeneratedColumn<String> thumbnailPath = GeneratedColumn<String>(
    'thumbnail_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceReferenceMeta = const VerificationMeta(
    'sourceReference',
  );
  @override
  late final GeneratedColumn<String> sourceReference = GeneratedColumn<String>(
    'source_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isLimitedAccessMeta = const VerificationMeta(
    'isLimitedAccess',
  );
  @override
  late final GeneratedColumn<bool> isLimitedAccess = GeneratedColumn<bool>(
    'is_limited_access',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_limited_access" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _importedAtMeta = const VerificationMeta(
    'importedAt',
  );
  @override
  late final GeneratedColumn<DateTime> importedAt = GeneratedColumn<DateTime>(
    'imported_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _processingStatusMeta = const VerificationMeta(
    'processingStatus',
  );
  @override
  late final GeneratedColumn<String> processingStatus = GeneratedColumn<String>(
    'processing_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceAssetId,
    sourceType,
    displayName,
    capturedAt,
    width,
    height,
    thumbnailPath,
    sourceReference,
    isLimitedAccess,
    importedAt,
    processingStatus,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'imported_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportedPhotoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_asset_id')) {
      context.handle(
        _sourceAssetIdMeta,
        sourceAssetId.isAcceptableOrUnknown(
          data['source_asset_id']!,
          _sourceAssetIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceAssetIdMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('width')) {
      context.handle(
        _widthMeta,
        width.isAcceptableOrUnknown(data['width']!, _widthMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMeta);
    }
    if (data.containsKey('height')) {
      context.handle(
        _heightMeta,
        height.isAcceptableOrUnknown(data['height']!, _heightMeta),
      );
    } else if (isInserting) {
      context.missing(_heightMeta);
    }
    if (data.containsKey('thumbnail_path')) {
      context.handle(
        _thumbnailPathMeta,
        thumbnailPath.isAcceptableOrUnknown(
          data['thumbnail_path']!,
          _thumbnailPathMeta,
        ),
      );
    }
    if (data.containsKey('source_reference')) {
      context.handle(
        _sourceReferenceMeta,
        sourceReference.isAcceptableOrUnknown(
          data['source_reference']!,
          _sourceReferenceMeta,
        ),
      );
    }
    if (data.containsKey('is_limited_access')) {
      context.handle(
        _isLimitedAccessMeta,
        isLimitedAccess.isAcceptableOrUnknown(
          data['is_limited_access']!,
          _isLimitedAccessMeta,
        ),
      );
    }
    if (data.containsKey('imported_at')) {
      context.handle(
        _importedAtMeta,
        importedAt.isAcceptableOrUnknown(data['imported_at']!, _importedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_importedAtMeta);
    }
    if (data.containsKey('processing_status')) {
      context.handle(
        _processingStatusMeta,
        processingStatus.isAcceptableOrUnknown(
          data['processing_status']!,
          _processingStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_processingStatusMeta);
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportedPhotoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportedPhotoRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sourceAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_asset_id'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}captured_at'],
      )!,
      width: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}width'],
      )!,
      height: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}height'],
      )!,
      thumbnailPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_path'],
      ),
      sourceReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_reference'],
      ),
      isLimitedAccess: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_limited_access'],
      )!,
      importedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}imported_at'],
      )!,
      processingStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}processing_status'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $ImportedPhotosTable createAlias(String alias) {
    return $ImportedPhotosTable(attachedDatabase, alias);
  }
}

class ImportedPhotoRow extends DataClass
    implements Insertable<ImportedPhotoRow> {
  final String id;
  final String sourceAssetId;
  final String sourceType;
  final String displayName;
  final DateTime capturedAt;
  final int width;
  final int height;
  final String? thumbnailPath;
  final String? sourceReference;
  final bool isLimitedAccess;
  final DateTime importedAt;
  final String processingStatus;
  final String? lastError;
  const ImportedPhotoRow({
    required this.id,
    required this.sourceAssetId,
    required this.sourceType,
    required this.displayName,
    required this.capturedAt,
    required this.width,
    required this.height,
    this.thumbnailPath,
    this.sourceReference,
    required this.isLimitedAccess,
    required this.importedAt,
    required this.processingStatus,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source_asset_id'] = Variable<String>(sourceAssetId);
    map['source_type'] = Variable<String>(sourceType);
    map['display_name'] = Variable<String>(displayName);
    map['captured_at'] = Variable<DateTime>(capturedAt);
    map['width'] = Variable<int>(width);
    map['height'] = Variable<int>(height);
    if (!nullToAbsent || thumbnailPath != null) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath);
    }
    if (!nullToAbsent || sourceReference != null) {
      map['source_reference'] = Variable<String>(sourceReference);
    }
    map['is_limited_access'] = Variable<bool>(isLimitedAccess);
    map['imported_at'] = Variable<DateTime>(importedAt);
    map['processing_status'] = Variable<String>(processingStatus);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  ImportedPhotosCompanion toCompanion(bool nullToAbsent) {
    return ImportedPhotosCompanion(
      id: Value(id),
      sourceAssetId: Value(sourceAssetId),
      sourceType: Value(sourceType),
      displayName: Value(displayName),
      capturedAt: Value(capturedAt),
      width: Value(width),
      height: Value(height),
      thumbnailPath: thumbnailPath == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailPath),
      sourceReference: sourceReference == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceReference),
      isLimitedAccess: Value(isLimitedAccess),
      importedAt: Value(importedAt),
      processingStatus: Value(processingStatus),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory ImportedPhotoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportedPhotoRow(
      id: serializer.fromJson<String>(json['id']),
      sourceAssetId: serializer.fromJson<String>(json['sourceAssetId']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      displayName: serializer.fromJson<String>(json['displayName']),
      capturedAt: serializer.fromJson<DateTime>(json['capturedAt']),
      width: serializer.fromJson<int>(json['width']),
      height: serializer.fromJson<int>(json['height']),
      thumbnailPath: serializer.fromJson<String?>(json['thumbnailPath']),
      sourceReference: serializer.fromJson<String?>(json['sourceReference']),
      isLimitedAccess: serializer.fromJson<bool>(json['isLimitedAccess']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
      processingStatus: serializer.fromJson<String>(json['processingStatus']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceAssetId': serializer.toJson<String>(sourceAssetId),
      'sourceType': serializer.toJson<String>(sourceType),
      'displayName': serializer.toJson<String>(displayName),
      'capturedAt': serializer.toJson<DateTime>(capturedAt),
      'width': serializer.toJson<int>(width),
      'height': serializer.toJson<int>(height),
      'thumbnailPath': serializer.toJson<String?>(thumbnailPath),
      'sourceReference': serializer.toJson<String?>(sourceReference),
      'isLimitedAccess': serializer.toJson<bool>(isLimitedAccess),
      'importedAt': serializer.toJson<DateTime>(importedAt),
      'processingStatus': serializer.toJson<String>(processingStatus),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  ImportedPhotoRow copyWith({
    String? id,
    String? sourceAssetId,
    String? sourceType,
    String? displayName,
    DateTime? capturedAt,
    int? width,
    int? height,
    Value<String?> thumbnailPath = const Value.absent(),
    Value<String?> sourceReference = const Value.absent(),
    bool? isLimitedAccess,
    DateTime? importedAt,
    String? processingStatus,
    Value<String?> lastError = const Value.absent(),
  }) => ImportedPhotoRow(
    id: id ?? this.id,
    sourceAssetId: sourceAssetId ?? this.sourceAssetId,
    sourceType: sourceType ?? this.sourceType,
    displayName: displayName ?? this.displayName,
    capturedAt: capturedAt ?? this.capturedAt,
    width: width ?? this.width,
    height: height ?? this.height,
    thumbnailPath: thumbnailPath.present
        ? thumbnailPath.value
        : this.thumbnailPath,
    sourceReference: sourceReference.present
        ? sourceReference.value
        : this.sourceReference,
    isLimitedAccess: isLimitedAccess ?? this.isLimitedAccess,
    importedAt: importedAt ?? this.importedAt,
    processingStatus: processingStatus ?? this.processingStatus,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  ImportedPhotoRow copyWithCompanion(ImportedPhotosCompanion data) {
    return ImportedPhotoRow(
      id: data.id.present ? data.id.value : this.id,
      sourceAssetId: data.sourceAssetId.present
          ? data.sourceAssetId.value
          : this.sourceAssetId,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      width: data.width.present ? data.width.value : this.width,
      height: data.height.present ? data.height.value : this.height,
      thumbnailPath: data.thumbnailPath.present
          ? data.thumbnailPath.value
          : this.thumbnailPath,
      sourceReference: data.sourceReference.present
          ? data.sourceReference.value
          : this.sourceReference,
      isLimitedAccess: data.isLimitedAccess.present
          ? data.isLimitedAccess.value
          : this.isLimitedAccess,
      importedAt: data.importedAt.present
          ? data.importedAt.value
          : this.importedAt,
      processingStatus: data.processingStatus.present
          ? data.processingStatus.value
          : this.processingStatus,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportedPhotoRow(')
          ..write('id: $id, ')
          ..write('sourceAssetId: $sourceAssetId, ')
          ..write('sourceType: $sourceType, ')
          ..write('displayName: $displayName, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('sourceReference: $sourceReference, ')
          ..write('isLimitedAccess: $isLimitedAccess, ')
          ..write('importedAt: $importedAt, ')
          ..write('processingStatus: $processingStatus, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceAssetId,
    sourceType,
    displayName,
    capturedAt,
    width,
    height,
    thumbnailPath,
    sourceReference,
    isLimitedAccess,
    importedAt,
    processingStatus,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportedPhotoRow &&
          other.id == this.id &&
          other.sourceAssetId == this.sourceAssetId &&
          other.sourceType == this.sourceType &&
          other.displayName == this.displayName &&
          other.capturedAt == this.capturedAt &&
          other.width == this.width &&
          other.height == this.height &&
          other.thumbnailPath == this.thumbnailPath &&
          other.sourceReference == this.sourceReference &&
          other.isLimitedAccess == this.isLimitedAccess &&
          other.importedAt == this.importedAt &&
          other.processingStatus == this.processingStatus &&
          other.lastError == this.lastError);
}

class ImportedPhotosCompanion extends UpdateCompanion<ImportedPhotoRow> {
  final Value<String> id;
  final Value<String> sourceAssetId;
  final Value<String> sourceType;
  final Value<String> displayName;
  final Value<DateTime> capturedAt;
  final Value<int> width;
  final Value<int> height;
  final Value<String?> thumbnailPath;
  final Value<String?> sourceReference;
  final Value<bool> isLimitedAccess;
  final Value<DateTime> importedAt;
  final Value<String> processingStatus;
  final Value<String?> lastError;
  final Value<int> rowid;
  const ImportedPhotosCompanion({
    this.id = const Value.absent(),
    this.sourceAssetId = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.displayName = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.width = const Value.absent(),
    this.height = const Value.absent(),
    this.thumbnailPath = const Value.absent(),
    this.sourceReference = const Value.absent(),
    this.isLimitedAccess = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.processingStatus = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportedPhotosCompanion.insert({
    required String id,
    required String sourceAssetId,
    required String sourceType,
    required String displayName,
    required DateTime capturedAt,
    required int width,
    required int height,
    this.thumbnailPath = const Value.absent(),
    this.sourceReference = const Value.absent(),
    this.isLimitedAccess = const Value.absent(),
    required DateTime importedAt,
    required String processingStatus,
    this.lastError = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sourceAssetId = Value(sourceAssetId),
       sourceType = Value(sourceType),
       displayName = Value(displayName),
       capturedAt = Value(capturedAt),
       width = Value(width),
       height = Value(height),
       importedAt = Value(importedAt),
       processingStatus = Value(processingStatus);
  static Insertable<ImportedPhotoRow> custom({
    Expression<String>? id,
    Expression<String>? sourceAssetId,
    Expression<String>? sourceType,
    Expression<String>? displayName,
    Expression<DateTime>? capturedAt,
    Expression<int>? width,
    Expression<int>? height,
    Expression<String>? thumbnailPath,
    Expression<String>? sourceReference,
    Expression<bool>? isLimitedAccess,
    Expression<DateTime>? importedAt,
    Expression<String>? processingStatus,
    Expression<String>? lastError,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceAssetId != null) 'source_asset_id': sourceAssetId,
      if (sourceType != null) 'source_type': sourceType,
      if (displayName != null) 'display_name': displayName,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (width != null) 'width': width,
      if (height != null) 'height': height,
      if (thumbnailPath != null) 'thumbnail_path': thumbnailPath,
      if (sourceReference != null) 'source_reference': sourceReference,
      if (isLimitedAccess != null) 'is_limited_access': isLimitedAccess,
      if (importedAt != null) 'imported_at': importedAt,
      if (processingStatus != null) 'processing_status': processingStatus,
      if (lastError != null) 'last_error': lastError,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportedPhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? sourceAssetId,
    Value<String>? sourceType,
    Value<String>? displayName,
    Value<DateTime>? capturedAt,
    Value<int>? width,
    Value<int>? height,
    Value<String?>? thumbnailPath,
    Value<String?>? sourceReference,
    Value<bool>? isLimitedAccess,
    Value<DateTime>? importedAt,
    Value<String>? processingStatus,
    Value<String?>? lastError,
    Value<int>? rowid,
  }) {
    return ImportedPhotosCompanion(
      id: id ?? this.id,
      sourceAssetId: sourceAssetId ?? this.sourceAssetId,
      sourceType: sourceType ?? this.sourceType,
      displayName: displayName ?? this.displayName,
      capturedAt: capturedAt ?? this.capturedAt,
      width: width ?? this.width,
      height: height ?? this.height,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      sourceReference: sourceReference ?? this.sourceReference,
      isLimitedAccess: isLimitedAccess ?? this.isLimitedAccess,
      importedAt: importedAt ?? this.importedAt,
      processingStatus: processingStatus ?? this.processingStatus,
      lastError: lastError ?? this.lastError,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceAssetId.present) {
      map['source_asset_id'] = Variable<String>(sourceAssetId.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<DateTime>(capturedAt.value);
    }
    if (width.present) {
      map['width'] = Variable<int>(width.value);
    }
    if (height.present) {
      map['height'] = Variable<int>(height.value);
    }
    if (thumbnailPath.present) {
      map['thumbnail_path'] = Variable<String>(thumbnailPath.value);
    }
    if (sourceReference.present) {
      map['source_reference'] = Variable<String>(sourceReference.value);
    }
    if (isLimitedAccess.present) {
      map['is_limited_access'] = Variable<bool>(isLimitedAccess.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<DateTime>(importedAt.value);
    }
    if (processingStatus.present) {
      map['processing_status'] = Variable<String>(processingStatus.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportedPhotosCompanion(')
          ..write('id: $id, ')
          ..write('sourceAssetId: $sourceAssetId, ')
          ..write('sourceType: $sourceType, ')
          ..write('displayName: $displayName, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('width: $width, ')
          ..write('height: $height, ')
          ..write('thumbnailPath: $thumbnailPath, ')
          ..write('sourceReference: $sourceReference, ')
          ..write('isLimitedAccess: $isLimitedAccess, ')
          ..write('importedAt: $importedAt, ')
          ..write('processingStatus: $processingStatus, ')
          ..write('lastError: $lastError, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportBatchesTable extends ImportBatches
    with TableInfo<$ImportBatchesTable, ImportBatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportBatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalCountMeta = const VerificationMeta(
    'totalCount',
  );
  @override
  late final GeneratedColumn<int> totalCount = GeneratedColumn<int>(
    'total_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _processedCountMeta = const VerificationMeta(
    'processedCount',
  );
  @override
  late final GeneratedColumn<int> processedCount = GeneratedColumn<int>(
    'processed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _importedCountMeta = const VerificationMeta(
    'importedCount',
  );
  @override
  late final GeneratedColumn<int> importedCount = GeneratedColumn<int>(
    'imported_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _skippedDuplicateCountMeta =
      const VerificationMeta('skippedDuplicateCount');
  @override
  late final GeneratedColumn<int> skippedDuplicateCount = GeneratedColumn<int>(
    'skipped_duplicate_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _failedCountMeta = const VerificationMeta(
    'failedCount',
  );
  @override
  late final GeneratedColumn<int> failedCount = GeneratedColumn<int>(
    'failed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stageMeta = const VerificationMeta('stage');
  @override
  late final GeneratedColumn<String> stage = GeneratedColumn<String>(
    'stage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMessageMeta = const VerificationMeta(
    'statusMessage',
  );
  @override
  late final GeneratedColumn<String> statusMessage = GeneratedColumn<String>(
    'status_message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _previewAssetIdsJsonMeta =
      const VerificationMeta('previewAssetIdsJson');
  @override
  late final GeneratedColumn<String> previewAssetIdsJson =
      GeneratedColumn<String>(
        'preview_asset_ids_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceType,
    totalCount,
    processedCount,
    importedCount,
    skippedDuplicateCount,
    failedCount,
    stage,
    statusMessage,
    previewAssetIdsJson,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_batches';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportBatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('total_count')) {
      context.handle(
        _totalCountMeta,
        totalCount.isAcceptableOrUnknown(data['total_count']!, _totalCountMeta),
      );
    } else if (isInserting) {
      context.missing(_totalCountMeta);
    }
    if (data.containsKey('processed_count')) {
      context.handle(
        _processedCountMeta,
        processedCount.isAcceptableOrUnknown(
          data['processed_count']!,
          _processedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_processedCountMeta);
    }
    if (data.containsKey('imported_count')) {
      context.handle(
        _importedCountMeta,
        importedCount.isAcceptableOrUnknown(
          data['imported_count']!,
          _importedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_importedCountMeta);
    }
    if (data.containsKey('skipped_duplicate_count')) {
      context.handle(
        _skippedDuplicateCountMeta,
        skippedDuplicateCount.isAcceptableOrUnknown(
          data['skipped_duplicate_count']!,
          _skippedDuplicateCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_skippedDuplicateCountMeta);
    }
    if (data.containsKey('failed_count')) {
      context.handle(
        _failedCountMeta,
        failedCount.isAcceptableOrUnknown(
          data['failed_count']!,
          _failedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_failedCountMeta);
    }
    if (data.containsKey('stage')) {
      context.handle(
        _stageMeta,
        stage.isAcceptableOrUnknown(data['stage']!, _stageMeta),
      );
    } else if (isInserting) {
      context.missing(_stageMeta);
    }
    if (data.containsKey('status_message')) {
      context.handle(
        _statusMessageMeta,
        statusMessage.isAcceptableOrUnknown(
          data['status_message']!,
          _statusMessageMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_statusMessageMeta);
    }
    if (data.containsKey('preview_asset_ids_json')) {
      context.handle(
        _previewAssetIdsJsonMeta,
        previewAssetIdsJson.isAcceptableOrUnknown(
          data['preview_asset_ids_json']!,
          _previewAssetIdsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_previewAssetIdsJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportBatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportBatchRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      totalCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_count'],
      )!,
      processedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}processed_count'],
      )!,
      importedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}imported_count'],
      )!,
      skippedDuplicateCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}skipped_duplicate_count'],
      )!,
      failedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_count'],
      )!,
      stage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stage'],
      )!,
      statusMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_message'],
      )!,
      previewAssetIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preview_asset_ids_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ImportBatchesTable createAlias(String alias) {
    return $ImportBatchesTable(attachedDatabase, alias);
  }
}

class ImportBatchRow extends DataClass implements Insertable<ImportBatchRow> {
  final String id;
  final String sourceType;
  final int totalCount;
  final int processedCount;
  final int importedCount;
  final int skippedDuplicateCount;
  final int failedCount;
  final String stage;
  final String statusMessage;
  final String previewAssetIdsJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ImportBatchRow({
    required this.id,
    required this.sourceType,
    required this.totalCount,
    required this.processedCount,
    required this.importedCount,
    required this.skippedDuplicateCount,
    required this.failedCount,
    required this.stage,
    required this.statusMessage,
    required this.previewAssetIdsJson,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['source_type'] = Variable<String>(sourceType);
    map['total_count'] = Variable<int>(totalCount);
    map['processed_count'] = Variable<int>(processedCount);
    map['imported_count'] = Variable<int>(importedCount);
    map['skipped_duplicate_count'] = Variable<int>(skippedDuplicateCount);
    map['failed_count'] = Variable<int>(failedCount);
    map['stage'] = Variable<String>(stage);
    map['status_message'] = Variable<String>(statusMessage);
    map['preview_asset_ids_json'] = Variable<String>(previewAssetIdsJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ImportBatchesCompanion toCompanion(bool nullToAbsent) {
    return ImportBatchesCompanion(
      id: Value(id),
      sourceType: Value(sourceType),
      totalCount: Value(totalCount),
      processedCount: Value(processedCount),
      importedCount: Value(importedCount),
      skippedDuplicateCount: Value(skippedDuplicateCount),
      failedCount: Value(failedCount),
      stage: Value(stage),
      statusMessage: Value(statusMessage),
      previewAssetIdsJson: Value(previewAssetIdsJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ImportBatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportBatchRow(
      id: serializer.fromJson<String>(json['id']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      totalCount: serializer.fromJson<int>(json['totalCount']),
      processedCount: serializer.fromJson<int>(json['processedCount']),
      importedCount: serializer.fromJson<int>(json['importedCount']),
      skippedDuplicateCount: serializer.fromJson<int>(
        json['skippedDuplicateCount'],
      ),
      failedCount: serializer.fromJson<int>(json['failedCount']),
      stage: serializer.fromJson<String>(json['stage']),
      statusMessage: serializer.fromJson<String>(json['statusMessage']),
      previewAssetIdsJson: serializer.fromJson<String>(
        json['previewAssetIdsJson'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sourceType': serializer.toJson<String>(sourceType),
      'totalCount': serializer.toJson<int>(totalCount),
      'processedCount': serializer.toJson<int>(processedCount),
      'importedCount': serializer.toJson<int>(importedCount),
      'skippedDuplicateCount': serializer.toJson<int>(skippedDuplicateCount),
      'failedCount': serializer.toJson<int>(failedCount),
      'stage': serializer.toJson<String>(stage),
      'statusMessage': serializer.toJson<String>(statusMessage),
      'previewAssetIdsJson': serializer.toJson<String>(previewAssetIdsJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ImportBatchRow copyWith({
    String? id,
    String? sourceType,
    int? totalCount,
    int? processedCount,
    int? importedCount,
    int? skippedDuplicateCount,
    int? failedCount,
    String? stage,
    String? statusMessage,
    String? previewAssetIdsJson,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ImportBatchRow(
    id: id ?? this.id,
    sourceType: sourceType ?? this.sourceType,
    totalCount: totalCount ?? this.totalCount,
    processedCount: processedCount ?? this.processedCount,
    importedCount: importedCount ?? this.importedCount,
    skippedDuplicateCount: skippedDuplicateCount ?? this.skippedDuplicateCount,
    failedCount: failedCount ?? this.failedCount,
    stage: stage ?? this.stage,
    statusMessage: statusMessage ?? this.statusMessage,
    previewAssetIdsJson: previewAssetIdsJson ?? this.previewAssetIdsJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ImportBatchRow copyWithCompanion(ImportBatchesCompanion data) {
    return ImportBatchRow(
      id: data.id.present ? data.id.value : this.id,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      totalCount: data.totalCount.present
          ? data.totalCount.value
          : this.totalCount,
      processedCount: data.processedCount.present
          ? data.processedCount.value
          : this.processedCount,
      importedCount: data.importedCount.present
          ? data.importedCount.value
          : this.importedCount,
      skippedDuplicateCount: data.skippedDuplicateCount.present
          ? data.skippedDuplicateCount.value
          : this.skippedDuplicateCount,
      failedCount: data.failedCount.present
          ? data.failedCount.value
          : this.failedCount,
      stage: data.stage.present ? data.stage.value : this.stage,
      statusMessage: data.statusMessage.present
          ? data.statusMessage.value
          : this.statusMessage,
      previewAssetIdsJson: data.previewAssetIdsJson.present
          ? data.previewAssetIdsJson.value
          : this.previewAssetIdsJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatchRow(')
          ..write('id: $id, ')
          ..write('sourceType: $sourceType, ')
          ..write('totalCount: $totalCount, ')
          ..write('processedCount: $processedCount, ')
          ..write('importedCount: $importedCount, ')
          ..write('skippedDuplicateCount: $skippedDuplicateCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('stage: $stage, ')
          ..write('statusMessage: $statusMessage, ')
          ..write('previewAssetIdsJson: $previewAssetIdsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourceType,
    totalCount,
    processedCount,
    importedCount,
    skippedDuplicateCount,
    failedCount,
    stage,
    statusMessage,
    previewAssetIdsJson,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportBatchRow &&
          other.id == this.id &&
          other.sourceType == this.sourceType &&
          other.totalCount == this.totalCount &&
          other.processedCount == this.processedCount &&
          other.importedCount == this.importedCount &&
          other.skippedDuplicateCount == this.skippedDuplicateCount &&
          other.failedCount == this.failedCount &&
          other.stage == this.stage &&
          other.statusMessage == this.statusMessage &&
          other.previewAssetIdsJson == this.previewAssetIdsJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ImportBatchesCompanion extends UpdateCompanion<ImportBatchRow> {
  final Value<String> id;
  final Value<String> sourceType;
  final Value<int> totalCount;
  final Value<int> processedCount;
  final Value<int> importedCount;
  final Value<int> skippedDuplicateCount;
  final Value<int> failedCount;
  final Value<String> stage;
  final Value<String> statusMessage;
  final Value<String> previewAssetIdsJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ImportBatchesCompanion({
    this.id = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.totalCount = const Value.absent(),
    this.processedCount = const Value.absent(),
    this.importedCount = const Value.absent(),
    this.skippedDuplicateCount = const Value.absent(),
    this.failedCount = const Value.absent(),
    this.stage = const Value.absent(),
    this.statusMessage = const Value.absent(),
    this.previewAssetIdsJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportBatchesCompanion.insert({
    required String id,
    required String sourceType,
    required int totalCount,
    required int processedCount,
    required int importedCount,
    required int skippedDuplicateCount,
    required int failedCount,
    required String stage,
    required String statusMessage,
    required String previewAssetIdsJson,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sourceType = Value(sourceType),
       totalCount = Value(totalCount),
       processedCount = Value(processedCount),
       importedCount = Value(importedCount),
       skippedDuplicateCount = Value(skippedDuplicateCount),
       failedCount = Value(failedCount),
       stage = Value(stage),
       statusMessage = Value(statusMessage),
       previewAssetIdsJson = Value(previewAssetIdsJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ImportBatchRow> custom({
    Expression<String>? id,
    Expression<String>? sourceType,
    Expression<int>? totalCount,
    Expression<int>? processedCount,
    Expression<int>? importedCount,
    Expression<int>? skippedDuplicateCount,
    Expression<int>? failedCount,
    Expression<String>? stage,
    Expression<String>? statusMessage,
    Expression<String>? previewAssetIdsJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceType != null) 'source_type': sourceType,
      if (totalCount != null) 'total_count': totalCount,
      if (processedCount != null) 'processed_count': processedCount,
      if (importedCount != null) 'imported_count': importedCount,
      if (skippedDuplicateCount != null)
        'skipped_duplicate_count': skippedDuplicateCount,
      if (failedCount != null) 'failed_count': failedCount,
      if (stage != null) 'stage': stage,
      if (statusMessage != null) 'status_message': statusMessage,
      if (previewAssetIdsJson != null)
        'preview_asset_ids_json': previewAssetIdsJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportBatchesCompanion copyWith({
    Value<String>? id,
    Value<String>? sourceType,
    Value<int>? totalCount,
    Value<int>? processedCount,
    Value<int>? importedCount,
    Value<int>? skippedDuplicateCount,
    Value<int>? failedCount,
    Value<String>? stage,
    Value<String>? statusMessage,
    Value<String>? previewAssetIdsJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ImportBatchesCompanion(
      id: id ?? this.id,
      sourceType: sourceType ?? this.sourceType,
      totalCount: totalCount ?? this.totalCount,
      processedCount: processedCount ?? this.processedCount,
      importedCount: importedCount ?? this.importedCount,
      skippedDuplicateCount:
          skippedDuplicateCount ?? this.skippedDuplicateCount,
      failedCount: failedCount ?? this.failedCount,
      stage: stage ?? this.stage,
      statusMessage: statusMessage ?? this.statusMessage,
      previewAssetIdsJson: previewAssetIdsJson ?? this.previewAssetIdsJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (totalCount.present) {
      map['total_count'] = Variable<int>(totalCount.value);
    }
    if (processedCount.present) {
      map['processed_count'] = Variable<int>(processedCount.value);
    }
    if (importedCount.present) {
      map['imported_count'] = Variable<int>(importedCount.value);
    }
    if (skippedDuplicateCount.present) {
      map['skipped_duplicate_count'] = Variable<int>(
        skippedDuplicateCount.value,
      );
    }
    if (failedCount.present) {
      map['failed_count'] = Variable<int>(failedCount.value);
    }
    if (stage.present) {
      map['stage'] = Variable<String>(stage.value);
    }
    if (statusMessage.present) {
      map['status_message'] = Variable<String>(statusMessage.value);
    }
    if (previewAssetIdsJson.present) {
      map['preview_asset_ids_json'] = Variable<String>(
        previewAssetIdsJson.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatchesCompanion(')
          ..write('id: $id, ')
          ..write('sourceType: $sourceType, ')
          ..write('totalCount: $totalCount, ')
          ..write('processedCount: $processedCount, ')
          ..write('importedCount: $importedCount, ')
          ..write('skippedDuplicateCount: $skippedDuplicateCount, ')
          ..write('failedCount: $failedCount, ')
          ..write('stage: $stage, ')
          ..write('statusMessage: $statusMessage, ')
          ..write('previewAssetIdsJson: $previewAssetIdsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProcessingJobsTable extends ProcessingJobs
    with TableInfo<$ProcessingJobsTable, ProcessingJob> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProcessingJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  @override
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES import_batches (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sourceAssetIdMeta = const VerificationMeta(
    'sourceAssetId',
  );
  @override
  late final GeneratedColumn<String> sourceAssetId = GeneratedColumn<String>(
    'source_asset_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assetPayloadJsonMeta = const VerificationMeta(
    'assetPayloadJson',
  );
  @override
  late final GeneratedColumn<String> assetPayloadJson = GeneratedColumn<String>(
    'asset_payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jobTypeMeta = const VerificationMeta(
    'jobType',
  );
  @override
  late final GeneratedColumn<String> jobType = GeneratedColumn<String>(
    'job_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptCountMeta = const VerificationMeta(
    'attemptCount',
  );
  @override
  late final GeneratedColumn<int> attemptCount = GeneratedColumn<int>(
    'attempt_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    batchId,
    sourceAssetId,
    assetPayloadJson,
    jobType,
    status,
    attemptCount,
    errorMessage,
    sortOrder,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'processing_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProcessingJob> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('source_asset_id')) {
      context.handle(
        _sourceAssetIdMeta,
        sourceAssetId.isAcceptableOrUnknown(
          data['source_asset_id']!,
          _sourceAssetIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceAssetIdMeta);
    }
    if (data.containsKey('asset_payload_json')) {
      context.handle(
        _assetPayloadJsonMeta,
        assetPayloadJson.isAcceptableOrUnknown(
          data['asset_payload_json']!,
          _assetPayloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assetPayloadJsonMeta);
    }
    if (data.containsKey('job_type')) {
      context.handle(
        _jobTypeMeta,
        jobType.isAcceptableOrUnknown(data['job_type']!, _jobTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_jobTypeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('attempt_count')) {
      context.handle(
        _attemptCountMeta,
        attemptCount.isAcceptableOrUnknown(
          data['attempt_count']!,
          _attemptCountMeta,
        ),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProcessingJob map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProcessingJob(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      )!,
      sourceAssetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_asset_id'],
      )!,
      assetPayloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}asset_payload_json'],
      )!,
      jobType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}job_type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attemptCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempt_count'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProcessingJobsTable createAlias(String alias) {
    return $ProcessingJobsTable(attachedDatabase, alias);
  }
}

class ProcessingJob extends DataClass implements Insertable<ProcessingJob> {
  final String id;
  final String batchId;
  final String sourceAssetId;
  final String assetPayloadJson;
  final String jobType;
  final String status;
  final int attemptCount;
  final String? errorMessage;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ProcessingJob({
    required this.id,
    required this.batchId,
    required this.sourceAssetId,
    required this.assetPayloadJson,
    required this.jobType,
    required this.status,
    required this.attemptCount,
    this.errorMessage,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['batch_id'] = Variable<String>(batchId);
    map['source_asset_id'] = Variable<String>(sourceAssetId);
    map['asset_payload_json'] = Variable<String>(assetPayloadJson);
    map['job_type'] = Variable<String>(jobType);
    map['status'] = Variable<String>(status);
    map['attempt_count'] = Variable<int>(attemptCount);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ProcessingJobsCompanion toCompanion(bool nullToAbsent) {
    return ProcessingJobsCompanion(
      id: Value(id),
      batchId: Value(batchId),
      sourceAssetId: Value(sourceAssetId),
      assetPayloadJson: Value(assetPayloadJson),
      jobType: Value(jobType),
      status: Value(status),
      attemptCount: Value(attemptCount),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProcessingJob.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProcessingJob(
      id: serializer.fromJson<String>(json['id']),
      batchId: serializer.fromJson<String>(json['batchId']),
      sourceAssetId: serializer.fromJson<String>(json['sourceAssetId']),
      assetPayloadJson: serializer.fromJson<String>(json['assetPayloadJson']),
      jobType: serializer.fromJson<String>(json['jobType']),
      status: serializer.fromJson<String>(json['status']),
      attemptCount: serializer.fromJson<int>(json['attemptCount']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'batchId': serializer.toJson<String>(batchId),
      'sourceAssetId': serializer.toJson<String>(sourceAssetId),
      'assetPayloadJson': serializer.toJson<String>(assetPayloadJson),
      'jobType': serializer.toJson<String>(jobType),
      'status': serializer.toJson<String>(status),
      'attemptCount': serializer.toJson<int>(attemptCount),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ProcessingJob copyWith({
    String? id,
    String? batchId,
    String? sourceAssetId,
    String? assetPayloadJson,
    String? jobType,
    String? status,
    int? attemptCount,
    Value<String?> errorMessage = const Value.absent(),
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ProcessingJob(
    id: id ?? this.id,
    batchId: batchId ?? this.batchId,
    sourceAssetId: sourceAssetId ?? this.sourceAssetId,
    assetPayloadJson: assetPayloadJson ?? this.assetPayloadJson,
    jobType: jobType ?? this.jobType,
    status: status ?? this.status,
    attemptCount: attemptCount ?? this.attemptCount,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ProcessingJob copyWithCompanion(ProcessingJobsCompanion data) {
    return ProcessingJob(
      id: data.id.present ? data.id.value : this.id,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      sourceAssetId: data.sourceAssetId.present
          ? data.sourceAssetId.value
          : this.sourceAssetId,
      assetPayloadJson: data.assetPayloadJson.present
          ? data.assetPayloadJson.value
          : this.assetPayloadJson,
      jobType: data.jobType.present ? data.jobType.value : this.jobType,
      status: data.status.present ? data.status.value : this.status,
      attemptCount: data.attemptCount.present
          ? data.attemptCount.value
          : this.attemptCount,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProcessingJob(')
          ..write('id: $id, ')
          ..write('batchId: $batchId, ')
          ..write('sourceAssetId: $sourceAssetId, ')
          ..write('assetPayloadJson: $assetPayloadJson, ')
          ..write('jobType: $jobType, ')
          ..write('status: $status, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    batchId,
    sourceAssetId,
    assetPayloadJson,
    jobType,
    status,
    attemptCount,
    errorMessage,
    sortOrder,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProcessingJob &&
          other.id == this.id &&
          other.batchId == this.batchId &&
          other.sourceAssetId == this.sourceAssetId &&
          other.assetPayloadJson == this.assetPayloadJson &&
          other.jobType == this.jobType &&
          other.status == this.status &&
          other.attemptCount == this.attemptCount &&
          other.errorMessage == this.errorMessage &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ProcessingJobsCompanion extends UpdateCompanion<ProcessingJob> {
  final Value<String> id;
  final Value<String> batchId;
  final Value<String> sourceAssetId;
  final Value<String> assetPayloadJson;
  final Value<String> jobType;
  final Value<String> status;
  final Value<int> attemptCount;
  final Value<String?> errorMessage;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ProcessingJobsCompanion({
    this.id = const Value.absent(),
    this.batchId = const Value.absent(),
    this.sourceAssetId = const Value.absent(),
    this.assetPayloadJson = const Value.absent(),
    this.jobType = const Value.absent(),
    this.status = const Value.absent(),
    this.attemptCount = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProcessingJobsCompanion.insert({
    required String id,
    required String batchId,
    required String sourceAssetId,
    required String assetPayloadJson,
    required String jobType,
    required String status,
    this.attemptCount = const Value.absent(),
    this.errorMessage = const Value.absent(),
    required int sortOrder,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       batchId = Value(batchId),
       sourceAssetId = Value(sourceAssetId),
       assetPayloadJson = Value(assetPayloadJson),
       jobType = Value(jobType),
       status = Value(status),
       sortOrder = Value(sortOrder),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProcessingJob> custom({
    Expression<String>? id,
    Expression<String>? batchId,
    Expression<String>? sourceAssetId,
    Expression<String>? assetPayloadJson,
    Expression<String>? jobType,
    Expression<String>? status,
    Expression<int>? attemptCount,
    Expression<String>? errorMessage,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (batchId != null) 'batch_id': batchId,
      if (sourceAssetId != null) 'source_asset_id': sourceAssetId,
      if (assetPayloadJson != null) 'asset_payload_json': assetPayloadJson,
      if (jobType != null) 'job_type': jobType,
      if (status != null) 'status': status,
      if (attemptCount != null) 'attempt_count': attemptCount,
      if (errorMessage != null) 'error_message': errorMessage,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProcessingJobsCompanion copyWith({
    Value<String>? id,
    Value<String>? batchId,
    Value<String>? sourceAssetId,
    Value<String>? assetPayloadJson,
    Value<String>? jobType,
    Value<String>? status,
    Value<int>? attemptCount,
    Value<String?>? errorMessage,
    Value<int>? sortOrder,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ProcessingJobsCompanion(
      id: id ?? this.id,
      batchId: batchId ?? this.batchId,
      sourceAssetId: sourceAssetId ?? this.sourceAssetId,
      assetPayloadJson: assetPayloadJson ?? this.assetPayloadJson,
      jobType: jobType ?? this.jobType,
      status: status ?? this.status,
      attemptCount: attemptCount ?? this.attemptCount,
      errorMessage: errorMessage ?? this.errorMessage,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (sourceAssetId.present) {
      map['source_asset_id'] = Variable<String>(sourceAssetId.value);
    }
    if (assetPayloadJson.present) {
      map['asset_payload_json'] = Variable<String>(assetPayloadJson.value);
    }
    if (jobType.present) {
      map['job_type'] = Variable<String>(jobType.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attemptCount.present) {
      map['attempt_count'] = Variable<int>(attemptCount.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProcessingJobsCompanion(')
          ..write('id: $id, ')
          ..write('batchId: $batchId, ')
          ..write('sourceAssetId: $sourceAssetId, ')
          ..write('assetPayloadJson: $assetPayloadJson, ')
          ..write('jobType: $jobType, ')
          ..write('status: $status, ')
          ..write('attemptCount: $attemptCount, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PeopleTable extends People with TableInfo<$PeopleTable, PeopleData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PeopleTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isHiddenMeta = const VerificationMeta(
    'isHidden',
  );
  @override
  late final GeneratedColumn<bool> isHidden = GeneratedColumn<bool>(
    'is_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _representativeFaceIdMeta =
      const VerificationMeta('representativeFaceId');
  @override
  late final GeneratedColumn<String> representativeFaceId =
      GeneratedColumn<String>(
        'representative_face_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    isHidden,
    representativeFaceId,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'people';
  @override
  VerificationContext validateIntegrity(
    Insertable<PeopleData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('is_hidden')) {
      context.handle(
        _isHiddenMeta,
        isHidden.isAcceptableOrUnknown(data['is_hidden']!, _isHiddenMeta),
      );
    }
    if (data.containsKey('representative_face_id')) {
      context.handle(
        _representativeFaceIdMeta,
        representativeFaceId.isAcceptableOrUnknown(
          data['representative_face_id']!,
          _representativeFaceIdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PeopleData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PeopleData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      isHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hidden'],
      )!,
      representativeFaceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}representative_face_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PeopleTable createAlias(String alias) {
    return $PeopleTable(attachedDatabase, alias);
  }
}

class PeopleData extends DataClass implements Insertable<PeopleData> {
  final String id;
  final String? displayName;
  final bool isHidden;
  final String? representativeFaceId;
  final DateTime createdAt;
  final DateTime updatedAt;
  const PeopleData({
    required this.id,
    this.displayName,
    required this.isHidden,
    this.representativeFaceId,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    map['is_hidden'] = Variable<bool>(isHidden);
    if (!nullToAbsent || representativeFaceId != null) {
      map['representative_face_id'] = Variable<String>(representativeFaceId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PeopleCompanion toCompanion(bool nullToAbsent) {
    return PeopleCompanion(
      id: Value(id),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      isHidden: Value(isHidden),
      representativeFaceId: representativeFaceId == null && nullToAbsent
          ? const Value.absent()
          : Value(representativeFaceId),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PeopleData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PeopleData(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      isHidden: serializer.fromJson<bool>(json['isHidden']),
      representativeFaceId: serializer.fromJson<String?>(
        json['representativeFaceId'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String?>(displayName),
      'isHidden': serializer.toJson<bool>(isHidden),
      'representativeFaceId': serializer.toJson<String?>(representativeFaceId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PeopleData copyWith({
    String? id,
    Value<String?> displayName = const Value.absent(),
    bool? isHidden,
    Value<String?> representativeFaceId = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => PeopleData(
    id: id ?? this.id,
    displayName: displayName.present ? displayName.value : this.displayName,
    isHidden: isHidden ?? this.isHidden,
    representativeFaceId: representativeFaceId.present
        ? representativeFaceId.value
        : this.representativeFaceId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PeopleData copyWithCompanion(PeopleCompanion data) {
    return PeopleData(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      isHidden: data.isHidden.present ? data.isHidden.value : this.isHidden,
      representativeFaceId: data.representativeFaceId.present
          ? data.representativeFaceId.value
          : this.representativeFaceId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PeopleData(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('isHidden: $isHidden, ')
          ..write('representativeFaceId: $representativeFaceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    isHidden,
    representativeFaceId,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PeopleData &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.isHidden == this.isHidden &&
          other.representativeFaceId == this.representativeFaceId &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class PeopleCompanion extends UpdateCompanion<PeopleData> {
  final Value<String> id;
  final Value<String?> displayName;
  final Value<bool> isHidden;
  final Value<String?> representativeFaceId;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PeopleCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.representativeFaceId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PeopleCompanion.insert({
    required String id,
    this.displayName = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.representativeFaceId = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<PeopleData> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<bool>? isHidden,
    Expression<String>? representativeFaceId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (isHidden != null) 'is_hidden': isHidden,
      if (representativeFaceId != null)
        'representative_face_id': representativeFaceId,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PeopleCompanion copyWith({
    Value<String>? id,
    Value<String?>? displayName,
    Value<bool>? isHidden,
    Value<String?>? representativeFaceId,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PeopleCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      isHidden: isHidden ?? this.isHidden,
      representativeFaceId: representativeFaceId ?? this.representativeFaceId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (isHidden.present) {
      map['is_hidden'] = Variable<bool>(isHidden.value);
    }
    if (representativeFaceId.present) {
      map['representative_face_id'] = Variable<String>(
        representativeFaceId.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PeopleCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('isHidden: $isHidden, ')
          ..write('representativeFaceId: $representativeFaceId, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DetectedFacesTable extends DetectedFaces
    with TableInfo<$DetectedFacesTable, DetectedFace> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DetectedFacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoIdMeta = const VerificationMeta(
    'photoId',
  );
  @override
  late final GeneratedColumn<String> photoId = GeneratedColumn<String>(
    'photo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES imported_photos (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _faceIndexMeta = const VerificationMeta(
    'faceIndex',
  );
  @override
  late final GeneratedColumn<int> faceIndex = GeneratedColumn<int>(
    'face_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _bboxLeftMeta = const VerificationMeta(
    'bboxLeft',
  );
  @override
  late final GeneratedColumn<double> bboxLeft = GeneratedColumn<double>(
    'bbox_left',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bboxTopMeta = const VerificationMeta(
    'bboxTop',
  );
  @override
  late final GeneratedColumn<double> bboxTop = GeneratedColumn<double>(
    'bbox_top',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bboxRightMeta = const VerificationMeta(
    'bboxRight',
  );
  @override
  late final GeneratedColumn<double> bboxRight = GeneratedColumn<double>(
    'bbox_right',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bboxBottomMeta = const VerificationMeta(
    'bboxBottom',
  );
  @override
  late final GeneratedColumn<double> bboxBottom = GeneratedColumn<double>(
    'bbox_bottom',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _landmarksJsonMeta = const VerificationMeta(
    'landmarksJson',
  );
  @override
  late final GeneratedColumn<String> landmarksJson = GeneratedColumn<String>(
    'landmarks_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _embeddingBlobMeta = const VerificationMeta(
    'embeddingBlob',
  );
  @override
  late final GeneratedColumn<Uint8List> embeddingBlob =
      GeneratedColumn<Uint8List>(
        'embedding_blob',
        aliasedName,
        true,
        type: DriftSqlType.blob,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _detectorVersionMeta = const VerificationMeta(
    'detectorVersion',
  );
  @override
  late final GeneratedColumn<String> detectorVersion = GeneratedColumn<String>(
    'detector_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _embeddingModelVersionMeta =
      const VerificationMeta('embeddingModelVersion');
  @override
  late final GeneratedColumn<String> embeddingModelVersion =
      GeneratedColumn<String>(
        'embedding_model_version',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    photoId,
    faceIndex,
    bboxLeft,
    bboxTop,
    bboxRight,
    bboxBottom,
    confidence,
    landmarksJson,
    embeddingBlob,
    detectorVersion,
    embeddingModelVersion,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'detected_faces';
  @override
  VerificationContext validateIntegrity(
    Insertable<DetectedFace> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('photo_id')) {
      context.handle(
        _photoIdMeta,
        photoId.isAcceptableOrUnknown(data['photo_id']!, _photoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_photoIdMeta);
    }
    if (data.containsKey('face_index')) {
      context.handle(
        _faceIndexMeta,
        faceIndex.isAcceptableOrUnknown(data['face_index']!, _faceIndexMeta),
      );
    }
    if (data.containsKey('bbox_left')) {
      context.handle(
        _bboxLeftMeta,
        bboxLeft.isAcceptableOrUnknown(data['bbox_left']!, _bboxLeftMeta),
      );
    } else if (isInserting) {
      context.missing(_bboxLeftMeta);
    }
    if (data.containsKey('bbox_top')) {
      context.handle(
        _bboxTopMeta,
        bboxTop.isAcceptableOrUnknown(data['bbox_top']!, _bboxTopMeta),
      );
    } else if (isInserting) {
      context.missing(_bboxTopMeta);
    }
    if (data.containsKey('bbox_right')) {
      context.handle(
        _bboxRightMeta,
        bboxRight.isAcceptableOrUnknown(data['bbox_right']!, _bboxRightMeta),
      );
    } else if (isInserting) {
      context.missing(_bboxRightMeta);
    }
    if (data.containsKey('bbox_bottom')) {
      context.handle(
        _bboxBottomMeta,
        bboxBottom.isAcceptableOrUnknown(data['bbox_bottom']!, _bboxBottomMeta),
      );
    } else if (isInserting) {
      context.missing(_bboxBottomMeta);
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_confidenceMeta);
    }
    if (data.containsKey('landmarks_json')) {
      context.handle(
        _landmarksJsonMeta,
        landmarksJson.isAcceptableOrUnknown(
          data['landmarks_json']!,
          _landmarksJsonMeta,
        ),
      );
    }
    if (data.containsKey('embedding_blob')) {
      context.handle(
        _embeddingBlobMeta,
        embeddingBlob.isAcceptableOrUnknown(
          data['embedding_blob']!,
          _embeddingBlobMeta,
        ),
      );
    }
    if (data.containsKey('detector_version')) {
      context.handle(
        _detectorVersionMeta,
        detectorVersion.isAcceptableOrUnknown(
          data['detector_version']!,
          _detectorVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_detectorVersionMeta);
    }
    if (data.containsKey('embedding_model_version')) {
      context.handle(
        _embeddingModelVersionMeta,
        embeddingModelVersion.isAcceptableOrUnknown(
          data['embedding_model_version']!,
          _embeddingModelVersionMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DetectedFace map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DetectedFace(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      photoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_id'],
      )!,
      faceIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}face_index'],
      )!,
      bboxLeft: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bbox_left'],
      )!,
      bboxTop: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bbox_top'],
      )!,
      bboxRight: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bbox_right'],
      )!,
      bboxBottom: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bbox_bottom'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      landmarksJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}landmarks_json'],
      ),
      embeddingBlob: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}embedding_blob'],
      ),
      detectorVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detector_version'],
      )!,
      embeddingModelVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}embedding_model_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DetectedFacesTable createAlias(String alias) {
    return $DetectedFacesTable(attachedDatabase, alias);
  }
}

class DetectedFace extends DataClass implements Insertable<DetectedFace> {
  final String id;
  final String photoId;
  final int faceIndex;
  final double bboxLeft;
  final double bboxTop;
  final double bboxRight;
  final double bboxBottom;
  final double confidence;
  final String? landmarksJson;
  final Uint8List? embeddingBlob;
  final String detectorVersion;
  final String embeddingModelVersion;
  final DateTime createdAt;
  const DetectedFace({
    required this.id,
    required this.photoId,
    required this.faceIndex,
    required this.bboxLeft,
    required this.bboxTop,
    required this.bboxRight,
    required this.bboxBottom,
    required this.confidence,
    this.landmarksJson,
    this.embeddingBlob,
    required this.detectorVersion,
    required this.embeddingModelVersion,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['photo_id'] = Variable<String>(photoId);
    map['face_index'] = Variable<int>(faceIndex);
    map['bbox_left'] = Variable<double>(bboxLeft);
    map['bbox_top'] = Variable<double>(bboxTop);
    map['bbox_right'] = Variable<double>(bboxRight);
    map['bbox_bottom'] = Variable<double>(bboxBottom);
    map['confidence'] = Variable<double>(confidence);
    if (!nullToAbsent || landmarksJson != null) {
      map['landmarks_json'] = Variable<String>(landmarksJson);
    }
    if (!nullToAbsent || embeddingBlob != null) {
      map['embedding_blob'] = Variable<Uint8List>(embeddingBlob);
    }
    map['detector_version'] = Variable<String>(detectorVersion);
    map['embedding_model_version'] = Variable<String>(embeddingModelVersion);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DetectedFacesCompanion toCompanion(bool nullToAbsent) {
    return DetectedFacesCompanion(
      id: Value(id),
      photoId: Value(photoId),
      faceIndex: Value(faceIndex),
      bboxLeft: Value(bboxLeft),
      bboxTop: Value(bboxTop),
      bboxRight: Value(bboxRight),
      bboxBottom: Value(bboxBottom),
      confidence: Value(confidence),
      landmarksJson: landmarksJson == null && nullToAbsent
          ? const Value.absent()
          : Value(landmarksJson),
      embeddingBlob: embeddingBlob == null && nullToAbsent
          ? const Value.absent()
          : Value(embeddingBlob),
      detectorVersion: Value(detectorVersion),
      embeddingModelVersion: Value(embeddingModelVersion),
      createdAt: Value(createdAt),
    );
  }

  factory DetectedFace.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DetectedFace(
      id: serializer.fromJson<String>(json['id']),
      photoId: serializer.fromJson<String>(json['photoId']),
      faceIndex: serializer.fromJson<int>(json['faceIndex']),
      bboxLeft: serializer.fromJson<double>(json['bboxLeft']),
      bboxTop: serializer.fromJson<double>(json['bboxTop']),
      bboxRight: serializer.fromJson<double>(json['bboxRight']),
      bboxBottom: serializer.fromJson<double>(json['bboxBottom']),
      confidence: serializer.fromJson<double>(json['confidence']),
      landmarksJson: serializer.fromJson<String?>(json['landmarksJson']),
      embeddingBlob: serializer.fromJson<Uint8List?>(json['embeddingBlob']),
      detectorVersion: serializer.fromJson<String>(json['detectorVersion']),
      embeddingModelVersion: serializer.fromJson<String>(
        json['embeddingModelVersion'],
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'photoId': serializer.toJson<String>(photoId),
      'faceIndex': serializer.toJson<int>(faceIndex),
      'bboxLeft': serializer.toJson<double>(bboxLeft),
      'bboxTop': serializer.toJson<double>(bboxTop),
      'bboxRight': serializer.toJson<double>(bboxRight),
      'bboxBottom': serializer.toJson<double>(bboxBottom),
      'confidence': serializer.toJson<double>(confidence),
      'landmarksJson': serializer.toJson<String?>(landmarksJson),
      'embeddingBlob': serializer.toJson<Uint8List?>(embeddingBlob),
      'detectorVersion': serializer.toJson<String>(detectorVersion),
      'embeddingModelVersion': serializer.toJson<String>(embeddingModelVersion),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DetectedFace copyWith({
    String? id,
    String? photoId,
    int? faceIndex,
    double? bboxLeft,
    double? bboxTop,
    double? bboxRight,
    double? bboxBottom,
    double? confidence,
    Value<String?> landmarksJson = const Value.absent(),
    Value<Uint8List?> embeddingBlob = const Value.absent(),
    String? detectorVersion,
    String? embeddingModelVersion,
    DateTime? createdAt,
  }) => DetectedFace(
    id: id ?? this.id,
    photoId: photoId ?? this.photoId,
    faceIndex: faceIndex ?? this.faceIndex,
    bboxLeft: bboxLeft ?? this.bboxLeft,
    bboxTop: bboxTop ?? this.bboxTop,
    bboxRight: bboxRight ?? this.bboxRight,
    bboxBottom: bboxBottom ?? this.bboxBottom,
    confidence: confidence ?? this.confidence,
    landmarksJson: landmarksJson.present
        ? landmarksJson.value
        : this.landmarksJson,
    embeddingBlob: embeddingBlob.present
        ? embeddingBlob.value
        : this.embeddingBlob,
    detectorVersion: detectorVersion ?? this.detectorVersion,
    embeddingModelVersion: embeddingModelVersion ?? this.embeddingModelVersion,
    createdAt: createdAt ?? this.createdAt,
  );
  DetectedFace copyWithCompanion(DetectedFacesCompanion data) {
    return DetectedFace(
      id: data.id.present ? data.id.value : this.id,
      photoId: data.photoId.present ? data.photoId.value : this.photoId,
      faceIndex: data.faceIndex.present ? data.faceIndex.value : this.faceIndex,
      bboxLeft: data.bboxLeft.present ? data.bboxLeft.value : this.bboxLeft,
      bboxTop: data.bboxTop.present ? data.bboxTop.value : this.bboxTop,
      bboxRight: data.bboxRight.present ? data.bboxRight.value : this.bboxRight,
      bboxBottom: data.bboxBottom.present
          ? data.bboxBottom.value
          : this.bboxBottom,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      landmarksJson: data.landmarksJson.present
          ? data.landmarksJson.value
          : this.landmarksJson,
      embeddingBlob: data.embeddingBlob.present
          ? data.embeddingBlob.value
          : this.embeddingBlob,
      detectorVersion: data.detectorVersion.present
          ? data.detectorVersion.value
          : this.detectorVersion,
      embeddingModelVersion: data.embeddingModelVersion.present
          ? data.embeddingModelVersion.value
          : this.embeddingModelVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DetectedFace(')
          ..write('id: $id, ')
          ..write('photoId: $photoId, ')
          ..write('faceIndex: $faceIndex, ')
          ..write('bboxLeft: $bboxLeft, ')
          ..write('bboxTop: $bboxTop, ')
          ..write('bboxRight: $bboxRight, ')
          ..write('bboxBottom: $bboxBottom, ')
          ..write('confidence: $confidence, ')
          ..write('landmarksJson: $landmarksJson, ')
          ..write('embeddingBlob: $embeddingBlob, ')
          ..write('detectorVersion: $detectorVersion, ')
          ..write('embeddingModelVersion: $embeddingModelVersion, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    photoId,
    faceIndex,
    bboxLeft,
    bboxTop,
    bboxRight,
    bboxBottom,
    confidence,
    landmarksJson,
    $driftBlobEquality.hash(embeddingBlob),
    detectorVersion,
    embeddingModelVersion,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DetectedFace &&
          other.id == this.id &&
          other.photoId == this.photoId &&
          other.faceIndex == this.faceIndex &&
          other.bboxLeft == this.bboxLeft &&
          other.bboxTop == this.bboxTop &&
          other.bboxRight == this.bboxRight &&
          other.bboxBottom == this.bboxBottom &&
          other.confidence == this.confidence &&
          other.landmarksJson == this.landmarksJson &&
          $driftBlobEquality.equals(other.embeddingBlob, this.embeddingBlob) &&
          other.detectorVersion == this.detectorVersion &&
          other.embeddingModelVersion == this.embeddingModelVersion &&
          other.createdAt == this.createdAt);
}

class DetectedFacesCompanion extends UpdateCompanion<DetectedFace> {
  final Value<String> id;
  final Value<String> photoId;
  final Value<int> faceIndex;
  final Value<double> bboxLeft;
  final Value<double> bboxTop;
  final Value<double> bboxRight;
  final Value<double> bboxBottom;
  final Value<double> confidence;
  final Value<String?> landmarksJson;
  final Value<Uint8List?> embeddingBlob;
  final Value<String> detectorVersion;
  final Value<String> embeddingModelVersion;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const DetectedFacesCompanion({
    this.id = const Value.absent(),
    this.photoId = const Value.absent(),
    this.faceIndex = const Value.absent(),
    this.bboxLeft = const Value.absent(),
    this.bboxTop = const Value.absent(),
    this.bboxRight = const Value.absent(),
    this.bboxBottom = const Value.absent(),
    this.confidence = const Value.absent(),
    this.landmarksJson = const Value.absent(),
    this.embeddingBlob = const Value.absent(),
    this.detectorVersion = const Value.absent(),
    this.embeddingModelVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DetectedFacesCompanion.insert({
    required String id,
    required String photoId,
    this.faceIndex = const Value.absent(),
    required double bboxLeft,
    required double bboxTop,
    required double bboxRight,
    required double bboxBottom,
    required double confidence,
    this.landmarksJson = const Value.absent(),
    this.embeddingBlob = const Value.absent(),
    required String detectorVersion,
    this.embeddingModelVersion = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       photoId = Value(photoId),
       bboxLeft = Value(bboxLeft),
       bboxTop = Value(bboxTop),
       bboxRight = Value(bboxRight),
       bboxBottom = Value(bboxBottom),
       confidence = Value(confidence),
       detectorVersion = Value(detectorVersion),
       createdAt = Value(createdAt);
  static Insertable<DetectedFace> custom({
    Expression<String>? id,
    Expression<String>? photoId,
    Expression<int>? faceIndex,
    Expression<double>? bboxLeft,
    Expression<double>? bboxTop,
    Expression<double>? bboxRight,
    Expression<double>? bboxBottom,
    Expression<double>? confidence,
    Expression<String>? landmarksJson,
    Expression<Uint8List>? embeddingBlob,
    Expression<String>? detectorVersion,
    Expression<String>? embeddingModelVersion,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (photoId != null) 'photo_id': photoId,
      if (faceIndex != null) 'face_index': faceIndex,
      if (bboxLeft != null) 'bbox_left': bboxLeft,
      if (bboxTop != null) 'bbox_top': bboxTop,
      if (bboxRight != null) 'bbox_right': bboxRight,
      if (bboxBottom != null) 'bbox_bottom': bboxBottom,
      if (confidence != null) 'confidence': confidence,
      if (landmarksJson != null) 'landmarks_json': landmarksJson,
      if (embeddingBlob != null) 'embedding_blob': embeddingBlob,
      if (detectorVersion != null) 'detector_version': detectorVersion,
      if (embeddingModelVersion != null)
        'embedding_model_version': embeddingModelVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DetectedFacesCompanion copyWith({
    Value<String>? id,
    Value<String>? photoId,
    Value<int>? faceIndex,
    Value<double>? bboxLeft,
    Value<double>? bboxTop,
    Value<double>? bboxRight,
    Value<double>? bboxBottom,
    Value<double>? confidence,
    Value<String?>? landmarksJson,
    Value<Uint8List?>? embeddingBlob,
    Value<String>? detectorVersion,
    Value<String>? embeddingModelVersion,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return DetectedFacesCompanion(
      id: id ?? this.id,
      photoId: photoId ?? this.photoId,
      faceIndex: faceIndex ?? this.faceIndex,
      bboxLeft: bboxLeft ?? this.bboxLeft,
      bboxTop: bboxTop ?? this.bboxTop,
      bboxRight: bboxRight ?? this.bboxRight,
      bboxBottom: bboxBottom ?? this.bboxBottom,
      confidence: confidence ?? this.confidence,
      landmarksJson: landmarksJson ?? this.landmarksJson,
      embeddingBlob: embeddingBlob ?? this.embeddingBlob,
      detectorVersion: detectorVersion ?? this.detectorVersion,
      embeddingModelVersion:
          embeddingModelVersion ?? this.embeddingModelVersion,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (photoId.present) {
      map['photo_id'] = Variable<String>(photoId.value);
    }
    if (faceIndex.present) {
      map['face_index'] = Variable<int>(faceIndex.value);
    }
    if (bboxLeft.present) {
      map['bbox_left'] = Variable<double>(bboxLeft.value);
    }
    if (bboxTop.present) {
      map['bbox_top'] = Variable<double>(bboxTop.value);
    }
    if (bboxRight.present) {
      map['bbox_right'] = Variable<double>(bboxRight.value);
    }
    if (bboxBottom.present) {
      map['bbox_bottom'] = Variable<double>(bboxBottom.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (landmarksJson.present) {
      map['landmarks_json'] = Variable<String>(landmarksJson.value);
    }
    if (embeddingBlob.present) {
      map['embedding_blob'] = Variable<Uint8List>(embeddingBlob.value);
    }
    if (detectorVersion.present) {
      map['detector_version'] = Variable<String>(detectorVersion.value);
    }
    if (embeddingModelVersion.present) {
      map['embedding_model_version'] = Variable<String>(
        embeddingModelVersion.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DetectedFacesCompanion(')
          ..write('id: $id, ')
          ..write('photoId: $photoId, ')
          ..write('faceIndex: $faceIndex, ')
          ..write('bboxLeft: $bboxLeft, ')
          ..write('bboxTop: $bboxTop, ')
          ..write('bboxRight: $bboxRight, ')
          ..write('bboxBottom: $bboxBottom, ')
          ..write('confidence: $confidence, ')
          ..write('landmarksJson: $landmarksJson, ')
          ..write('embeddingBlob: $embeddingBlob, ')
          ..write('detectorVersion: $detectorVersion, ')
          ..write('embeddingModelVersion: $embeddingModelVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FaceRecognitionResultsTable extends FaceRecognitionResults
    with TableInfo<$FaceRecognitionResultsTable, FaceRecognitionResult> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FaceRecognitionResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _faceIdMeta = const VerificationMeta('faceId');
  @override
  late final GeneratedColumn<String> faceId = GeneratedColumn<String>(
    'face_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES detected_faces (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _personIdMeta = const VerificationMeta(
    'personId',
  );
  @override
  late final GeneratedColumn<String> personId = GeneratedColumn<String>(
    'person_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES people (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _matchStatusMeta = const VerificationMeta(
    'matchStatus',
  );
  @override
  late final GeneratedColumn<String> matchStatus = GeneratedColumn<String>(
    'match_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assignmentSourceMeta = const VerificationMeta(
    'assignmentSource',
  );
  @override
  late final GeneratedColumn<String> assignmentSource = GeneratedColumn<String>(
    'assignment_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('user_confirmed'),
  );
  static const VerificationMeta _similarityScoreMeta = const VerificationMeta(
    'similarityScore',
  );
  @override
  late final GeneratedColumn<double> similarityScore = GeneratedColumn<double>(
    'similarity_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelVersionMeta = const VerificationMeta(
    'modelVersion',
  );
  @override
  late final GeneratedColumn<String> modelVersion = GeneratedColumn<String>(
    'model_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reviewedAtMeta = const VerificationMeta(
    'reviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
    'reviewed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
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
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    faceId,
    personId,
    matchStatus,
    assignmentSource,
    similarityScore,
    modelVersion,
    reviewedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'face_recognition_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<FaceRecognitionResult> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('face_id')) {
      context.handle(
        _faceIdMeta,
        faceId.isAcceptableOrUnknown(data['face_id']!, _faceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_faceIdMeta);
    }
    if (data.containsKey('person_id')) {
      context.handle(
        _personIdMeta,
        personId.isAcceptableOrUnknown(data['person_id']!, _personIdMeta),
      );
    }
    if (data.containsKey('match_status')) {
      context.handle(
        _matchStatusMeta,
        matchStatus.isAcceptableOrUnknown(
          data['match_status']!,
          _matchStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_matchStatusMeta);
    }
    if (data.containsKey('assignment_source')) {
      context.handle(
        _assignmentSourceMeta,
        assignmentSource.isAcceptableOrUnknown(
          data['assignment_source']!,
          _assignmentSourceMeta,
        ),
      );
    }
    if (data.containsKey('similarity_score')) {
      context.handle(
        _similarityScoreMeta,
        similarityScore.isAcceptableOrUnknown(
          data['similarity_score']!,
          _similarityScoreMeta,
        ),
      );
    }
    if (data.containsKey('model_version')) {
      context.handle(
        _modelVersionMeta,
        modelVersion.isAcceptableOrUnknown(
          data['model_version']!,
          _modelVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_modelVersionMeta);
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
        _reviewedAtMeta,
        reviewedAt.isAcceptableOrUnknown(data['reviewed_at']!, _reviewedAtMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FaceRecognitionResult map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FaceRecognitionResult(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      faceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}face_id'],
      )!,
      personId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}person_id'],
      ),
      matchStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}match_status'],
      )!,
      assignmentSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assignment_source'],
      )!,
      similarityScore: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}similarity_score'],
      ),
      modelVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_version'],
      )!,
      reviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reviewed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $FaceRecognitionResultsTable createAlias(String alias) {
    return $FaceRecognitionResultsTable(attachedDatabase, alias);
  }
}

class FaceRecognitionResult extends DataClass
    implements Insertable<FaceRecognitionResult> {
  final String id;
  final String faceId;
  final String? personId;
  final String matchStatus;
  final String assignmentSource;
  final double? similarityScore;
  final String modelVersion;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  const FaceRecognitionResult({
    required this.id,
    required this.faceId,
    this.personId,
    required this.matchStatus,
    required this.assignmentSource,
    this.similarityScore,
    required this.modelVersion,
    this.reviewedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['face_id'] = Variable<String>(faceId);
    if (!nullToAbsent || personId != null) {
      map['person_id'] = Variable<String>(personId);
    }
    map['match_status'] = Variable<String>(matchStatus);
    map['assignment_source'] = Variable<String>(assignmentSource);
    if (!nullToAbsent || similarityScore != null) {
      map['similarity_score'] = Variable<double>(similarityScore);
    }
    map['model_version'] = Variable<String>(modelVersion);
    if (!nullToAbsent || reviewedAt != null) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  FaceRecognitionResultsCompanion toCompanion(bool nullToAbsent) {
    return FaceRecognitionResultsCompanion(
      id: Value(id),
      faceId: Value(faceId),
      personId: personId == null && nullToAbsent
          ? const Value.absent()
          : Value(personId),
      matchStatus: Value(matchStatus),
      assignmentSource: Value(assignmentSource),
      similarityScore: similarityScore == null && nullToAbsent
          ? const Value.absent()
          : Value(similarityScore),
      modelVersion: Value(modelVersion),
      reviewedAt: reviewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewedAt),
      createdAt: Value(createdAt),
    );
  }

  factory FaceRecognitionResult.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FaceRecognitionResult(
      id: serializer.fromJson<String>(json['id']),
      faceId: serializer.fromJson<String>(json['faceId']),
      personId: serializer.fromJson<String?>(json['personId']),
      matchStatus: serializer.fromJson<String>(json['matchStatus']),
      assignmentSource: serializer.fromJson<String>(json['assignmentSource']),
      similarityScore: serializer.fromJson<double?>(json['similarityScore']),
      modelVersion: serializer.fromJson<String>(json['modelVersion']),
      reviewedAt: serializer.fromJson<DateTime?>(json['reviewedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'faceId': serializer.toJson<String>(faceId),
      'personId': serializer.toJson<String?>(personId),
      'matchStatus': serializer.toJson<String>(matchStatus),
      'assignmentSource': serializer.toJson<String>(assignmentSource),
      'similarityScore': serializer.toJson<double?>(similarityScore),
      'modelVersion': serializer.toJson<String>(modelVersion),
      'reviewedAt': serializer.toJson<DateTime?>(reviewedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  FaceRecognitionResult copyWith({
    String? id,
    String? faceId,
    Value<String?> personId = const Value.absent(),
    String? matchStatus,
    String? assignmentSource,
    Value<double?> similarityScore = const Value.absent(),
    String? modelVersion,
    Value<DateTime?> reviewedAt = const Value.absent(),
    DateTime? createdAt,
  }) => FaceRecognitionResult(
    id: id ?? this.id,
    faceId: faceId ?? this.faceId,
    personId: personId.present ? personId.value : this.personId,
    matchStatus: matchStatus ?? this.matchStatus,
    assignmentSource: assignmentSource ?? this.assignmentSource,
    similarityScore: similarityScore.present
        ? similarityScore.value
        : this.similarityScore,
    modelVersion: modelVersion ?? this.modelVersion,
    reviewedAt: reviewedAt.present ? reviewedAt.value : this.reviewedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  FaceRecognitionResult copyWithCompanion(
    FaceRecognitionResultsCompanion data,
  ) {
    return FaceRecognitionResult(
      id: data.id.present ? data.id.value : this.id,
      faceId: data.faceId.present ? data.faceId.value : this.faceId,
      personId: data.personId.present ? data.personId.value : this.personId,
      matchStatus: data.matchStatus.present
          ? data.matchStatus.value
          : this.matchStatus,
      assignmentSource: data.assignmentSource.present
          ? data.assignmentSource.value
          : this.assignmentSource,
      similarityScore: data.similarityScore.present
          ? data.similarityScore.value
          : this.similarityScore,
      modelVersion: data.modelVersion.present
          ? data.modelVersion.value
          : this.modelVersion,
      reviewedAt: data.reviewedAt.present
          ? data.reviewedAt.value
          : this.reviewedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FaceRecognitionResult(')
          ..write('id: $id, ')
          ..write('faceId: $faceId, ')
          ..write('personId: $personId, ')
          ..write('matchStatus: $matchStatus, ')
          ..write('assignmentSource: $assignmentSource, ')
          ..write('similarityScore: $similarityScore, ')
          ..write('modelVersion: $modelVersion, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    faceId,
    personId,
    matchStatus,
    assignmentSource,
    similarityScore,
    modelVersion,
    reviewedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FaceRecognitionResult &&
          other.id == this.id &&
          other.faceId == this.faceId &&
          other.personId == this.personId &&
          other.matchStatus == this.matchStatus &&
          other.assignmentSource == this.assignmentSource &&
          other.similarityScore == this.similarityScore &&
          other.modelVersion == this.modelVersion &&
          other.reviewedAt == this.reviewedAt &&
          other.createdAt == this.createdAt);
}

class FaceRecognitionResultsCompanion
    extends UpdateCompanion<FaceRecognitionResult> {
  final Value<String> id;
  final Value<String> faceId;
  final Value<String?> personId;
  final Value<String> matchStatus;
  final Value<String> assignmentSource;
  final Value<double?> similarityScore;
  final Value<String> modelVersion;
  final Value<DateTime?> reviewedAt;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const FaceRecognitionResultsCompanion({
    this.id = const Value.absent(),
    this.faceId = const Value.absent(),
    this.personId = const Value.absent(),
    this.matchStatus = const Value.absent(),
    this.assignmentSource = const Value.absent(),
    this.similarityScore = const Value.absent(),
    this.modelVersion = const Value.absent(),
    this.reviewedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FaceRecognitionResultsCompanion.insert({
    required String id,
    required String faceId,
    this.personId = const Value.absent(),
    required String matchStatus,
    this.assignmentSource = const Value.absent(),
    this.similarityScore = const Value.absent(),
    required String modelVersion,
    this.reviewedAt = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       faceId = Value(faceId),
       matchStatus = Value(matchStatus),
       modelVersion = Value(modelVersion),
       createdAt = Value(createdAt);
  static Insertable<FaceRecognitionResult> custom({
    Expression<String>? id,
    Expression<String>? faceId,
    Expression<String>? personId,
    Expression<String>? matchStatus,
    Expression<String>? assignmentSource,
    Expression<double>? similarityScore,
    Expression<String>? modelVersion,
    Expression<DateTime>? reviewedAt,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (faceId != null) 'face_id': faceId,
      if (personId != null) 'person_id': personId,
      if (matchStatus != null) 'match_status': matchStatus,
      if (assignmentSource != null) 'assignment_source': assignmentSource,
      if (similarityScore != null) 'similarity_score': similarityScore,
      if (modelVersion != null) 'model_version': modelVersion,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FaceRecognitionResultsCompanion copyWith({
    Value<String>? id,
    Value<String>? faceId,
    Value<String?>? personId,
    Value<String>? matchStatus,
    Value<String>? assignmentSource,
    Value<double?>? similarityScore,
    Value<String>? modelVersion,
    Value<DateTime?>? reviewedAt,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return FaceRecognitionResultsCompanion(
      id: id ?? this.id,
      faceId: faceId ?? this.faceId,
      personId: personId ?? this.personId,
      matchStatus: matchStatus ?? this.matchStatus,
      assignmentSource: assignmentSource ?? this.assignmentSource,
      similarityScore: similarityScore ?? this.similarityScore,
      modelVersion: modelVersion ?? this.modelVersion,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (faceId.present) {
      map['face_id'] = Variable<String>(faceId.value);
    }
    if (personId.present) {
      map['person_id'] = Variable<String>(personId.value);
    }
    if (matchStatus.present) {
      map['match_status'] = Variable<String>(matchStatus.value);
    }
    if (assignmentSource.present) {
      map['assignment_source'] = Variable<String>(assignmentSource.value);
    }
    if (similarityScore.present) {
      map['similarity_score'] = Variable<double>(similarityScore.value);
    }
    if (modelVersion.present) {
      map['model_version'] = Variable<String>(modelVersion.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FaceRecognitionResultsCompanion(')
          ..write('id: $id, ')
          ..write('faceId: $faceId, ')
          ..write('personId: $personId, ')
          ..write('matchStatus: $matchStatus, ')
          ..write('assignmentSource: $assignmentSource, ')
          ..write('similarityScore: $similarityScore, ')
          ..write('modelVersion: $modelVersion, ')
          ..write('reviewedAt: $reviewedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhotoAiStatesTable extends PhotoAiStates
    with TableInfo<$PhotoAiStatesTable, PhotoAiStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhotoAiStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _photoIdMeta = const VerificationMeta(
    'photoId',
  );
  @override
  late final GeneratedColumn<String> photoId = GeneratedColumn<String>(
    'photo_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES imported_photos (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _faceCountMeta = const VerificationMeta(
    'faceCount',
  );
  @override
  late final GeneratedColumn<int> faceCount = GeneratedColumn<int>(
    'face_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _detectorVersionMeta = const VerificationMeta(
    'detectorVersion',
  );
  @override
  late final GeneratedColumn<String> detectorVersion = GeneratedColumn<String>(
    'detector_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _embeddingModelVersionMeta =
      const VerificationMeta('embeddingModelVersion');
  @override
  late final GeneratedColumn<String> embeddingModelVersion =
      GeneratedColumn<String>(
        'embedding_model_version',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    photoId,
    status,
    faceCount,
    detectorVersion,
    embeddingModelVersion,
    errorMessage,
    startedAt,
    completedAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'photo_ai_states';
  @override
  VerificationContext validateIntegrity(
    Insertable<PhotoAiStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('photo_id')) {
      context.handle(
        _photoIdMeta,
        photoId.isAcceptableOrUnknown(data['photo_id']!, _photoIdMeta),
      );
    } else if (isInserting) {
      context.missing(_photoIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('face_count')) {
      context.handle(
        _faceCountMeta,
        faceCount.isAcceptableOrUnknown(data['face_count']!, _faceCountMeta),
      );
    }
    if (data.containsKey('detector_version')) {
      context.handle(
        _detectorVersionMeta,
        detectorVersion.isAcceptableOrUnknown(
          data['detector_version']!,
          _detectorVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_detectorVersionMeta);
    }
    if (data.containsKey('embedding_model_version')) {
      context.handle(
        _embeddingModelVersionMeta,
        embeddingModelVersion.isAcceptableOrUnknown(
          data['embedding_model_version']!,
          _embeddingModelVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_embeddingModelVersionMeta);
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {photoId};
  @override
  PhotoAiStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhotoAiStateRow(
      photoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      faceCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}face_count'],
      )!,
      detectorVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detector_version'],
      )!,
      embeddingModelVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}embedding_model_version'],
      )!,
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PhotoAiStatesTable createAlias(String alias) {
    return $PhotoAiStatesTable(attachedDatabase, alias);
  }
}

class PhotoAiStateRow extends DataClass implements Insertable<PhotoAiStateRow> {
  final String photoId;
  final String status;
  final int faceCount;
  final String detectorVersion;
  final String embeddingModelVersion;
  final String? errorMessage;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime updatedAt;
  const PhotoAiStateRow({
    required this.photoId,
    required this.status,
    required this.faceCount,
    required this.detectorVersion,
    required this.embeddingModelVersion,
    this.errorMessage,
    this.startedAt,
    this.completedAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['photo_id'] = Variable<String>(photoId);
    map['status'] = Variable<String>(status);
    map['face_count'] = Variable<int>(faceCount);
    map['detector_version'] = Variable<String>(detectorVersion);
    map['embedding_model_version'] = Variable<String>(embeddingModelVersion);
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    if (!nullToAbsent || startedAt != null) {
      map['started_at'] = Variable<DateTime>(startedAt);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PhotoAiStatesCompanion toCompanion(bool nullToAbsent) {
    return PhotoAiStatesCompanion(
      photoId: Value(photoId),
      status: Value(status),
      faceCount: Value(faceCount),
      detectorVersion: Value(detectorVersion),
      embeddingModelVersion: Value(embeddingModelVersion),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      startedAt: startedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAt),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory PhotoAiStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhotoAiStateRow(
      photoId: serializer.fromJson<String>(json['photoId']),
      status: serializer.fromJson<String>(json['status']),
      faceCount: serializer.fromJson<int>(json['faceCount']),
      detectorVersion: serializer.fromJson<String>(json['detectorVersion']),
      embeddingModelVersion: serializer.fromJson<String>(
        json['embeddingModelVersion'],
      ),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      startedAt: serializer.fromJson<DateTime?>(json['startedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'photoId': serializer.toJson<String>(photoId),
      'status': serializer.toJson<String>(status),
      'faceCount': serializer.toJson<int>(faceCount),
      'detectorVersion': serializer.toJson<String>(detectorVersion),
      'embeddingModelVersion': serializer.toJson<String>(embeddingModelVersion),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'startedAt': serializer.toJson<DateTime?>(startedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PhotoAiStateRow copyWith({
    String? photoId,
    String? status,
    int? faceCount,
    String? detectorVersion,
    String? embeddingModelVersion,
    Value<String?> errorMessage = const Value.absent(),
    Value<DateTime?> startedAt = const Value.absent(),
    Value<DateTime?> completedAt = const Value.absent(),
    DateTime? updatedAt,
  }) => PhotoAiStateRow(
    photoId: photoId ?? this.photoId,
    status: status ?? this.status,
    faceCount: faceCount ?? this.faceCount,
    detectorVersion: detectorVersion ?? this.detectorVersion,
    embeddingModelVersion: embeddingModelVersion ?? this.embeddingModelVersion,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    startedAt: startedAt.present ? startedAt.value : this.startedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PhotoAiStateRow copyWithCompanion(PhotoAiStatesCompanion data) {
    return PhotoAiStateRow(
      photoId: data.photoId.present ? data.photoId.value : this.photoId,
      status: data.status.present ? data.status.value : this.status,
      faceCount: data.faceCount.present ? data.faceCount.value : this.faceCount,
      detectorVersion: data.detectorVersion.present
          ? data.detectorVersion.value
          : this.detectorVersion,
      embeddingModelVersion: data.embeddingModelVersion.present
          ? data.embeddingModelVersion.value
          : this.embeddingModelVersion,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      completedAt: data.completedAt.present
          ? data.completedAt.value
          : this.completedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhotoAiStateRow(')
          ..write('photoId: $photoId, ')
          ..write('status: $status, ')
          ..write('faceCount: $faceCount, ')
          ..write('detectorVersion: $detectorVersion, ')
          ..write('embeddingModelVersion: $embeddingModelVersion, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    photoId,
    status,
    faceCount,
    detectorVersion,
    embeddingModelVersion,
    errorMessage,
    startedAt,
    completedAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhotoAiStateRow &&
          other.photoId == this.photoId &&
          other.status == this.status &&
          other.faceCount == this.faceCount &&
          other.detectorVersion == this.detectorVersion &&
          other.embeddingModelVersion == this.embeddingModelVersion &&
          other.errorMessage == this.errorMessage &&
          other.startedAt == this.startedAt &&
          other.completedAt == this.completedAt &&
          other.updatedAt == this.updatedAt);
}

class PhotoAiStatesCompanion extends UpdateCompanion<PhotoAiStateRow> {
  final Value<String> photoId;
  final Value<String> status;
  final Value<int> faceCount;
  final Value<String> detectorVersion;
  final Value<String> embeddingModelVersion;
  final Value<String?> errorMessage;
  final Value<DateTime?> startedAt;
  final Value<DateTime?> completedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const PhotoAiStatesCompanion({
    this.photoId = const Value.absent(),
    this.status = const Value.absent(),
    this.faceCount = const Value.absent(),
    this.detectorVersion = const Value.absent(),
    this.embeddingModelVersion = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PhotoAiStatesCompanion.insert({
    required String photoId,
    required String status,
    this.faceCount = const Value.absent(),
    required String detectorVersion,
    required String embeddingModelVersion,
    this.errorMessage = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : photoId = Value(photoId),
       status = Value(status),
       detectorVersion = Value(detectorVersion),
       embeddingModelVersion = Value(embeddingModelVersion),
       updatedAt = Value(updatedAt);
  static Insertable<PhotoAiStateRow> custom({
    Expression<String>? photoId,
    Expression<String>? status,
    Expression<int>? faceCount,
    Expression<String>? detectorVersion,
    Expression<String>? embeddingModelVersion,
    Expression<String>? errorMessage,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? completedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (photoId != null) 'photo_id': photoId,
      if (status != null) 'status': status,
      if (faceCount != null) 'face_count': faceCount,
      if (detectorVersion != null) 'detector_version': detectorVersion,
      if (embeddingModelVersion != null)
        'embedding_model_version': embeddingModelVersion,
      if (errorMessage != null) 'error_message': errorMessage,
      if (startedAt != null) 'started_at': startedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PhotoAiStatesCompanion copyWith({
    Value<String>? photoId,
    Value<String>? status,
    Value<int>? faceCount,
    Value<String>? detectorVersion,
    Value<String>? embeddingModelVersion,
    Value<String?>? errorMessage,
    Value<DateTime?>? startedAt,
    Value<DateTime?>? completedAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return PhotoAiStatesCompanion(
      photoId: photoId ?? this.photoId,
      status: status ?? this.status,
      faceCount: faceCount ?? this.faceCount,
      detectorVersion: detectorVersion ?? this.detectorVersion,
      embeddingModelVersion:
          embeddingModelVersion ?? this.embeddingModelVersion,
      errorMessage: errorMessage ?? this.errorMessage,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (photoId.present) {
      map['photo_id'] = Variable<String>(photoId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (faceCount.present) {
      map['face_count'] = Variable<int>(faceCount.value);
    }
    if (detectorVersion.present) {
      map['detector_version'] = Variable<String>(detectorVersion.value);
    }
    if (embeddingModelVersion.present) {
      map['embedding_model_version'] = Variable<String>(
        embeddingModelVersion.value,
      );
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhotoAiStatesCompanion(')
          ..write('photoId: $photoId, ')
          ..write('status: $status, ')
          ..write('faceCount: $faceCount, ')
          ..write('detectorVersion: $detectorVersion, ')
          ..write('embeddingModelVersion: $embeddingModelVersion, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ImportedPhotosTable importedPhotos = $ImportedPhotosTable(this);
  late final $ImportBatchesTable importBatches = $ImportBatchesTable(this);
  late final $ProcessingJobsTable processingJobs = $ProcessingJobsTable(this);
  late final $PeopleTable people = $PeopleTable(this);
  late final $DetectedFacesTable detectedFaces = $DetectedFacesTable(this);
  late final $FaceRecognitionResultsTable faceRecognitionResults =
      $FaceRecognitionResultsTable(this);
  late final $PhotoAiStatesTable photoAiStates = $PhotoAiStatesTable(this);
  late final Index idxImportedPhotosCaptured = Index(
    'idx_imported_photos_captured',
    'CREATE INDEX idx_imported_photos_captured ON imported_photos (captured_at)',
  );
  late final Index idxImportedPhotosStatus = Index(
    'idx_imported_photos_status',
    'CREATE INDEX idx_imported_photos_status ON imported_photos (processing_status)',
  );
  late final Index idxProcessingJobsBatchStatus = Index(
    'idx_processing_jobs_batch_status',
    'CREATE INDEX idx_processing_jobs_batch_status ON processing_jobs (batch_id, status, sort_order)',
  );
  late final Index idxDetectedFacesPhoto = Index(
    'idx_detected_faces_photo',
    'CREATE INDEX idx_detected_faces_photo ON detected_faces (photo_id)',
  );
  late final Index idxFaceResultsPerson = Index(
    'idx_face_results_person',
    'CREATE INDEX idx_face_results_person ON face_recognition_results (person_id)',
  );
  late final Index idxFaceResultsStatus = Index(
    'idx_face_results_status',
    'CREATE INDEX idx_face_results_status ON face_recognition_results (match_status)',
  );
  late final Index idxPhotoAiStatesStatus = Index(
    'idx_photo_ai_states_status',
    'CREATE INDEX idx_photo_ai_states_status ON photo_ai_states (status)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    importedPhotos,
    importBatches,
    processingJobs,
    people,
    detectedFaces,
    faceRecognitionResults,
    photoAiStates,
    idxImportedPhotosCaptured,
    idxImportedPhotosStatus,
    idxProcessingJobsBatchStatus,
    idxDetectedFacesPhoto,
    idxFaceResultsPerson,
    idxFaceResultsStatus,
    idxPhotoAiStatesStatus,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'import_batches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('processing_jobs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'imported_photos',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('detected_faces', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'detected_faces',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('face_recognition_results', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'people',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('face_recognition_results', kind: UpdateKind.update),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'imported_photos',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('photo_ai_states', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ImportedPhotosTableCreateCompanionBuilder =
    ImportedPhotosCompanion Function({
      required String id,
      required String sourceAssetId,
      required String sourceType,
      required String displayName,
      required DateTime capturedAt,
      required int width,
      required int height,
      Value<String?> thumbnailPath,
      Value<String?> sourceReference,
      Value<bool> isLimitedAccess,
      required DateTime importedAt,
      required String processingStatus,
      Value<String?> lastError,
      Value<int> rowid,
    });
typedef $$ImportedPhotosTableUpdateCompanionBuilder =
    ImportedPhotosCompanion Function({
      Value<String> id,
      Value<String> sourceAssetId,
      Value<String> sourceType,
      Value<String> displayName,
      Value<DateTime> capturedAt,
      Value<int> width,
      Value<int> height,
      Value<String?> thumbnailPath,
      Value<String?> sourceReference,
      Value<bool> isLimitedAccess,
      Value<DateTime> importedAt,
      Value<String> processingStatus,
      Value<String?> lastError,
      Value<int> rowid,
    });

final class $$ImportedPhotosTableReferences
    extends
        BaseReferences<_$AppDatabase, $ImportedPhotosTable, ImportedPhotoRow> {
  $$ImportedPhotosTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$DetectedFacesTable, List<DetectedFace>>
  _detectedFacesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.detectedFaces,
    aliasName: 'imported_photos__id__detected_faces__photo_id',
  );

  $$DetectedFacesTableProcessedTableManager get detectedFacesRefs {
    final manager = $$DetectedFacesTableTableManager(
      $_db,
      $_db.detectedFaces,
    ).filter((f) => f.photoId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_detectedFacesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PhotoAiStatesTable, List<PhotoAiStateRow>>
  _photoAiStatesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.photoAiStates,
    aliasName: 'imported_photos__id__photo_ai_states__photo_id',
  );

  $$PhotoAiStatesTableProcessedTableManager get photoAiStatesRefs {
    final manager = $$PhotoAiStatesTableTableManager(
      $_db,
      $_db.photoAiStates,
    ).filter((f) => f.photoId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_photoAiStatesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ImportedPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $ImportedPhotosTable> {
  $$ImportedPhotosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceAssetId => $composableBuilder(
    column: $table.sourceAssetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceReference => $composableBuilder(
    column: $table.sourceReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isLimitedAccess => $composableBuilder(
    column: $table.isLimitedAccess,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get processingStatus => $composableBuilder(
    column: $table.processingStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> detectedFacesRefs(
    Expression<bool> Function($$DetectedFacesTableFilterComposer f) f,
  ) {
    final $$DetectedFacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.detectedFaces,
      getReferencedColumn: (t) => t.photoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DetectedFacesTableFilterComposer(
            $db: $db,
            $table: $db.detectedFaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> photoAiStatesRefs(
    Expression<bool> Function($$PhotoAiStatesTableFilterComposer f) f,
  ) {
    final $$PhotoAiStatesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.photoAiStates,
      getReferencedColumn: (t) => t.photoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhotoAiStatesTableFilterComposer(
            $db: $db,
            $table: $db.photoAiStates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ImportedPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $ImportedPhotosTable> {
  $$ImportedPhotosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceAssetId => $composableBuilder(
    column: $table.sourceAssetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get width => $composableBuilder(
    column: $table.width,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get height => $composableBuilder(
    column: $table.height,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceReference => $composableBuilder(
    column: $table.sourceReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isLimitedAccess => $composableBuilder(
    column: $table.isLimitedAccess,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get processingStatus => $composableBuilder(
    column: $table.processingStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ImportedPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $ImportedPhotosTable> {
  $$ImportedPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceAssetId => $composableBuilder(
    column: $table.sourceAssetId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get width =>
      $composableBuilder(column: $table.width, builder: (column) => column);

  GeneratedColumn<int> get height =>
      $composableBuilder(column: $table.height, builder: (column) => column);

  GeneratedColumn<String> get thumbnailPath => $composableBuilder(
    column: $table.thumbnailPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceReference => $composableBuilder(
    column: $table.sourceReference,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isLimitedAccess => $composableBuilder(
    column: $table.isLimitedAccess,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get processingStatus => $composableBuilder(
    column: $table.processingStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  Expression<T> detectedFacesRefs<T extends Object>(
    Expression<T> Function($$DetectedFacesTableAnnotationComposer a) f,
  ) {
    final $$DetectedFacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.detectedFaces,
      getReferencedColumn: (t) => t.photoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DetectedFacesTableAnnotationComposer(
            $db: $db,
            $table: $db.detectedFaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> photoAiStatesRefs<T extends Object>(
    Expression<T> Function($$PhotoAiStatesTableAnnotationComposer a) f,
  ) {
    final $$PhotoAiStatesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.photoAiStates,
      getReferencedColumn: (t) => t.photoId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PhotoAiStatesTableAnnotationComposer(
            $db: $db,
            $table: $db.photoAiStates,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ImportedPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ImportedPhotosTable,
          ImportedPhotoRow,
          $$ImportedPhotosTableFilterComposer,
          $$ImportedPhotosTableOrderingComposer,
          $$ImportedPhotosTableAnnotationComposer,
          $$ImportedPhotosTableCreateCompanionBuilder,
          $$ImportedPhotosTableUpdateCompanionBuilder,
          (ImportedPhotoRow, $$ImportedPhotosTableReferences),
          ImportedPhotoRow,
          PrefetchHooks Function({
            bool detectedFacesRefs,
            bool photoAiStatesRefs,
          })
        > {
  $$ImportedPhotosTableTableManager(
    _$AppDatabase db,
    $ImportedPhotosTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ImportedPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ImportedPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ImportedPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sourceAssetId = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<DateTime> capturedAt = const Value.absent(),
                Value<int> width = const Value.absent(),
                Value<int> height = const Value.absent(),
                Value<String?> thumbnailPath = const Value.absent(),
                Value<String?> sourceReference = const Value.absent(),
                Value<bool> isLimitedAccess = const Value.absent(),
                Value<DateTime> importedAt = const Value.absent(),
                Value<String> processingStatus = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImportedPhotosCompanion(
                id: id,
                sourceAssetId: sourceAssetId,
                sourceType: sourceType,
                displayName: displayName,
                capturedAt: capturedAt,
                width: width,
                height: height,
                thumbnailPath: thumbnailPath,
                sourceReference: sourceReference,
                isLimitedAccess: isLimitedAccess,
                importedAt: importedAt,
                processingStatus: processingStatus,
                lastError: lastError,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sourceAssetId,
                required String sourceType,
                required String displayName,
                required DateTime capturedAt,
                required int width,
                required int height,
                Value<String?> thumbnailPath = const Value.absent(),
                Value<String?> sourceReference = const Value.absent(),
                Value<bool> isLimitedAccess = const Value.absent(),
                required DateTime importedAt,
                required String processingStatus,
                Value<String?> lastError = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImportedPhotosCompanion.insert(
                id: id,
                sourceAssetId: sourceAssetId,
                sourceType: sourceType,
                displayName: displayName,
                capturedAt: capturedAt,
                width: width,
                height: height,
                thumbnailPath: thumbnailPath,
                sourceReference: sourceReference,
                isLimitedAccess: isLimitedAccess,
                importedAt: importedAt,
                processingStatus: processingStatus,
                lastError: lastError,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ImportedPhotosTable, ImportedPhotoRow>(table),
                  $$ImportedPhotosTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({detectedFacesRefs = false, photoAiStatesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (detectedFacesRefs) db.detectedFaces,
                    if (photoAiStatesRefs) db.photoAiStates,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (detectedFacesRefs)
                        await $_getPrefetchedDataByColumns<
                          ImportedPhotoRow,
                          $ImportedPhotosTable,
                          DetectedFace,
                          $DetectedFacesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ImportedPhotosTableReferences
                              ._detectedFacesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ImportedPhotosTableReferences(
                                db,
                                table,
                                p0,
                              ).detectedFacesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'photo_id',
                          typedResults: items,
                        ),
                      if (photoAiStatesRefs)
                        await $_getPrefetchedDataByColumns<
                          ImportedPhotoRow,
                          $ImportedPhotosTable,
                          PhotoAiStateRow,
                          $PhotoAiStatesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ImportedPhotosTableReferences
                              ._photoAiStatesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ImportedPhotosTableReferences(
                                db,
                                table,
                                p0,
                              ).photoAiStatesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'photo_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ImportedPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ImportedPhotosTable,
      ImportedPhotoRow,
      $$ImportedPhotosTableFilterComposer,
      $$ImportedPhotosTableOrderingComposer,
      $$ImportedPhotosTableAnnotationComposer,
      $$ImportedPhotosTableCreateCompanionBuilder,
      $$ImportedPhotosTableUpdateCompanionBuilder,
      (ImportedPhotoRow, $$ImportedPhotosTableReferences),
      ImportedPhotoRow,
      PrefetchHooks Function({bool detectedFacesRefs, bool photoAiStatesRefs})
    >;
typedef $$ImportBatchesTableCreateCompanionBuilder =
    ImportBatchesCompanion Function({
      required String id,
      required String sourceType,
      required int totalCount,
      required int processedCount,
      required int importedCount,
      required int skippedDuplicateCount,
      required int failedCount,
      required String stage,
      required String statusMessage,
      required String previewAssetIdsJson,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ImportBatchesTableUpdateCompanionBuilder =
    ImportBatchesCompanion Function({
      Value<String> id,
      Value<String> sourceType,
      Value<int> totalCount,
      Value<int> processedCount,
      Value<int> importedCount,
      Value<int> skippedDuplicateCount,
      Value<int> failedCount,
      Value<String> stage,
      Value<String> statusMessage,
      Value<String> previewAssetIdsJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ImportBatchesTableReferences
    extends BaseReferences<_$AppDatabase, $ImportBatchesTable, ImportBatchRow> {
  $$ImportBatchesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ProcessingJobsTable, List<ProcessingJob>>
  _processingJobsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.processingJobs,
    aliasName: 'import_batches__id__processing_jobs__batch_id',
  );

  $$ProcessingJobsTableProcessedTableManager get processingJobsRefs {
    final manager = $$ProcessingJobsTableTableManager(
      $_db,
      $_db.processingJobs,
    ).filter((f) => f.batchId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_processingJobsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ImportBatchesTableFilterComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get processedCount => $composableBuilder(
    column: $table.processedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get importedCount => $composableBuilder(
    column: $table.importedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get skippedDuplicateCount => $composableBuilder(
    column: $table.skippedDuplicateCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusMessage => $composableBuilder(
    column: $table.statusMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get previewAssetIdsJson => $composableBuilder(
    column: $table.previewAssetIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> processingJobsRefs(
    Expression<bool> Function($$ProcessingJobsTableFilterComposer f) f,
  ) {
    final $$ProcessingJobsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.processingJobs,
      getReferencedColumn: (t) => t.batchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProcessingJobsTableFilterComposer(
            $db: $db,
            $table: $db.processingJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ImportBatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get processedCount => $composableBuilder(
    column: $table.processedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importedCount => $composableBuilder(
    column: $table.importedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get skippedDuplicateCount => $composableBuilder(
    column: $table.skippedDuplicateCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusMessage => $composableBuilder(
    column: $table.statusMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get previewAssetIdsJson => $composableBuilder(
    column: $table.previewAssetIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ImportBatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ImportBatchesTable> {
  $$ImportBatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get processedCount => $composableBuilder(
    column: $table.processedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get importedCount => $composableBuilder(
    column: $table.importedCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get skippedDuplicateCount => $composableBuilder(
    column: $table.skippedDuplicateCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get failedCount => $composableBuilder(
    column: $table.failedCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<String> get statusMessage => $composableBuilder(
    column: $table.statusMessage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get previewAssetIdsJson => $composableBuilder(
    column: $table.previewAssetIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> processingJobsRefs<T extends Object>(
    Expression<T> Function($$ProcessingJobsTableAnnotationComposer a) f,
  ) {
    final $$ProcessingJobsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.processingJobs,
      getReferencedColumn: (t) => t.batchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProcessingJobsTableAnnotationComposer(
            $db: $db,
            $table: $db.processingJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ImportBatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ImportBatchesTable,
          ImportBatchRow,
          $$ImportBatchesTableFilterComposer,
          $$ImportBatchesTableOrderingComposer,
          $$ImportBatchesTableAnnotationComposer,
          $$ImportBatchesTableCreateCompanionBuilder,
          $$ImportBatchesTableUpdateCompanionBuilder,
          (ImportBatchRow, $$ImportBatchesTableReferences),
          ImportBatchRow,
          PrefetchHooks Function({bool processingJobsRefs})
        > {
  $$ImportBatchesTableTableManager(_$AppDatabase db, $ImportBatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ImportBatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ImportBatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ImportBatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<int> totalCount = const Value.absent(),
                Value<int> processedCount = const Value.absent(),
                Value<int> importedCount = const Value.absent(),
                Value<int> skippedDuplicateCount = const Value.absent(),
                Value<int> failedCount = const Value.absent(),
                Value<String> stage = const Value.absent(),
                Value<String> statusMessage = const Value.absent(),
                Value<String> previewAssetIdsJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImportBatchesCompanion(
                id: id,
                sourceType: sourceType,
                totalCount: totalCount,
                processedCount: processedCount,
                importedCount: importedCount,
                skippedDuplicateCount: skippedDuplicateCount,
                failedCount: failedCount,
                stage: stage,
                statusMessage: statusMessage,
                previewAssetIdsJson: previewAssetIdsJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sourceType,
                required int totalCount,
                required int processedCount,
                required int importedCount,
                required int skippedDuplicateCount,
                required int failedCount,
                required String stage,
                required String statusMessage,
                required String previewAssetIdsJson,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ImportBatchesCompanion.insert(
                id: id,
                sourceType: sourceType,
                totalCount: totalCount,
                processedCount: processedCount,
                importedCount: importedCount,
                skippedDuplicateCount: skippedDuplicateCount,
                failedCount: failedCount,
                stage: stage,
                statusMessage: statusMessage,
                previewAssetIdsJson: previewAssetIdsJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ImportBatchesTable, ImportBatchRow>(table),
                  $$ImportBatchesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({processingJobsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (processingJobsRefs) db.processingJobs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (processingJobsRefs)
                    await $_getPrefetchedDataByColumns<
                      ImportBatchRow,
                      $ImportBatchesTable,
                      ProcessingJob,
                      $ProcessingJobsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ImportBatchesTableReferences
                          ._processingJobsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ImportBatchesTableReferences(
                            db,
                            table,
                            p0,
                          ).processingJobsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'batch_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ImportBatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ImportBatchesTable,
      ImportBatchRow,
      $$ImportBatchesTableFilterComposer,
      $$ImportBatchesTableOrderingComposer,
      $$ImportBatchesTableAnnotationComposer,
      $$ImportBatchesTableCreateCompanionBuilder,
      $$ImportBatchesTableUpdateCompanionBuilder,
      (ImportBatchRow, $$ImportBatchesTableReferences),
      ImportBatchRow,
      PrefetchHooks Function({bool processingJobsRefs})
    >;
typedef $$ProcessingJobsTableCreateCompanionBuilder =
    ProcessingJobsCompanion Function({
      required String id,
      required String batchId,
      required String sourceAssetId,
      required String assetPayloadJson,
      required String jobType,
      required String status,
      Value<int> attemptCount,
      Value<String?> errorMessage,
      required int sortOrder,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ProcessingJobsTableUpdateCompanionBuilder =
    ProcessingJobsCompanion Function({
      Value<String> id,
      Value<String> batchId,
      Value<String> sourceAssetId,
      Value<String> assetPayloadJson,
      Value<String> jobType,
      Value<String> status,
      Value<int> attemptCount,
      Value<String?> errorMessage,
      Value<int> sortOrder,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ProcessingJobsTableReferences
    extends BaseReferences<_$AppDatabase, $ProcessingJobsTable, ProcessingJob> {
  $$ProcessingJobsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ImportBatchesTable _batchIdTable(_$AppDatabase db) => db.importBatches
      .createAlias('processing_jobs__batch_id__import_batches__id');

  $$ImportBatchesTableProcessedTableManager get batchId {
    final $_column = $_itemColumn<String>('batch_id')!;

    final manager = $$ImportBatchesTableTableManager(
      $_db,
      $_db.importBatches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_batchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProcessingJobsTableFilterComposer
    extends Composer<_$AppDatabase, $ProcessingJobsTable> {
  $$ProcessingJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceAssetId => $composableBuilder(
    column: $table.sourceAssetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assetPayloadJson => $composableBuilder(
    column: $table.assetPayloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jobType => $composableBuilder(
    column: $table.jobType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ImportBatchesTableFilterComposer get batchId {
    final $$ImportBatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableFilterComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProcessingJobsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProcessingJobsTable> {
  $$ProcessingJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceAssetId => $composableBuilder(
    column: $table.sourceAssetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assetPayloadJson => $composableBuilder(
    column: $table.assetPayloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jobType => $composableBuilder(
    column: $table.jobType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ImportBatchesTableOrderingComposer get batchId {
    final $$ImportBatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableOrderingComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProcessingJobsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProcessingJobsTable> {
  $$ProcessingJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceAssetId => $composableBuilder(
    column: $table.sourceAssetId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assetPayloadJson => $composableBuilder(
    column: $table.assetPayloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get jobType =>
      $composableBuilder(column: $table.jobType, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attemptCount => $composableBuilder(
    column: $table.attemptCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ImportBatchesTableAnnotationComposer get batchId {
    final $$ImportBatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.batchId,
      referencedTable: $db.importBatches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportBatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.importBatches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProcessingJobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProcessingJobsTable,
          ProcessingJob,
          $$ProcessingJobsTableFilterComposer,
          $$ProcessingJobsTableOrderingComposer,
          $$ProcessingJobsTableAnnotationComposer,
          $$ProcessingJobsTableCreateCompanionBuilder,
          $$ProcessingJobsTableUpdateCompanionBuilder,
          (ProcessingJob, $$ProcessingJobsTableReferences),
          ProcessingJob,
          PrefetchHooks Function({bool batchId})
        > {
  $$ProcessingJobsTableTableManager(
    _$AppDatabase db,
    $ProcessingJobsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProcessingJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProcessingJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProcessingJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> batchId = const Value.absent(),
                Value<String> sourceAssetId = const Value.absent(),
                Value<String> assetPayloadJson = const Value.absent(),
                Value<String> jobType = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attemptCount = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProcessingJobsCompanion(
                id: id,
                batchId: batchId,
                sourceAssetId: sourceAssetId,
                assetPayloadJson: assetPayloadJson,
                jobType: jobType,
                status: status,
                attemptCount: attemptCount,
                errorMessage: errorMessage,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String batchId,
                required String sourceAssetId,
                required String assetPayloadJson,
                required String jobType,
                required String status,
                Value<int> attemptCount = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                required int sortOrder,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ProcessingJobsCompanion.insert(
                id: id,
                batchId: batchId,
                sourceAssetId: sourceAssetId,
                assetPayloadJson: assetPayloadJson,
                jobType: jobType,
                status: status,
                attemptCount: attemptCount,
                errorMessage: errorMessage,
                sortOrder: sortOrder,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProcessingJobsTable, ProcessingJob>(table),
                  $$ProcessingJobsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({batchId = false}) {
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
                    if (batchId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.batchId,
                                referencedTable: $$ProcessingJobsTableReferences
                                    ._batchIdTable(db),
                                referencedColumn:
                                    $$ProcessingJobsTableReferences
                                        ._batchIdTable(db)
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

typedef $$ProcessingJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProcessingJobsTable,
      ProcessingJob,
      $$ProcessingJobsTableFilterComposer,
      $$ProcessingJobsTableOrderingComposer,
      $$ProcessingJobsTableAnnotationComposer,
      $$ProcessingJobsTableCreateCompanionBuilder,
      $$ProcessingJobsTableUpdateCompanionBuilder,
      (ProcessingJob, $$ProcessingJobsTableReferences),
      ProcessingJob,
      PrefetchHooks Function({bool batchId})
    >;
typedef $$PeopleTableCreateCompanionBuilder =
    PeopleCompanion Function({
      required String id,
      Value<String?> displayName,
      Value<bool> isHidden,
      Value<String?> representativeFaceId,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$PeopleTableUpdateCompanionBuilder =
    PeopleCompanion Function({
      Value<String> id,
      Value<String?> displayName,
      Value<bool> isHidden,
      Value<String?> representativeFaceId,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$PeopleTableReferences
    extends BaseReferences<_$AppDatabase, $PeopleTable, PeopleData> {
  $$PeopleTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<
    $FaceRecognitionResultsTable,
    List<FaceRecognitionResult>
  >
  _faceRecognitionResultsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.faceRecognitionResults,
        aliasName: 'people__id__face_recognition_results__person_id',
      );

  $$FaceRecognitionResultsTableProcessedTableManager
  get faceRecognitionResultsRefs {
    final manager = $$FaceRecognitionResultsTableTableManager(
      $_db,
      $_db.faceRecognitionResults,
    ).filter((f) => f.personId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _faceRecognitionResultsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PeopleTableFilterComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get representativeFaceId => $composableBuilder(
    column: $table.representativeFaceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> faceRecognitionResultsRefs(
    Expression<bool> Function($$FaceRecognitionResultsTableFilterComposer f) f,
  ) {
    final $$FaceRecognitionResultsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.faceRecognitionResults,
          getReferencedColumn: (t) => t.personId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$FaceRecognitionResultsTableFilterComposer(
                $db: $db,
                $table: $db.faceRecognitionResults,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PeopleTableOrderingComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isHidden => $composableBuilder(
    column: $table.isHidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get representativeFaceId => $composableBuilder(
    column: $table.representativeFaceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PeopleTableAnnotationComposer
    extends Composer<_$AppDatabase, $PeopleTable> {
  $$PeopleTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isHidden =>
      $composableBuilder(column: $table.isHidden, builder: (column) => column);

  GeneratedColumn<String> get representativeFaceId => $composableBuilder(
    column: $table.representativeFaceId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> faceRecognitionResultsRefs<T extends Object>(
    Expression<T> Function($$FaceRecognitionResultsTableAnnotationComposer a) f,
  ) {
    final $$FaceRecognitionResultsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.faceRecognitionResults,
          getReferencedColumn: (t) => t.personId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$FaceRecognitionResultsTableAnnotationComposer(
                $db: $db,
                $table: $db.faceRecognitionResults,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$PeopleTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PeopleTable,
          PeopleData,
          $$PeopleTableFilterComposer,
          $$PeopleTableOrderingComposer,
          $$PeopleTableAnnotationComposer,
          $$PeopleTableCreateCompanionBuilder,
          $$PeopleTableUpdateCompanionBuilder,
          (PeopleData, $$PeopleTableReferences),
          PeopleData,
          PrefetchHooks Function({bool faceRecognitionResultsRefs})
        > {
  $$PeopleTableTableManager(_$AppDatabase db, $PeopleTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PeopleTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PeopleTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PeopleTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<String?> representativeFaceId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion(
                id: id,
                displayName: displayName,
                isHidden: isHidden,
                representativeFaceId: representativeFaceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> displayName = const Value.absent(),
                Value<bool> isHidden = const Value.absent(),
                Value<String?> representativeFaceId = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PeopleCompanion.insert(
                id: id,
                displayName: displayName,
                isHidden: isHidden,
                representativeFaceId: representativeFaceId,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PeopleTable, PeopleData>(table),
                  $$PeopleTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({faceRecognitionResultsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (faceRecognitionResultsRefs) db.faceRecognitionResults,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (faceRecognitionResultsRefs)
                    await $_getPrefetchedDataByColumns<
                      PeopleData,
                      $PeopleTable,
                      FaceRecognitionResult,
                      $FaceRecognitionResultsTable
                    >(
                      currentTable: table,
                      referencedTable: $$PeopleTableReferences
                          ._faceRecognitionResultsRefsTable(db),
                      managerFromTypedResult: (p0) => $$PeopleTableReferences(
                        db,
                        table,
                        p0,
                      ).faceRecognitionResultsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'person_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PeopleTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PeopleTable,
      PeopleData,
      $$PeopleTableFilterComposer,
      $$PeopleTableOrderingComposer,
      $$PeopleTableAnnotationComposer,
      $$PeopleTableCreateCompanionBuilder,
      $$PeopleTableUpdateCompanionBuilder,
      (PeopleData, $$PeopleTableReferences),
      PeopleData,
      PrefetchHooks Function({bool faceRecognitionResultsRefs})
    >;
typedef $$DetectedFacesTableCreateCompanionBuilder =
    DetectedFacesCompanion Function({
      required String id,
      required String photoId,
      Value<int> faceIndex,
      required double bboxLeft,
      required double bboxTop,
      required double bboxRight,
      required double bboxBottom,
      required double confidence,
      Value<String?> landmarksJson,
      Value<Uint8List?> embeddingBlob,
      required String detectorVersion,
      Value<String> embeddingModelVersion,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$DetectedFacesTableUpdateCompanionBuilder =
    DetectedFacesCompanion Function({
      Value<String> id,
      Value<String> photoId,
      Value<int> faceIndex,
      Value<double> bboxLeft,
      Value<double> bboxTop,
      Value<double> bboxRight,
      Value<double> bboxBottom,
      Value<double> confidence,
      Value<String?> landmarksJson,
      Value<Uint8List?> embeddingBlob,
      Value<String> detectorVersion,
      Value<String> embeddingModelVersion,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$DetectedFacesTableReferences
    extends BaseReferences<_$AppDatabase, $DetectedFacesTable, DetectedFace> {
  $$DetectedFacesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ImportedPhotosTable _photoIdTable(_$AppDatabase db) => db
      .importedPhotos
      .createAlias('detected_faces__photo_id__imported_photos__id');

  $$ImportedPhotosTableProcessedTableManager get photoId {
    final $_column = $_itemColumn<String>('photo_id')!;

    final manager = $$ImportedPhotosTableTableManager(
      $_db,
      $_db.importedPhotos,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_photoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $FaceRecognitionResultsTable,
    List<FaceRecognitionResult>
  >
  _faceRecognitionResultsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.faceRecognitionResults,
        aliasName: 'detected_faces__id__face_recognition_results__face_id',
      );

  $$FaceRecognitionResultsTableProcessedTableManager
  get faceRecognitionResultsRefs {
    final manager = $$FaceRecognitionResultsTableTableManager(
      $_db,
      $_db.faceRecognitionResults,
    ).filter((f) => f.faceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _faceRecognitionResultsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DetectedFacesTableFilterComposer
    extends Composer<_$AppDatabase, $DetectedFacesTable> {
  $$DetectedFacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get faceIndex => $composableBuilder(
    column: $table.faceIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bboxLeft => $composableBuilder(
    column: $table.bboxLeft,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bboxTop => $composableBuilder(
    column: $table.bboxTop,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bboxRight => $composableBuilder(
    column: $table.bboxRight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bboxBottom => $composableBuilder(
    column: $table.bboxBottom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get landmarksJson => $composableBuilder(
    column: $table.landmarksJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get embeddingBlob => $composableBuilder(
    column: $table.embeddingBlob,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detectorVersion => $composableBuilder(
    column: $table.detectorVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get embeddingModelVersion => $composableBuilder(
    column: $table.embeddingModelVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ImportedPhotosTableFilterComposer get photoId {
    final $$ImportedPhotosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.importedPhotos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportedPhotosTableFilterComposer(
            $db: $db,
            $table: $db.importedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> faceRecognitionResultsRefs(
    Expression<bool> Function($$FaceRecognitionResultsTableFilterComposer f) f,
  ) {
    final $$FaceRecognitionResultsTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.faceRecognitionResults,
          getReferencedColumn: (t) => t.faceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$FaceRecognitionResultsTableFilterComposer(
                $db: $db,
                $table: $db.faceRecognitionResults,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$DetectedFacesTableOrderingComposer
    extends Composer<_$AppDatabase, $DetectedFacesTable> {
  $$DetectedFacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get faceIndex => $composableBuilder(
    column: $table.faceIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bboxLeft => $composableBuilder(
    column: $table.bboxLeft,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bboxTop => $composableBuilder(
    column: $table.bboxTop,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bboxRight => $composableBuilder(
    column: $table.bboxRight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bboxBottom => $composableBuilder(
    column: $table.bboxBottom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get landmarksJson => $composableBuilder(
    column: $table.landmarksJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get embeddingBlob => $composableBuilder(
    column: $table.embeddingBlob,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detectorVersion => $composableBuilder(
    column: $table.detectorVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get embeddingModelVersion => $composableBuilder(
    column: $table.embeddingModelVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ImportedPhotosTableOrderingComposer get photoId {
    final $$ImportedPhotosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.importedPhotos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportedPhotosTableOrderingComposer(
            $db: $db,
            $table: $db.importedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DetectedFacesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DetectedFacesTable> {
  $$DetectedFacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get faceIndex =>
      $composableBuilder(column: $table.faceIndex, builder: (column) => column);

  GeneratedColumn<double> get bboxLeft =>
      $composableBuilder(column: $table.bboxLeft, builder: (column) => column);

  GeneratedColumn<double> get bboxTop =>
      $composableBuilder(column: $table.bboxTop, builder: (column) => column);

  GeneratedColumn<double> get bboxRight =>
      $composableBuilder(column: $table.bboxRight, builder: (column) => column);

  GeneratedColumn<double> get bboxBottom => $composableBuilder(
    column: $table.bboxBottom,
    builder: (column) => column,
  );

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get landmarksJson => $composableBuilder(
    column: $table.landmarksJson,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get embeddingBlob => $composableBuilder(
    column: $table.embeddingBlob,
    builder: (column) => column,
  );

  GeneratedColumn<String> get detectorVersion => $composableBuilder(
    column: $table.detectorVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get embeddingModelVersion => $composableBuilder(
    column: $table.embeddingModelVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$ImportedPhotosTableAnnotationComposer get photoId {
    final $$ImportedPhotosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.importedPhotos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportedPhotosTableAnnotationComposer(
            $db: $db,
            $table: $db.importedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> faceRecognitionResultsRefs<T extends Object>(
    Expression<T> Function($$FaceRecognitionResultsTableAnnotationComposer a) f,
  ) {
    final $$FaceRecognitionResultsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.faceRecognitionResults,
          getReferencedColumn: (t) => t.faceId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$FaceRecognitionResultsTableAnnotationComposer(
                $db: $db,
                $table: $db.faceRecognitionResults,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$DetectedFacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DetectedFacesTable,
          DetectedFace,
          $$DetectedFacesTableFilterComposer,
          $$DetectedFacesTableOrderingComposer,
          $$DetectedFacesTableAnnotationComposer,
          $$DetectedFacesTableCreateCompanionBuilder,
          $$DetectedFacesTableUpdateCompanionBuilder,
          (DetectedFace, $$DetectedFacesTableReferences),
          DetectedFace,
          PrefetchHooks Function({
            bool photoId,
            bool faceRecognitionResultsRefs,
          })
        > {
  $$DetectedFacesTableTableManager(_$AppDatabase db, $DetectedFacesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DetectedFacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DetectedFacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DetectedFacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> photoId = const Value.absent(),
                Value<int> faceIndex = const Value.absent(),
                Value<double> bboxLeft = const Value.absent(),
                Value<double> bboxTop = const Value.absent(),
                Value<double> bboxRight = const Value.absent(),
                Value<double> bboxBottom = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String?> landmarksJson = const Value.absent(),
                Value<Uint8List?> embeddingBlob = const Value.absent(),
                Value<String> detectorVersion = const Value.absent(),
                Value<String> embeddingModelVersion = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DetectedFacesCompanion(
                id: id,
                photoId: photoId,
                faceIndex: faceIndex,
                bboxLeft: bboxLeft,
                bboxTop: bboxTop,
                bboxRight: bboxRight,
                bboxBottom: bboxBottom,
                confidence: confidence,
                landmarksJson: landmarksJson,
                embeddingBlob: embeddingBlob,
                detectorVersion: detectorVersion,
                embeddingModelVersion: embeddingModelVersion,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String photoId,
                Value<int> faceIndex = const Value.absent(),
                required double bboxLeft,
                required double bboxTop,
                required double bboxRight,
                required double bboxBottom,
                required double confidence,
                Value<String?> landmarksJson = const Value.absent(),
                Value<Uint8List?> embeddingBlob = const Value.absent(),
                required String detectorVersion,
                Value<String> embeddingModelVersion = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => DetectedFacesCompanion.insert(
                id: id,
                photoId: photoId,
                faceIndex: faceIndex,
                bboxLeft: bboxLeft,
                bboxTop: bboxTop,
                bboxRight: bboxRight,
                bboxBottom: bboxBottom,
                confidence: confidence,
                landmarksJson: landmarksJson,
                embeddingBlob: embeddingBlob,
                detectorVersion: detectorVersion,
                embeddingModelVersion: embeddingModelVersion,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DetectedFacesTable, DetectedFace>(table),
                  $$DetectedFacesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({photoId = false, faceRecognitionResultsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (faceRecognitionResultsRefs) db.faceRecognitionResults,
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
                        if (photoId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.photoId,
                                    referencedTable:
                                        $$DetectedFacesTableReferences
                                            ._photoIdTable(db),
                                    referencedColumn:
                                        $$DetectedFacesTableReferences
                                            ._photoIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (faceRecognitionResultsRefs)
                        await $_getPrefetchedDataByColumns<
                          DetectedFace,
                          $DetectedFacesTable,
                          FaceRecognitionResult,
                          $FaceRecognitionResultsTable
                        >(
                          currentTable: table,
                          referencedTable: $$DetectedFacesTableReferences
                              ._faceRecognitionResultsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DetectedFacesTableReferences(
                                db,
                                table,
                                p0,
                              ).faceRecognitionResultsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'face_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DetectedFacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DetectedFacesTable,
      DetectedFace,
      $$DetectedFacesTableFilterComposer,
      $$DetectedFacesTableOrderingComposer,
      $$DetectedFacesTableAnnotationComposer,
      $$DetectedFacesTableCreateCompanionBuilder,
      $$DetectedFacesTableUpdateCompanionBuilder,
      (DetectedFace, $$DetectedFacesTableReferences),
      DetectedFace,
      PrefetchHooks Function({bool photoId, bool faceRecognitionResultsRefs})
    >;
typedef $$FaceRecognitionResultsTableCreateCompanionBuilder =
    FaceRecognitionResultsCompanion Function({
      required String id,
      required String faceId,
      Value<String?> personId,
      required String matchStatus,
      Value<String> assignmentSource,
      Value<double?> similarityScore,
      required String modelVersion,
      Value<DateTime?> reviewedAt,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$FaceRecognitionResultsTableUpdateCompanionBuilder =
    FaceRecognitionResultsCompanion Function({
      Value<String> id,
      Value<String> faceId,
      Value<String?> personId,
      Value<String> matchStatus,
      Value<String> assignmentSource,
      Value<double?> similarityScore,
      Value<String> modelVersion,
      Value<DateTime?> reviewedAt,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$FaceRecognitionResultsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $FaceRecognitionResultsTable,
          FaceRecognitionResult
        > {
  $$FaceRecognitionResultsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DetectedFacesTable _faceIdTable(_$AppDatabase db) => db.detectedFaces
      .createAlias('face_recognition_results__face_id__detected_faces__id');

  $$DetectedFacesTableProcessedTableManager get faceId {
    final $_column = $_itemColumn<String>('face_id')!;

    final manager = $$DetectedFacesTableTableManager(
      $_db,
      $_db.detectedFaces,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_faceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PeopleTable _personIdTable(_$AppDatabase db) =>
      db.people.createAlias('face_recognition_results__person_id__people__id');

  $$PeopleTableProcessedTableManager? get personId {
    final $_column = $_itemColumn<String>('person_id');
    if ($_column == null) return null;
    final manager = $$PeopleTableTableManager(
      $_db,
      $_db.people,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_personIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FaceRecognitionResultsTableFilterComposer
    extends Composer<_$AppDatabase, $FaceRecognitionResultsTable> {
  $$FaceRecognitionResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get matchStatus => $composableBuilder(
    column: $table.matchStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get assignmentSource => $composableBuilder(
    column: $table.assignmentSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get similarityScore => $composableBuilder(
    column: $table.similarityScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DetectedFacesTableFilterComposer get faceId {
    final $$DetectedFacesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.faceId,
      referencedTable: $db.detectedFaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DetectedFacesTableFilterComposer(
            $db: $db,
            $table: $db.detectedFaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableFilterComposer get personId {
    final $$PeopleTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableFilterComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FaceRecognitionResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $FaceRecognitionResultsTable> {
  $$FaceRecognitionResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchStatus => $composableBuilder(
    column: $table.matchStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get assignmentSource => $composableBuilder(
    column: $table.assignmentSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get similarityScore => $composableBuilder(
    column: $table.similarityScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DetectedFacesTableOrderingComposer get faceId {
    final $$DetectedFacesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.faceId,
      referencedTable: $db.detectedFaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DetectedFacesTableOrderingComposer(
            $db: $db,
            $table: $db.detectedFaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableOrderingComposer get personId {
    final $$PeopleTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableOrderingComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FaceRecognitionResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FaceRecognitionResultsTable> {
  $$FaceRecognitionResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get matchStatus => $composableBuilder(
    column: $table.matchStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get assignmentSource => $composableBuilder(
    column: $table.assignmentSource,
    builder: (column) => column,
  );

  GeneratedColumn<double> get similarityScore => $composableBuilder(
    column: $table.similarityScore,
    builder: (column) => column,
  );

  GeneratedColumn<String> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$DetectedFacesTableAnnotationComposer get faceId {
    final $$DetectedFacesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.faceId,
      referencedTable: $db.detectedFaces,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DetectedFacesTableAnnotationComposer(
            $db: $db,
            $table: $db.detectedFaces,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PeopleTableAnnotationComposer get personId {
    final $$PeopleTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.personId,
      referencedTable: $db.people,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PeopleTableAnnotationComposer(
            $db: $db,
            $table: $db.people,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FaceRecognitionResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FaceRecognitionResultsTable,
          FaceRecognitionResult,
          $$FaceRecognitionResultsTableFilterComposer,
          $$FaceRecognitionResultsTableOrderingComposer,
          $$FaceRecognitionResultsTableAnnotationComposer,
          $$FaceRecognitionResultsTableCreateCompanionBuilder,
          $$FaceRecognitionResultsTableUpdateCompanionBuilder,
          (FaceRecognitionResult, $$FaceRecognitionResultsTableReferences),
          FaceRecognitionResult,
          PrefetchHooks Function({bool faceId, bool personId})
        > {
  $$FaceRecognitionResultsTableTableManager(
    _$AppDatabase db,
    $FaceRecognitionResultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FaceRecognitionResultsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$FaceRecognitionResultsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$FaceRecognitionResultsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> faceId = const Value.absent(),
                Value<String?> personId = const Value.absent(),
                Value<String> matchStatus = const Value.absent(),
                Value<String> assignmentSource = const Value.absent(),
                Value<double?> similarityScore = const Value.absent(),
                Value<String> modelVersion = const Value.absent(),
                Value<DateTime?> reviewedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaceRecognitionResultsCompanion(
                id: id,
                faceId: faceId,
                personId: personId,
                matchStatus: matchStatus,
                assignmentSource: assignmentSource,
                similarityScore: similarityScore,
                modelVersion: modelVersion,
                reviewedAt: reviewedAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String faceId,
                Value<String?> personId = const Value.absent(),
                required String matchStatus,
                Value<String> assignmentSource = const Value.absent(),
                Value<double?> similarityScore = const Value.absent(),
                required String modelVersion,
                Value<DateTime?> reviewedAt = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => FaceRecognitionResultsCompanion.insert(
                id: id,
                faceId: faceId,
                personId: personId,
                matchStatus: matchStatus,
                assignmentSource: assignmentSource,
                similarityScore: similarityScore,
                modelVersion: modelVersion,
                reviewedAt: reviewedAt,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $FaceRecognitionResultsTable,
                    FaceRecognitionResult
                  >(table),
                  $$FaceRecognitionResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({faceId = false, personId = false}) {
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
                    if (faceId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.faceId,
                                referencedTable:
                                    $$FaceRecognitionResultsTableReferences
                                        ._faceIdTable(db),
                                referencedColumn:
                                    $$FaceRecognitionResultsTableReferences
                                        ._faceIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (personId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.personId,
                                referencedTable:
                                    $$FaceRecognitionResultsTableReferences
                                        ._personIdTable(db),
                                referencedColumn:
                                    $$FaceRecognitionResultsTableReferences
                                        ._personIdTable(db)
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

typedef $$FaceRecognitionResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FaceRecognitionResultsTable,
      FaceRecognitionResult,
      $$FaceRecognitionResultsTableFilterComposer,
      $$FaceRecognitionResultsTableOrderingComposer,
      $$FaceRecognitionResultsTableAnnotationComposer,
      $$FaceRecognitionResultsTableCreateCompanionBuilder,
      $$FaceRecognitionResultsTableUpdateCompanionBuilder,
      (FaceRecognitionResult, $$FaceRecognitionResultsTableReferences),
      FaceRecognitionResult,
      PrefetchHooks Function({bool faceId, bool personId})
    >;
typedef $$PhotoAiStatesTableCreateCompanionBuilder =
    PhotoAiStatesCompanion Function({
      required String photoId,
      required String status,
      Value<int> faceCount,
      required String detectorVersion,
      required String embeddingModelVersion,
      Value<String?> errorMessage,
      Value<DateTime?> startedAt,
      Value<DateTime?> completedAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$PhotoAiStatesTableUpdateCompanionBuilder =
    PhotoAiStatesCompanion Function({
      Value<String> photoId,
      Value<String> status,
      Value<int> faceCount,
      Value<String> detectorVersion,
      Value<String> embeddingModelVersion,
      Value<String?> errorMessage,
      Value<DateTime?> startedAt,
      Value<DateTime?> completedAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$PhotoAiStatesTableReferences
    extends
        BaseReferences<_$AppDatabase, $PhotoAiStatesTable, PhotoAiStateRow> {
  $$PhotoAiStatesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ImportedPhotosTable _photoIdTable(_$AppDatabase db) => db
      .importedPhotos
      .createAlias('photo_ai_states__photo_id__imported_photos__id');

  $$ImportedPhotosTableProcessedTableManager get photoId {
    final $_column = $_itemColumn<String>('photo_id')!;

    final manager = $$ImportedPhotosTableTableManager(
      $_db,
      $_db.importedPhotos,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_photoIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PhotoAiStatesTableFilterComposer
    extends Composer<_$AppDatabase, $PhotoAiStatesTable> {
  $$PhotoAiStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get faceCount => $composableBuilder(
    column: $table.faceCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detectorVersion => $composableBuilder(
    column: $table.detectorVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get embeddingModelVersion => $composableBuilder(
    column: $table.embeddingModelVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ImportedPhotosTableFilterComposer get photoId {
    final $$ImportedPhotosTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.importedPhotos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportedPhotosTableFilterComposer(
            $db: $db,
            $table: $db.importedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhotoAiStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $PhotoAiStatesTable> {
  $$PhotoAiStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get faceCount => $composableBuilder(
    column: $table.faceCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detectorVersion => $composableBuilder(
    column: $table.detectorVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get embeddingModelVersion => $composableBuilder(
    column: $table.embeddingModelVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ImportedPhotosTableOrderingComposer get photoId {
    final $$ImportedPhotosTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.importedPhotos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportedPhotosTableOrderingComposer(
            $db: $db,
            $table: $db.importedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhotoAiStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PhotoAiStatesTable> {
  $$PhotoAiStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get faceCount =>
      $composableBuilder(column: $table.faceCount, builder: (column) => column);

  GeneratedColumn<String> get detectorVersion => $composableBuilder(
    column: $table.detectorVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get embeddingModelVersion => $composableBuilder(
    column: $table.embeddingModelVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ImportedPhotosTableAnnotationComposer get photoId {
    final $$ImportedPhotosTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.photoId,
      referencedTable: $db.importedPhotos,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ImportedPhotosTableAnnotationComposer(
            $db: $db,
            $table: $db.importedPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PhotoAiStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PhotoAiStatesTable,
          PhotoAiStateRow,
          $$PhotoAiStatesTableFilterComposer,
          $$PhotoAiStatesTableOrderingComposer,
          $$PhotoAiStatesTableAnnotationComposer,
          $$PhotoAiStatesTableCreateCompanionBuilder,
          $$PhotoAiStatesTableUpdateCompanionBuilder,
          (PhotoAiStateRow, $$PhotoAiStatesTableReferences),
          PhotoAiStateRow,
          PrefetchHooks Function({bool photoId})
        > {
  $$PhotoAiStatesTableTableManager(_$AppDatabase db, $PhotoAiStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PhotoAiStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PhotoAiStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PhotoAiStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> photoId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> faceCount = const Value.absent(),
                Value<String> detectorVersion = const Value.absent(),
                Value<String> embeddingModelVersion = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime?> startedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PhotoAiStatesCompanion(
                photoId: photoId,
                status: status,
                faceCount: faceCount,
                detectorVersion: detectorVersion,
                embeddingModelVersion: embeddingModelVersion,
                errorMessage: errorMessage,
                startedAt: startedAt,
                completedAt: completedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String photoId,
                required String status,
                Value<int> faceCount = const Value.absent(),
                required String detectorVersion,
                required String embeddingModelVersion,
                Value<String?> errorMessage = const Value.absent(),
                Value<DateTime?> startedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => PhotoAiStatesCompanion.insert(
                photoId: photoId,
                status: status,
                faceCount: faceCount,
                detectorVersion: detectorVersion,
                embeddingModelVersion: embeddingModelVersion,
                errorMessage: errorMessage,
                startedAt: startedAt,
                completedAt: completedAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PhotoAiStatesTable, PhotoAiStateRow>(table),
                  $$PhotoAiStatesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({photoId = false}) {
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
                    if (photoId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.photoId,
                                referencedTable: $$PhotoAiStatesTableReferences
                                    ._photoIdTable(db),
                                referencedColumn: $$PhotoAiStatesTableReferences
                                    ._photoIdTable(db)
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

typedef $$PhotoAiStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PhotoAiStatesTable,
      PhotoAiStateRow,
      $$PhotoAiStatesTableFilterComposer,
      $$PhotoAiStatesTableOrderingComposer,
      $$PhotoAiStatesTableAnnotationComposer,
      $$PhotoAiStatesTableCreateCompanionBuilder,
      $$PhotoAiStatesTableUpdateCompanionBuilder,
      (PhotoAiStateRow, $$PhotoAiStatesTableReferences),
      PhotoAiStateRow,
      PrefetchHooks Function({bool photoId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ImportedPhotosTableTableManager get importedPhotos =>
      $$ImportedPhotosTableTableManager(_db, _db.importedPhotos);
  $$ImportBatchesTableTableManager get importBatches =>
      $$ImportBatchesTableTableManager(_db, _db.importBatches);
  $$ProcessingJobsTableTableManager get processingJobs =>
      $$ProcessingJobsTableTableManager(_db, _db.processingJobs);
  $$PeopleTableTableManager get people =>
      $$PeopleTableTableManager(_db, _db.people);
  $$DetectedFacesTableTableManager get detectedFaces =>
      $$DetectedFacesTableTableManager(_db, _db.detectedFaces);
  $$FaceRecognitionResultsTableTableManager get faceRecognitionResults =>
      $$FaceRecognitionResultsTableTableManager(
        _db,
        _db.faceRecognitionResults,
      );
  $$PhotoAiStatesTableTableManager get photoAiStates =>
      $$PhotoAiStatesTableTableManager(_db, _db.photoAiStates);
}
