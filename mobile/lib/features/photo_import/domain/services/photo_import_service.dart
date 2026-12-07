import 'dart:typed_data';

import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';

/// Coordinates device permission checks, source picking, and library pagination.
class PhotoImportService {
  const PhotoImportService(this._repository);

  final PhotoImportRepository _repository;

  Future<PhotoPermissionState> checkPermission() =>
      _repository.checkPermission();

  Future<PhotoPermissionState> requestPermission() =>
      _repository.requestFullOrCurrentPermission();

  Future<PhotoPermissionState> chooseSelectedPhotos() =>
      _repository.requestLimitedSelection();

  Future<void> openSettings() => _repository.openAppSettings();

  Future<PhotoLibraryPage> loadLibraryPage({
    required int page,
    int pageSize = 60,
  }) {
    return _repository.loadLibraryPage(page: page, pageSize: pageSize);
  }

  Future<Uint8List?> loadThumbnail(PhotoAsset asset, {int size = 256}) =>
      _repository.loadThumbnailBytes(asset, size: size);

  Future<List<PhotoAsset>> pickFilesOrFolder() =>
      _repository.pickFromFilesAndFolders();

  Future<PhotoAsset?> takePhoto() => _repository.captureFromCamera();

  Future<List<ImportedPhoto>> getImportedPhotos() =>
      _repository.getImportedPhotos();
}
