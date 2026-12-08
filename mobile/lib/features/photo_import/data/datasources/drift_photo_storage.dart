import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/photo_import/data/datasources/local_photo_storage.dart';
import 'package:pixora/features/photo_import/data/models/imported_photo_model.dart';
import 'package:pixora/features/photo_import/data/models/photo_asset_model.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Drift SQLite + app-private thumbnail implementation of [LocalPhotoStorage].
///
/// Automatically performs a one-time idempotent migration from legacy
/// SharedPreferences metadata into SQLite while preserving existing thumbnails,
/// source asset identifiers, and interrupted batch checkpoints.
class DriftLocalPhotoStorage implements LocalPhotoStorage {
  DriftLocalPhotoStorage({
    required this.database,
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String migrationDoneKey = 'pixora_drift_migrated_v1';

  final AppDatabase database;
  final Future<SharedPreferences> Function() _preferencesProvider;

  Future<void>? _migrationFuture;

  Future<void> _ensureMigrated() {
    return _migrationFuture ??= _migrateLegacyPrefsIfNeeded();
  }

  Future<void> _migrateLegacyPrefsIfNeeded() async {
    final prefs = await _preferencesProvider();
    if (prefs.getBool(migrationDoneKey) == true) {
      return;
    }

    final legacyPhotosRaw =
        prefs.getString(SharedPrefsLocalPhotoStorage.importedPhotosKey);
    final legacyProgressRaw =
        prefs.getString(SharedPrefsLocalPhotoStorage.batchProgressKey);
    final legacyRemainingRaw =
        prefs.getString(SharedPrefsLocalPhotoStorage.batchRemainingKey);

    await database.transaction(() async {
      if (legacyPhotosRaw != null && legacyPhotosRaw.isNotEmpty) {
        final decoded = jsonDecode(legacyPhotosRaw);
        if (decoded is List<dynamic>) {
          for (final item in decoded.whereType<Map<String, dynamic>>()) {
            final entity = ImportedPhotoModel.fromJson(item).toEntity();
            await database.into(database.importedPhotos).insert(
                  _toPhotoCompanion(entity),
                  mode: InsertMode.insertOrIgnore,
                );
          }
        }
      }

      if (legacyProgressRaw != null && legacyProgressRaw.isNotEmpty) {
        final map = jsonDecode(legacyProgressRaw) as Map<String, dynamic>;
        final batchId = (map['batchId'] as String?) ?? '';
        final stageName = map['stage'] as String?;
        if (batchId.isNotEmpty &&
            stageName != null &&
            stageName != PhotoProcessingStage.completed.name &&
            stageName != PhotoProcessingStage.idle.name) {
          final now = DateTime.now().toUtc();
          final previewIds = (map['previewAssets'] as List<dynamic>?)
                  ?.whereType<String>()
                  .toList() ??
              const [];
          await database.into(database.importBatches).insert(
                ImportBatchesCompanion.insert(
                  id: batchId,
                  sourceType: PhotoImportSourceType.photoLibrary.name,
                  totalCount: (map['totalCount'] as num?)?.toInt() ?? 0,
                  processedCount:
                      (map['processedCount'] as num?)?.toInt() ?? 0,
                  importedCount: (map['importedCount'] as num?)?.toInt() ?? 0,
                  skippedDuplicateCount:
                      (map['skippedDuplicateCount'] as num?)?.toInt() ?? 0,
                  failedCount: (map['failedCount'] as num?)?.toInt() ?? 0,
                  stage: stageName,
                  statusMessage: (map['statusMessage'] as String?) ?? '',
                  previewAssetIdsJson: jsonEncode(previewIds),
                  createdAt: now,
                  updatedAt: now,
                ),
                mode: InsertMode.insertOrIgnore,
              );

          if (legacyRemainingRaw != null && legacyRemainingRaw.isNotEmpty) {
            final remainingList = jsonDecode(legacyRemainingRaw) as List<dynamic>;
            var order = 0;
            for (final rawAsset in remainingList.whereType<Map<String, dynamic>>()) {
              final model = PhotoAssetModel.fromJson(rawAsset);
              await database.into(database.processingJobs).insert(
                    ProcessingJobsCompanion.insert(
                      id: '${batchId}_job_$order',
                      batchId: batchId,
                      sourceAssetId: model.id,
                      assetPayloadJson: jsonEncode(model.toJson()),
                      jobType: 'ingest',
                      status: 'pending',
                      sortOrder: order,
                      createdAt: now,
                      updatedAt: now,
                    ),
                    mode: InsertMode.insertOrIgnore,
                  );
              order++;
            }
          }
        }
      }
    });

    await prefs.setBool(migrationDoneKey, true);
    await prefs.remove(SharedPrefsLocalPhotoStorage.importedPhotosKey);
    await prefs.remove(SharedPrefsLocalPhotoStorage.batchProgressKey);
    await prefs.remove(SharedPrefsLocalPhotoStorage.batchRemainingKey);
  }

  @override
  Future<List<ImportedPhoto>> readImportedPhotos() async {
    try {
      await _ensureMigrated();
      final rows = await (database.select(database.importedPhotos)
            ..orderBy([
              (t) => OrderingTerm.desc(t.capturedAt),
            ]))
          .get();
      return rows.map(_rowToEntity).toList();
    } catch (error) {
      throw PhotoImportException(
        'Failed to read local photo metadata: $error',
      );
    }
  }

  /// Efficient paginated query for gallery and thumbnail views.
  @override
  Future<List<ImportedPhoto>> readImportedPhotosPage({
    required int limit,
    required int offset,
  }) async {
    await _ensureMigrated();
    final rows = await (database.select(database.importedPhotos)
          ..orderBy([(t) => OrderingTerm.desc(t.capturedAt)])
          ..limit(limit, offset: offset))
        .get();
    return rows.map(_rowToEntity).toList();
  }

  Future<int> countImportedPhotos() async {
    await _ensureMigrated();
    final countExp = database.importedPhotos.id.count();
    final query = database.selectOnly(database.importedPhotos)
      ..addColumns([countExp]);
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  Future<List<ImportBatchRow>> readImportHistory() async {
    await _ensureMigrated();
    return (database.select(database.importBatches)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  @override
  Future<bool> hasSourceAsset(String sourceAssetId) async {
    await _ensureMigrated();
    final match = await (database.select(database.importedPhotos)
          ..where((t) => t.sourceAssetId.equals(sourceAssetId))
          ..limit(1))
        .getSingleOrNull();
    return match != null;
  }

  @override
  Future<void> saveImportedPhoto(ImportedPhoto photo) async {
    try {
      await _ensureMigrated();
      await database.into(database.importedPhotos).insert(
            _toPhotoCompanion(photo),
            mode: InsertMode.insertOrIgnore,
          );
    } catch (error) {
      throw PhotoImportException(
        'Failed to save imported photo metadata: $error',
      );
    }
  }

  @override
  Future<void> updateImportedPhoto(ImportedPhoto photo) async {
    try {
      await _ensureMigrated();
      await (database.update(database.importedPhotos)
            ..where((t) => t.id.equals(photo.id)))
          .write(_toPhotoCompanion(photo));
    } catch (error) {
      throw PhotoImportException(
        'Failed to update imported photo metadata: $error',
      );
    }
  }

  @override
  Future<int> deleteImportedPhotos(List<String> photoIds) async {
    if (photoIds.isEmpty) return 0;
    await _ensureMigrated();
    final uniqueIds = photoIds.where((id) => id.isNotEmpty).toSet().toList();
    if (uniqueIds.isEmpty) return 0;

    final photosToRemove = await (database.select(database.importedPhotos)
          ..where((t) => t.id.isIn(uniqueIds)))
        .get();
    if (photosToRemove.isEmpty) return 0;

    final deletedCount = await database.transaction(() async {
      final faces = await (database.select(database.detectedFaces)
            ..where((t) => t.photoId.isIn(uniqueIds)))
          .get();
      final faceIds = faces.map((f) => f.id).toList();
      final sourceAssetIds =
          photosToRemove.map((p) => p.sourceAssetId).toSet().toList();

      if (faceIds.isNotEmpty) {
        // Clear representativeFaceId pointers without deleting any People profile.
        await (database.update(database.people)
              ..where((t) => t.representativeFaceId.isIn(faceIds)))
            .write(const PeopleCompanion(representativeFaceId: Value(null)));

        await (database.delete(database.faceRecognitionResults)
              ..where((t) => t.faceId.isIn(faceIds)))
            .go();
      }

      await (database.delete(database.detectedFaces)
            ..where((t) => t.photoId.isIn(uniqueIds)))
          .go();

      await (database.delete(database.photoAiStates)
            ..where((t) => t.photoId.isIn(uniqueIds)))
          .go();

      if (sourceAssetIds.isNotEmpty) {
        await (database.delete(database.processingJobs)
              ..where((t) => t.sourceAssetId.isIn(sourceAssetIds)))
            .go();
      }

      return (database.delete(database.importedPhotos)
            ..where((t) => t.id.isIn(uniqueIds)))
          .go();
    });

    if (!kIsWeb && deletedCount > 0) {
      await _deletePixoraOwnedThumbnails(photosToRemove);
    }
    return deletedCount;
  }

  Future<void> _deletePixoraOwnedThumbnails(
    List<ImportedPhotoRow> removedPhotos,
  ) async {
    String? ownedThumbDir;
    try {
      final supportDir = await getApplicationSupportDirectory();
      ownedThumbDir = '${supportDir.path}/pixora_thumbnails';
    } catch (_) {
      ownedThumbDir = null;
    }

    for (final row in removedPhotos) {
      final thumbPath = row.thumbnailPath;
      if (thumbPath == null || thumbPath.isEmpty) continue;
      if (thumbPath == row.sourceReference) continue;
      final isOwned = (ownedThumbDir != null &&
              thumbPath.startsWith('$ownedThumbDir/')) ||
          thumbPath.contains('/pixora_thumbnails/');
      if (!isOwned) continue;
      try {
        final file = File(thumbPath);
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {
        // Ignore transient thumbnail cleanup errors without failing DB delete.
      }
    }
  }

  @override
  Future<String?> storeThumbnailBytes(String photoId, Uint8List bytes) async {
    if (kIsWeb || bytes.isEmpty) return null;
    try {
      final supportDir = await getApplicationSupportDirectory();
      final thumbDir = Directory('${supportDir.path}/pixora_thumbnails');
      if (!await thumbDir.exists()) {
        await thumbDir.create(recursive: true);
      }
      final finalFile = File('${thumbDir.path}/$photoId.png');
      final tempFile = File('${thumbDir.path}/$photoId.png.tmp');
      await tempFile.writeAsBytes(bytes, flush: true);
      await tempFile.rename(finalFile.path);
      return finalFile.path;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Uint8List?> generateOptimizedThumbnail(
    Uint8List sourceBytes, {
    int targetWidth = 360,
  }) async {
    if (sourceBytes.isEmpty) return null;
    ui.Codec? codec;
    ui.FrameInfo? frame;
    try {
      codec = await ui.instantiateImageCodec(
        sourceBytes,
        targetWidth: targetWidth,
      );
      frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } catch (_) {
      return null;
    } finally {
      frame?.image.dispose();
      codec?.dispose();
    }
  }

  /// Removes unreferenced files strictly inside app-private `pixora_thumbnails/`
  /// without ever touching original user photo files.
  @override
  Future<int> cleanupOrphanedThumbnails() async {
    if (kIsWeb) return 0;
    await _ensureMigrated();
    try {
      final supportDir = await getApplicationSupportDirectory();
      final thumbDir = Directory('${supportDir.path}/pixora_thumbnails');
      if (!await thumbDir.exists()) return 0;

      final referencedPaths = (await (database.selectOnly(database.importedPhotos)
                ..addColumns([database.importedPhotos.thumbnailPath]))
              .get())
          .map((row) => row.read(database.importedPhotos.thumbnailPath))
          .whereType<String>()
          .toSet();

      var removed = 0;
      await for (final entity in thumbDir.list(followLinks: false)) {
        if (entity is File && !referencedPaths.contains(entity.path)) {
          await entity.delete();
          removed++;
        }
      }
      return removed;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<PhotoImportProgress?> readBatchProgress() async {
    await _ensureMigrated();
    try {
      final row = await (database.select(database.importBatches)
            ..where(
              (t) =>
                  t.stage.isNotValue(PhotoProcessingStage.completed.name) &
                  t.stage.isNotValue(PhotoProcessingStage.idle.name),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
            ..limit(1))
          .getSingleOrNull();
      if (row == null) return null;

      final stage = PhotoProcessingStage.values.firstWhere(
        (v) => v.name == row.stage,
        orElse: () => PhotoProcessingStage.idle,
      );
      final previewIds = (jsonDecode(row.previewAssetIdsJson) as List<dynamic>)
          .whereType<String>()
          .toList();

      return PhotoImportProgress(
        batchId: row.id,
        totalCount: row.totalCount,
        processedCount: row.processedCount,
        importedCount: row.importedCount,
        skippedDuplicateCount: row.skippedDuplicateCount,
        failedCount: row.failedCount,
        stage: stage,
        statusMessage: row.statusMessage,
        previewAssets: previewIds,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<PhotoAsset>> readRemainingBatchAssets() async {
    await _ensureMigrated();
    final batch = await readBatchProgress();
    if (batch == null) return const [];

    try {
      final jobs = await (database.select(database.processingJobs)
            ..where(
              (t) => t.batchId.equals(batch.batchId) & t.status.equals('pending'),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

      return jobs
          .map(
            (job) => PhotoAssetModel.fromJson(
              jsonDecode(job.assetPayloadJson) as Map<String, dynamic>,
            ).toEntity(),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> writeBatchState(
    PhotoImportProgress progress,
    List<PhotoAsset> remainingAssets,
  ) async {
    await _ensureMigrated();
    final now = DateTime.now().toUtc();
    final sourceType = remainingAssets.isNotEmpty
        ? remainingAssets.first.sourceType.name
        : PhotoImportSourceType.photoLibrary.name;

    await database.transaction(() async {
      final existing = await (database.select(database.importBatches)
            ..where((t) => t.id.equals(progress.batchId))
            ..limit(1))
          .getSingleOrNull();

      await database.into(database.importBatches).insertOnConflictUpdate(
            ImportBatchesCompanion.insert(
              id: progress.batchId,
              sourceType: existing?.sourceType ?? sourceType,
              totalCount: progress.totalCount,
              processedCount: progress.processedCount,
              importedCount: progress.importedCount,
              skippedDuplicateCount: progress.skippedDuplicateCount,
              failedCount: progress.failedCount,
              stage: progress.stage.name,
              statusMessage: progress.statusMessage,
              previewAssetIdsJson: jsonEncode(progress.previewAssets),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );

      await (database.delete(database.processingJobs)
            ..where((t) => t.batchId.equals(progress.batchId)))
          .go();

      for (var i = 0; i < remainingAssets.length; i++) {
        final model = PhotoAssetModel.fromEntity(remainingAssets[i]);
        await database.into(database.processingJobs).insert(
              ProcessingJobsCompanion.insert(
                id: '${progress.batchId}_job_$i',
                batchId: progress.batchId,
                sourceAssetId: model.id,
                assetPayloadJson: jsonEncode(model.toJson()),
                jobType: 'ingest',
                status: 'pending',
                sortOrder: i,
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    });
  }

  @override
  Future<void> clearBatchState() async {
    await _ensureMigrated();
    final now = DateTime.now().toUtc();
    await database.transaction(() async {
      await (database.update(database.importBatches)
            ..where(
              (t) =>
                  t.stage.isNotValue(PhotoProcessingStage.completed.name) &
                  t.stage.isNotValue(PhotoProcessingStage.idle.name),
            ))
          .write(
        ImportBatchesCompanion(
          stage: Value(PhotoProcessingStage.completed.name),
          updatedAt: Value(now),
        ),
      );
      await database.delete(database.processingJobs).go();
    });
  }

  ImportedPhotosCompanion _toPhotoCompanion(ImportedPhoto entity) {
    return ImportedPhotosCompanion.insert(
      id: entity.id,
      sourceAssetId: entity.sourceAssetId,
      sourceType: entity.sourceType.name,
      displayName: entity.displayName,
      capturedAt: entity.capturedAt.toUtc(),
      width: entity.width,
      height: entity.height,
      thumbnailPath: Value(entity.thumbnailPath),
      sourceReference: Value(entity.sourceReference),
      isLimitedAccess: Value(entity.isLimitedAccess),
      importedAt: entity.importedAt.toUtc(),
      processingStatus: entity.processingStatus.name,
      lastError: Value(
        entity.processingStatus == PhotoProcessingStatus.failed
            ? 'Thumbnail generation failed'
            : null,
      ),
    );
  }

  ImportedPhoto _rowToEntity(ImportedPhotoRow row) {
    return ImportedPhoto(
      id: row.id,
      sourceAssetId: row.sourceAssetId,
      sourceType: PhotoImportSourceType.values.firstWhere(
        (v) => v.name == row.sourceType,
        orElse: () => PhotoImportSourceType.photoLibrary,
      ),
      displayName: row.displayName,
      capturedAt: row.capturedAt,
      width: row.width,
      height: row.height,
      thumbnailPath: row.thumbnailPath,
      sourceReference: row.sourceReference,
      isLimitedAccess: row.isLimitedAccess,
      importedAt: row.importedAt,
      processingStatus: PhotoProcessingStatus.values.firstWhere(
        (v) => v.name == row.processingStatus,
        orElse: () => PhotoProcessingStatus.imported,
      ),
    );
  }
}
