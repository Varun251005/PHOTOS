import 'dart:typed_data';

import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';

/// Paginated response from device photo library queries.
class PhotoLibraryPage {
  const PhotoLibraryPage({
    required this.assets,
    required this.totalCount,
    required this.hasMore,
  });

  final List<PhotoAsset> assets;
  final int totalCount;
  final bool hasMore;
}

/// Repository boundary for photo permissions, source selection, and local storage.
abstract interface class PhotoImportRepository {
  Future<PhotoPermissionState> checkPermission();
  Future<PhotoPermissionState> requestFullOrCurrentPermission();
  Future<PhotoPermissionState> requestLimitedSelection();
  Future<void> openAppSettings();

  Future<PhotoLibraryPage> loadLibraryPage({
    required int page,
    required int pageSize,
  });

  Future<Uint8List?> loadThumbnailBytes(
    PhotoAsset asset, {
    int size = 256,
  });

  Future<String?> loadOriginalFilePath(ImportedPhoto photo);
  Future<Uint8List?> loadOriginalBytes(ImportedPhoto photo);
  Future<Uint8List?> loadLibraryThumbnailBytes(String assetId, {int size = 512});
  Future<int> deleteImportedPhotosFromPixora(List<String> photoIds);
  Future<DeviceAssetDeleteResult> deleteOriginalLibraryAssets(
    List<String> assetIds,
  );

  Future<List<PhotoAsset>> pickFromFilesAndFolders();
  Future<PhotoAsset?> captureFromCamera();

  Future<List<ImportedPhoto>> getImportedPhotos();
  Future<List<ImportedPhoto>> getImportedPhotosPage({
    required int limit,
    required int offset,
  });
  Future<PhotoImportProgress?> getRecoverableBatchState();
  Future<void> saveBatchProgress(PhotoImportProgress progress, List<PhotoAsset> remainingAssets);
  Future<List<PhotoAsset>> getRemainingBatchAssets();
  Future<void> clearBatchState();

  /// Imports [asset] into local storage and generates an optimized thumbnail,
  /// returning the created record or `null` if [asset] was already imported.
  Future<ImportedPhoto?> ingestSingleAsset(PhotoAsset asset);

  /// Retries thumbnail generation for photos marked [PhotoProcessingStatus.failed].
  Future<int> retryFailedThumbnails();
}
