import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';

/// Outcome of requesting OS/gallery deletion for device-original assets.
enum DeviceAssetDeleteOutcome {
  deleted,
  alreadyMissing,
  permissionDenied,
  cancelled,
  failed,
}

/// Structured result returned by [PhotoLibraryDataSource.deleteOriginalAssets].
class DeviceAssetDeleteResult {
  const DeviceAssetDeleteResult({
    required this.deletedIds,
    required this.missingIds,
    required this.failedIds,
    required this.outcome,
    this.errorMessage,
  });

  final Set<String> deletedIds;
  final Set<String> missingIds;
  final Set<String> failedIds;
  final DeviceAssetDeleteOutcome outcome;
  final String? errorMessage;
}

/// Platform abstraction around `photo_manager` for device gallery permissions,
/// lazy paginated thumbnail queries, original file lookup, and explicit delete.
abstract interface class PhotoLibraryDataSource {
  Future<PhotoPermissionState> checkPermission();
  Future<PhotoPermissionState> requestPermission();
  Future<PhotoPermissionState> presentLimitedPicker();
  Future<void> openSettings();
  Future<PhotoLibraryPage> fetchPage({required int page, required int pageSize});
  Future<Uint8List?> fetchThumbnail(String assetId, {int size = 256});
  Future<String?> fetchOriginalFilePath(String assetId);
  Future<Uint8List?> fetchOriginalBytes(String assetId);
  Future<DeviceAssetDeleteResult> deleteOriginalAssets(List<String> assetIds);
}

/// Device gallery implementation backed by `photo_manager`.
class DevicePhotoLibraryDataSource implements PhotoLibraryDataSource {
  DevicePhotoLibraryDataSource();

  static const PermissionRequestOption _imageOnlyPermission =
      PermissionRequestOption(
    iosAccessLevel: IosAccessLevel.readWrite,
    androidPermission: AndroidPermission(
      type: RequestType.image,
      mediaLocation: false,
    ),
  );

  final Map<String, AssetEntity> _assetCache = <String, AssetEntity>{};
  bool _hasRequestedOnce = false;

  @override
  Future<PhotoPermissionState> checkPermission() async {
    if (kIsWeb) {
      return PhotoPermissionState.denied;
    }
    try {
      final state = await PhotoManager.getPermissionState(
        requestOption: _imageOnlyPermission,
      );
      return _mapPermissionState(state, fromRequest: false);
    } on MissingPluginException {
      return PhotoPermissionState.denied;
    } catch (error) {
      throw PhotoImportException('Failed to check photo permissions: $error');
    }
  }

  @override
  Future<PhotoPermissionState> requestPermission() async {
    if (kIsWeb) {
      return PhotoPermissionState.denied;
    }
    try {
      _hasRequestedOnce = true;
      final state = await PhotoManager.requestPermissionExtend(
        requestOption: _imageOnlyPermission,
      );
      return _mapPermissionState(state, fromRequest: true);
    } on MissingPluginException {
      return PhotoPermissionState.denied;
    } catch (error) {
      throw PhotoImportException('Failed to request photo permissions: $error');
    }
  }

  @override
  Future<PhotoPermissionState> presentLimitedPicker() async {
    if (kIsWeb) {
      return PhotoPermissionState.denied;
    }
    try {
      final current = await checkPermission();
      if (!current.hasAccess) {
        final requested = await requestPermission();
        if (!requested.hasAccess) {
          return requested;
        }
      }
      await PhotoManager.presentLimited(type: RequestType.image);
      return checkPermission();
    } on MissingPluginException {
      return PhotoPermissionState.denied;
    } catch (error) {
      throw PhotoImportException(
        'Could not open selected-photo chooser: $error',
      );
    }
  }

  @override
  Future<void> openSettings() async {
    if (kIsWeb) return;
    await PhotoManager.openSetting();
  }

