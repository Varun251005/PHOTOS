import 'package:drift/drift.dart';

/// Locally indexed user photos (metadata + app-private thumbnail reference).
///
/// Image binaries are never stored inside SQLite and original user files remain
/// untouched in their original locations.
@DataClassName('ImportedPhotoRow')
@TableIndex(name: 'idx_imported_photos_captured', columns: {#capturedAt})
@TableIndex(name: 'idx_imported_photos_status', columns: {#processingStatus})
class ImportedPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get sourceAssetId => text().unique()();
  TextColumn get sourceType => text()();
  TextColumn get displayName => text()();
  DateTimeColumn get capturedAt => dateTime()();
  IntColumn get width => integer()();
  IntColumn get height => integer()();
  TextColumn get thumbnailPath => text().nullable()();
  TextColumn get sourceReference => text().nullable()();
  BoolColumn get isLimitedAccess =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get importedAt => dateTime()();
  TextColumn get processingStatus => text()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Persisted import batch summary used for progress tracking and recovery.
@DataClassName('ImportBatchRow')
class ImportBatches extends Table {
  TextColumn get id => text()();
  TextColumn get sourceType => text()();
  IntColumn get totalCount => integer()();
  IntColumn get processedCount => integer()();
  IntColumn get importedCount => integer()();
  IntColumn get skippedDuplicateCount => integer()();
  IntColumn get failedCount => integer()();
  TextColumn get stage => text()();
  TextColumn get statusMessage => text()();
  TextColumn get previewAssetIdsJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Individual recoverable work items belonging to an import batch.
@TableIndex(
  name: 'idx_processing_jobs_batch_status',
  columns: {#batchId, #status, #sortOrder},
)
class ProcessingJobs extends Table {
  TextColumn get id => text()();
  TextColumn get batchId => text().references(
        ImportBatches,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get sourceAssetId => text()();
  TextColumn get assetPayloadJson => text()();
  TextColumn get jobType => text()();
  TextColumn get status => text()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  TextColumn get errorMessage => text().nullable()();
  IntColumn get sortOrder => integer()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Named or unnamed person clusters (populated in the future AI phase).
class People extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text().nullable()();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  TextColumn get representativeFaceId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Face bounding boxes and embeddings produced by SCRFD + ArcFace.
@TableIndex(name: 'idx_detected_faces_photo', columns: {#photoId})
class DetectedFaces extends Table {
  TextColumn get id => text()();
  TextColumn get photoId => text().references(
        ImportedPhotos,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get faceIndex => integer().withDefault(const Constant(0))();
  RealColumn get bboxLeft => real()();
  RealColumn get bboxTop => real()();
  RealColumn get bboxRight => real()();
  RealColumn get bboxBottom => real()();
  RealColumn get confidence => real()();
  TextColumn get landmarksJson => text().nullable()();
  BlobColumn get embeddingBlob => blob().nullable()();
  TextColumn get detectorVersion => text()();
  TextColumn get embeddingModelVersion =>
      text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Per-photo on-device AI processing state enabling crash/cancel resumption
/// without duplicating completed detections (including 0-face photos).
@DataClassName('PhotoAiStateRow')
@TableIndex(name: 'idx_photo_ai_states_status', columns: {#status})
class PhotoAiStates extends Table {
  TextColumn get photoId => text().references(
        ImportedPhotos,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get status => text()();
  IntColumn get faceCount => integer().withDefault(const Constant(0))();
  TextColumn get detectorVersion => text()();
  TextColumn get embeddingModelVersion => text()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get startedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {photoId};
}

/// Recognition matches / user review status linking faces to people (future AI phase).
@TableIndex(name: 'idx_face_results_person', columns: {#personId})
@TableIndex(name: 'idx_face_results_status', columns: {#matchStatus})
class FaceRecognitionResults extends Table {
  TextColumn get id => text()();
  TextColumn get faceId => text().unique().references(
        DetectedFaces,
        #id,
        onDelete: KeyAction.cascade,
      )();
  TextColumn get personId => text().nullable().references(
        People,
        #id,
        onDelete: KeyAction.setNull,
      )();
  TextColumn get matchStatus => text()();
  TextColumn get assignmentSource =>
      text().withDefault(const Constant('user_confirmed'))();
  RealColumn get similarityScore => real().nullable()();
  TextColumn get modelVersion => text()();
  DateTimeColumn get reviewedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
