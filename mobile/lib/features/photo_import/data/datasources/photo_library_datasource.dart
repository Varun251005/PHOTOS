import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';

/// Platform abstraction around `photo_manager` for device gallery permissions
/// and lazy paginated thumbnail queries.
abstract interface class PhotoLibraryDataSource {
  Future<PhotoPermissionState> checkPermission();
  Future<PhotoPermissionState> requestPermission();
  Future<PhotoPermissionState> presentLimitedPicker();
  Future<void> openSettings();
  Future<PhotoLibraryPage> fetchPage({required int page, required int pageSize});
  Future<Uint8List?> fetchThumbnail(String assetId, {int size = 256});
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
