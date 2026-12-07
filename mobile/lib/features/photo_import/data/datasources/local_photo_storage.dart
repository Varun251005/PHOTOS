import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/photo_import/data/models/imported_photo_model.dart';
import 'package:pixora/features/photo_import/data/models/photo_asset_model.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local metadata and app-private thumbnail storage for imported photos.
///
/// Original user files are never modified, moved, renamed, or deleted.
abstract interface class LocalPhotoStorage {
  Future<List<ImportedPhoto>> readImportedPhotos();
  Future<List<ImportedPhoto>> readImportedPhotosPage({
    required int limit,
    required int offset,
  });
  Future<bool> hasSourceAsset(String sourceAssetId);
  Future<void> saveImportedPhoto(ImportedPhoto photo);
  Future<void> updateImportedPhoto(ImportedPhoto photo);
  Future<int> deleteImportedPhotos(List<String> photoIds);
  Future<String?> storeThumbnailBytes(String photoId, Uint8List bytes);
  Future<Uint8List?> generateOptimizedThumbnail(Uint8List sourceBytes, {int targetWidth = 360});
  Future<int> cleanupOrphanedThumbnails();

  Future<PhotoImportProgress?> readBatchProgress();
  Future<List<PhotoAsset>> readRemainingBatchAssets();
  Future<void> writeBatchState(
    PhotoImportProgress progress,
    List<PhotoAsset> remainingAssets,
  );
  Future<void> clearBatchState();
}