  @override
  Future<PhotoLibraryPage> fetchPage({
    required int page,
    required int pageSize,
  }) async {
    if (kIsWeb) {
      return const PhotoLibraryPage(assets: [], totalCount: 0, hasMore: false);
    }
    try {
      final permission = await checkPermission();
      if (!permission.hasAccess) {
        throw const PhotoImportException(
          'Photo library access has not been granted.',
        );
      }

      final albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        onlyAll: true,
        filterOption: FilterOptionGroup(
          orders: const [
            OrderOption(type: OrderOptionType.createDate, asc: false),
          ],
        ),
      );

      if (albums.isEmpty) {
        return const PhotoLibraryPage(
          assets: [],
          totalCount: 0,
          hasMore: false,
        );
      }

      final recentAlbum = albums.first;
      final totalCount = await recentAlbum.assetCountAsync;
      if (totalCount == 0) {
        return const PhotoLibraryPage(
          assets: [],
          totalCount: 0,
          hasMore: false,
        );
      }

      final entities = await recentAlbum.getAssetListPaged(
        page: page,
        size: pageSize,
      );

      final isLimited = permission == PhotoPermissionState.limited;
      final assets = entities.map((entity) {
        _assetCache[entity.id] = entity;
        return PhotoAsset(
          id: entity.id,
          title: entity.title ?? 'Photo',
          capturedAt: entity.createDateTime,
          width: entity.width,
          height: entity.height,
          sourceType: PhotoImportSourceType.photoLibrary,
          isLimitedAccess: isLimited,
        );
      }).toList();

      final loadedSoFar = (page * pageSize) + assets.length;
      return PhotoLibraryPage(
        assets: assets,
        totalCount: totalCount,
        hasMore: loadedSoFar < totalCount && assets.isNotEmpty,
      );
    } on PhotoImportException {
      rethrow;
    } catch (error) {
      throw PhotoImportException('Failed to load device photos: $error');
    }
  }

  @override
  Future<Uint8List?> fetchThumbnail(String assetId, {int size = 256}) async {
    if (kIsWeb) return null;
    try {
      final entity = _assetCache[assetId] ?? await AssetEntity.fromId(assetId);
      if (entity == null) return null;
      _assetCache[assetId] = entity;
      return await entity.thumbnailDataWithSize(
        ThumbnailSize.square(size),
        quality: 82,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> fetchOriginalFilePath(String assetId) async {
    if (kIsWeb) return null;
    try {
      final entity = _assetCache[assetId] ?? await AssetEntity.fromId(assetId);
      if (entity == null) return null;
      _assetCache[assetId] = entity;
      final file = await entity.originFile ?? await entity.file;
      if (file == null || !await file.exists()) return null;
      return file.path;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Uint8List?> fetchOriginalBytes(String assetId) async {
    if (kIsWeb) return null;
    try {
      final entity = _assetCache[assetId] ?? await AssetEntity.fromId(assetId);
      if (entity == null) return null;
      _assetCache[assetId] = entity;
      final file = await entity.originFile ?? await entity.file;
      if (file != null && await file.exists()) {
        return await file.readAsBytes();
      }
      return await entity.originBytes;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DeviceAssetDeleteResult> deleteOriginalAssets(
    List<String> assetIds,
  ) async {
    if (kIsWeb) {
      return const DeviceAssetDeleteResult(
        deletedIds: {},
        missingIds: {},
        failedIds: {},
        outcome: DeviceAssetDeleteOutcome.failed,
        errorMessage: 'Deleting original gallery files is not supported on Web.',
      );
    }
    final uniqueIds = assetIds.where((id) => id.isNotEmpty).toSet().toList();
    if (uniqueIds.isEmpty) {
      return const DeviceAssetDeleteResult(
        deletedIds: {},
        missingIds: {},
        failedIds: {},
        outcome: DeviceAssetDeleteOutcome.deleted,
      );
    }

    try {
      var permission = await checkPermission();
      if (!permission.hasAccess) {
        permission = await requestPermission();
      }
      if (!permission.hasAccess) {
        return DeviceAssetDeleteResult(
          deletedIds: const {},
          missingIds: const {},
          failedIds: uniqueIds.toSet(),
          outcome: DeviceAssetDeleteOutcome.permissionDenied,
          errorMessage:
              'Photo library permission is required to delete original photos from the device.',
        );
      }

      final existingIds = <String>[];
      final missingIds = <String>{};
      for (final id in uniqueIds) {
        final entity = _assetCache[id] ?? await AssetEntity.fromId(id);
        final exists = entity != null && await entity.exists;
        if (exists) {
          _assetCache[id] = entity;
          existingIds.add(id);
        } else {
          _assetCache.remove(id);
          missingIds.add(id);
        }
      }

      if (existingIds.isEmpty) {
        return DeviceAssetDeleteResult(
          deletedIds: const {},
          missingIds: missingIds,
          failedIds: const {},
          outcome: DeviceAssetDeleteOutcome.alreadyMissing,
          errorMessage:
              'Original photo could not be found in the device gallery.',
        );
      }

      final deleted = await PhotoManager.editor.deleteWithIds(existingIds);
      final deletedSet = deleted.toSet();
      for (final id in deletedSet) {
        _assetCache.remove(id);
      }
      final failedSet =
          existingIds.where((id) => !deletedSet.contains(id)).toSet();

      if (deletedSet.isEmpty && failedSet.isNotEmpty) {
        return DeviceAssetDeleteResult(
          deletedIds: const {},
          missingIds: missingIds,
          failedIds: failedSet,
          outcome: DeviceAssetDeleteOutcome.cancelled,
          errorMessage:
              'Device deletion was cancelled or denied by the system dialog.',
        );
      }

      return DeviceAssetDeleteResult(
        deletedIds: deletedSet,
        missingIds: missingIds,
        failedIds: failedSet,
        outcome: deletedSet.isNotEmpty
            ? DeviceAssetDeleteOutcome.deleted
            : DeviceAssetDeleteOutcome.failed,
        errorMessage: failedSet.isNotEmpty
            ? 'Some original photos were not deleted by the system.'
            : null,
      );
    } on MissingPluginException {
      return DeviceAssetDeleteResult(
        deletedIds: const {},
        missingIds: const {},
        failedIds: uniqueIds.toSet(),
        outcome: DeviceAssetDeleteOutcome.failed,
        errorMessage: 'Platform media deletion plugin is unavailable.',
      );
    } catch (error) {
      return DeviceAssetDeleteResult(
        deletedIds: const {},
        missingIds: const {},
        failedIds: uniqueIds.toSet(),
        outcome: DeviceAssetDeleteOutcome.failed,
        errorMessage: 'Could not delete original photo from device: $error',
      );
    }
  }

  PhotoPermissionState _mapPermissionState(
    PermissionState state, {
    required bool fromRequest,
  }) {
    return switch (state) {
      PermissionState.authorized => PhotoPermissionState.authorized,
      PermissionState.limited => PhotoPermissionState.limited,
      PermissionState.notDetermined => PhotoPermissionState.notDetermined,
      PermissionState.restricted => PhotoPermissionState.permanentlyDenied,
      PermissionState.denied => fromRequest || _hasRequestedOnce
          ? PhotoPermissionState.permanentlyDenied
          : PhotoPermissionState.denied,
    };
  }
}
