import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/photo_import/data/datasources/file_import_datasource.dart';
import 'package:pixora/features/photo_import/data/datasources/local_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';

/// Concrete [PhotoImportRepository] coordinating OS permissions, asset queries,
/// non-destructive local metadata indexing, and app-private thumbnail storage.
class PhotoImportRepositoryImpl implements PhotoImportRepository {
  PhotoImportRepositoryImpl({
    required this.libraryDataSource,
    required this.fileDataSource,
    required this.localStorage,
  });

  final PhotoLibraryDataSource libraryDataSource;
  final FileImportDataSource fileDataSource;
  final LocalPhotoStorage localStorage;
  final Random _random = Random();

  @override
  Future<PhotoPermissionState> checkPermission() =>
      libraryDataSource.checkPermission();

  @override
  Future<PhotoPermissionState> requestFullOrCurrentPermission() =>
      libraryDataSource.requestPermission();

  @override
  Future<PhotoPermissionState> requestLimitedSelection() =>
      libraryDataSource.presentLimitedPicker();

  @override
  Future<void> openAppSettings() => libraryDataSource.openSettings();

  @override
  Future<PhotoLibraryPage> loadLibraryPage({
    required int page,
    required int pageSize,
  }) {
    return libraryDataSource.fetchPage(page: page, pageSize: pageSize);
  }

  @override
  Future<Uint8List?> loadThumbnailBytes(
    PhotoAsset asset, {
    int size = 256,
  }) async {
    if (asset.inlinePreviewBytes != null) {
      return asset.inlinePreviewBytes;
    }
    if (asset.sourceType == PhotoImportSourceType.photoLibrary) {
      return libraryDataSource.fetchThumbnail(asset.id, size: size);
    }
    if (!kIsWeb && asset.filePath != null) {
      try {
        final rawBytes = await File(asset.filePath!).readAsBytes();
        return await localStorage.generateOptimizedThumbnail(
          rawBytes,
          targetWidth: size,
        );
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  Future<String?> loadOriginalFilePath(ImportedPhoto photo) async {
    if (!kIsWeb) {
      final ref = photo.sourceReference;
      if (ref != null && ref.isNotEmpty) {
        final f = File(ref);
        if (await f.exists()) return ref;
      }
    }
    if (photo.sourceType == PhotoImportSourceType.photoLibrary) {
      return libraryDataSource.fetchOriginalFilePath(photo.sourceAssetId);
    }
    return null;
  }

  @override
  Future<Uint8List?> loadOriginalBytes(ImportedPhoto photo) async {
    if (!kIsWeb) {
      final ref = photo.sourceReference;
      if (ref != null && ref.isNotEmpty) {
        final f = File(ref);
        if (await f.exists()) {
          return await f.readAsBytes();
        }
      }
    }
    if (photo.sourceType == PhotoImportSourceType.photoLibrary) {
      return libraryDataSource.fetchOriginalBytes(photo.sourceAssetId);
    }
    return null;
  }

  @override
  Future<Uint8List?> loadLibraryThumbnailBytes(
    String assetId, {
    int size = 512,
  }) {
    return libraryDataSource.fetchThumbnail(assetId, size: size);
  }

  @override
  Future<int> deleteImportedPhotosFromPixora(List<String> photoIds) {
    return localStorage.deleteImportedPhotos(photoIds);
  }

  @override
  Future<DeviceAssetDeleteResult> deleteOriginalLibraryAssets(
    List<String> assetIds,
  ) {
    return libraryDataSource.deleteOriginalAssets(assetIds);
  }

  @override
  Future<List<PhotoAsset>> pickFromFilesAndFolders() =>
      fileDataSource.pickFilesOrFolder();

  @override
  Future<PhotoAsset?> captureFromCamera() => fileDataSource.capturePhoto();

  @override
  Future<List<ImportedPhoto>> getImportedPhotos() =>
      localStorage.readImportedPhotos();

  @override
  Future<List<ImportedPhoto>> getImportedPhotosPage({
    required int limit,
    required int offset,
  }) {
    return localStorage.readImportedPhotosPage(limit: limit, offset: offset);
  }

  @override
  Future<PhotoImportProgress?> getRecoverableBatchState() =>
      localStorage.readBatchProgress();

  @override
  Future<void> saveBatchProgress(
    PhotoImportProgress progress,
    List<PhotoAsset> remainingAssets,
  ) {
    return localStorage.writeBatchState(progress, remainingAssets);
  }

  @override
  Future<List<PhotoAsset>> getRemainingBatchAssets() =>
      localStorage.readRemainingBatchAssets();

  @override
  Future<void> clearBatchState() => localStorage.clearBatchState();

  @override
  Future<ImportedPhoto?> ingestSingleAsset(PhotoAsset asset) async {
    // Prevent duplicate imports of the same source asset.
    if (await localStorage.hasSourceAsset(asset.id)) {
      return null;
    }

    if (!kIsWeb &&
        asset.sourceType != PhotoImportSourceType.photoLibrary &&
        asset.filePath != null) {
      final sourceFile = File(asset.filePath!);
      if (!await sourceFile.exists()) {
        throw PhotoImportException(
          'Source photo file is missing: ${asset.title}',
        );
      }
    }

    final now = DateTime.now().toUtc();
    final id = _generateImportedId(now);

    final thumbBytes = await loadThumbnailBytes(asset, size: 360);
    String? storedThumbPath;
    if (thumbBytes != null && thumbBytes.isNotEmpty) {
      storedThumbPath = await localStorage.storeThumbnailBytes(id, thumbBytes);
    }

    final thumbnailSucceeded =
        kIsWeb ? thumbBytes != null : storedThumbPath != null;

    final record = ImportedPhoto(
      id: id,
      sourceAssetId: asset.id,
      sourceType: asset.sourceType,
      displayName: asset.title,
      capturedAt: asset.capturedAt,
      width: asset.width,
      height: asset.height,
      thumbnailPath: storedThumbPath,
      sourceReference: asset.filePath ?? asset.id,
      isLimitedAccess: asset.isLimitedAccess,
      importedAt: now,
      processingStatus: thumbnailSucceeded
          ? PhotoProcessingStatus.imported
          : PhotoProcessingStatus.failed,
    );

    await localStorage.saveImportedPhoto(record);
    return record;
  }

  @override
  Future<int> retryFailedThumbnails() async {
    final all = await localStorage.readImportedPhotos();
    final failed = all
        .where((p) => p.processingStatus == PhotoProcessingStatus.failed)
        .toList();
    var recovered = 0;

    for (final photo in failed) {
      final asset = PhotoAsset(
        id: photo.sourceAssetId,
        title: photo.displayName,
        capturedAt: photo.capturedAt,
        width: photo.width,
        height: photo.height,
        sourceType: photo.sourceType,
        filePath: photo.sourceType == PhotoImportSourceType.photoLibrary
            ? null
            : photo.sourceReference,
        isLimitedAccess: photo.isLimitedAccess,
      );
      final thumbBytes = await loadThumbnailBytes(asset, size: 360);
      if (thumbBytes == null || thumbBytes.isEmpty) continue;

      final storedPath =
          await localStorage.storeThumbnailBytes(photo.id, thumbBytes);
      if (storedPath != null || kIsWeb) {
        await localStorage.updateImportedPhoto(
          photo.copyWith(
            thumbnailPath: storedPath,
            processingStatus: PhotoProcessingStatus.imported,
          ),
        );
        recovered++;
      }
    }
    return recovered;
  }

  String _generateImportedId(DateTime now) {
    final suffix = _random.nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return 'img_${now.microsecondsSinceEpoch}_$suffix';
  }
}