/// SharedPreferences + app-private thumbnail directory implementation.
class SharedPrefsLocalPhotoStorage implements LocalPhotoStorage {
  SharedPrefsLocalPhotoStorage({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String importedPhotosKey = 'pixora_imported_photos_v1';
  static const String batchProgressKey = 'pixora_import_batch_progress_v1';
  static const String batchRemainingKey = 'pixora_import_batch_remaining_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;

  @override
  Future<List<ImportedPhoto>> readImportedPhotos() async {
    try {
      final prefs = await _preferencesProvider();
      final raw = prefs.getString(importedPhotosKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((item) => ImportedPhotoModel.fromJson(item).toEntity())
          .toList();
    } catch (error) {
      throw PhotoImportException(
        'Failed to read local photo metadata: $error',
      );
    }
  }

  @override
  Future<List<ImportedPhoto>> readImportedPhotosPage({
    required int limit,
    required int offset,
  }) async {
    final all = await readImportedPhotos();
    if (offset >= all.length) return const [];
    final end = (offset + limit).clamp(0, all.length);
    return all.sublist(offset, end);
  }

  @override
  Future<bool> hasSourceAsset(String sourceAssetId) async {
    final existing = await readImportedPhotos();
    return existing.any((photo) => photo.sourceAssetId == sourceAssetId);
  }

  @override
  Future<void> saveImportedPhoto(ImportedPhoto photo) async {
    try {
      final prefs = await _preferencesProvider();
      final current = await readImportedPhotos();
      if (current.any((item) => item.sourceAssetId == photo.sourceAssetId)) {
        return;
      }
      final updated = <ImportedPhoto>[...current, photo];
      final encoded = jsonEncode(
        updated
            .map((e) => ImportedPhotoModel.fromEntity(e).toJson())
            .toList(),
      );
      await prefs.setString(importedPhotosKey, encoded);
    } catch (error) {
      throw PhotoImportException(
        'Failed to save imported photo metadata: $error',
      );
    }
  }

  @override
  Future<void> updateImportedPhoto(ImportedPhoto photo) async {
    try {
      final prefs = await _preferencesProvider();
      final current = await readImportedPhotos();
      final updated = current
          .map((item) => item.id == photo.id ? photo : item)
          .toList();
      final encoded = jsonEncode(
        updated
            .map((e) => ImportedPhotoModel.fromEntity(e).toJson())
            .toList(),
      );
      await prefs.setString(importedPhotosKey, encoded);
    } catch (error) {
      throw PhotoImportException(
        'Failed to update imported photo metadata: $error',
      );
    }
  }

  @override
  Future<int> deleteImportedPhotos(List<String> photoIds) async {
    if (photoIds.isEmpty) return 0;
    final idSet = photoIds.toSet();
    final prefs = await _preferencesProvider();
    final current = await readImportedPhotos();
    final remaining = current.where((item) => !idSet.contains(item.id)).toList();
    final removedCount = current.length - remaining.length;
    if (removedCount <= 0) return 0;
    final encoded = jsonEncode(
      remaining
          .map((e) => ImportedPhotoModel.fromEntity(e).toJson())
          .toList(),
    );
    await prefs.setString(importedPhotosKey, encoded);
    return removedCount;
  }

  @override
  Future<int> cleanupOrphanedThumbnails() async => 0;

  @override
  Future<String?> storeThumbnailBytes(String photoId, Uint8List bytes) async {
    if (kIsWeb || bytes.isEmpty) return null;
    try {
      final supportDir = await getApplicationSupportDirectory();
      final thumbDir = Directory('${supportDir.path}/pixora_thumbnails');
      if (!await thumbDir.exists()) {
        await thumbDir.create(recursive: true);
      }
      final thumbFile = File('${thumbDir.path}/$photoId.png');
      await thumbFile.writeAsBytes(bytes, flush: true);
      return thumbFile.path;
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
    try {
      final codec = await ui.instantiateImageCodec(
        sourceBytes,
        targetWidth: targetWidth,
      );
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      return data?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PhotoImportProgress?> readBatchProgress() async {
    try {
      final prefs = await _preferencesProvider();
      final raw = prefs.getString(batchProgressKey);
      if (raw == null || raw.isEmpty) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final stageName = map['stage'] as String?;
      final stage = PhotoProcessingStage.values.firstWhere(
        (v) => v.name == stageName,
        orElse: () => PhotoProcessingStage.idle,
      );
      return PhotoImportProgress(
        batchId: (map['batchId'] as String?) ?? '',
        totalCount: (map['totalCount'] as num?)?.toInt() ?? 0,
        processedCount: (map['processedCount'] as num?)?.toInt() ?? 0,
        importedCount: (map['importedCount'] as num?)?.toInt() ?? 0,
        skippedDuplicateCount:
            (map['skippedDuplicateCount'] as num?)?.toInt() ?? 0,
        failedCount: (map['failedCount'] as num?)?.toInt() ?? 0,
        stage: stage,
        statusMessage: (map['statusMessage'] as String?) ?? '',
        previewAssets: (map['previewAssets'] as List<dynamic>?)
                ?.whereType<String>()
                .toList() ??
            const [],
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<PhotoAsset>> readRemainingBatchAssets() async {
    try {
      final prefs = await _preferencesProvider();
      final raw = prefs.getString(batchRemainingKey);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map((e) => PhotoAssetModel.fromJson(e).toEntity())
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
    final prefs = await _preferencesProvider();
    await prefs.setString(
      batchProgressKey,
      jsonEncode(<String, dynamic>{
        'batchId': progress.batchId,
        'totalCount': progress.totalCount,
        'processedCount': progress.processedCount,
        'importedCount': progress.importedCount,
        'skippedDuplicateCount': progress.skippedDuplicateCount,
        'failedCount': progress.failedCount,
        'stage': progress.stage.name,
        'statusMessage': progress.statusMessage,
        'previewAssets': progress.previewAssets,
      }),
    );
    await prefs.setString(
      batchRemainingKey,
      jsonEncode(
        remainingAssets
            .map((e) => PhotoAssetModel.fromEntity(e).toJson())
            .toList(),
      ),
    );
  }

  @override
  Future<void> clearBatchState() async {
    final prefs = await _preferencesProvider();
    await prefs.remove(batchProgressKey);
    await prefs.remove(batchRemainingKey);
  }
}
