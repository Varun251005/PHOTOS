import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';

/// Result summary for a Pixora-only or device-original photo deletion request.
@immutable
class PhotoDeletionReport {
  const PhotoDeletionReport({
    required this.pixoraRemovedIds,
    required this.deviceDeletedIds,
    required this.missingOriginalPhotos,
    required this.failedPhotos,
    this.permissionDenied = false,
    this.cancelled = false,
    this.message = '',
  });

  final List<String> pixoraRemovedIds;
  final List<String> deviceDeletedIds;
  final List<ImportedPhoto> missingOriginalPhotos;
  final List<ImportedPhoto> failedPhotos;
  final bool permissionDenied;
  final bool cancelled;
  final String message;

  int get pixoraRemovedCount => pixoraRemovedIds.length;
  int get deviceDeletedCount => deviceDeletedIds.length;
  int get missingOriginalCount => missingOriginalPhotos.length;
  int get failedCount => failedPhotos.length;
  bool get hasMissingOriginals => missingOriginalPhotos.isNotEmpty;
}

/// Coordinates safe Pixora-only photo removal and separate explicit
/// device-original deletion while preserving `People` profiles and keeping
/// dependent providers synchronized.
class PhotoDeletionService {
  PhotoDeletionService({
    required this.repository,
    this.onPhotosRemoved,
  });

  final PhotoImportRepository repository;
  final Future<void> Function(List<String> removedPhotoIds)? onPhotosRemoved;

  /// Default safe deletion: removes [photos] only from Pixora's local database
  /// (plus Pixora-owned thumbnails) without deleting device originals.
  Future<PhotoDeletionReport> deleteFromPixoraOnly(
    List<ImportedPhoto> photos,
  ) async {
    final ids = photos.map((p) => p.id).where((id) => id.isNotEmpty).toSet().toList();
    if (ids.isEmpty) {
      return const PhotoDeletionReport(
        pixoraRemovedIds: [],
        deviceDeletedIds: [],
        missingOriginalPhotos: [],
        failedPhotos: [],
        message: 'No photos selected.',
      );
    }

    await repository.deleteImportedPhotosFromPixora(ids);
    await onPhotosRemoved?.call(ids);

    return PhotoDeletionReport(
      pixoraRemovedIds: ids,
      deviceDeletedIds: const [],
      missingOriginalPhotos: const [],
      failedPhotos: const [],
      message: ids.length == 1
          ? 'Removed from Pixora. Original photo stays in your gallery.'
          : 'Removed ${ids.length} photos from Pixora. Device originals stay untouched.',
    );
  }

  /// Explicit destructive deletion: deletes device originals first, and removes
  /// corresponding Pixora DB records ONLY after device deletion succeeds
  /// (or when [removePixoraIfOriginalAlreadyMissing] is true for missing files).
  Future<PhotoDeletionReport> deleteOriginalFromDeviceAndPixora(
    List<ImportedPhoto> photos, {
    bool removePixoraIfOriginalAlreadyMissing = false,
  }) async {
    if (photos.isEmpty) {
      return const PhotoDeletionReport(
        pixoraRemovedIds: [],
        deviceDeletedIds: [],
        missingOriginalPhotos: [],
        failedPhotos: [],
        message: 'No photos selected.',
      );
    }

    final pixoraIdsToRemove = <String>[];
    final deviceDeletedIds = <String>[];
    final missingOriginals = <ImportedPhoto>[];
    final failedPhotos = <ImportedPhoto>[];
    var permissionDenied = false;
    var cancelled = false;
    String? platformMessage;

    final libraryPhotos = photos
        .where((p) => p.sourceType == PhotoImportSourceType.photoLibrary)
        .toList();
    final filePhotos = photos
        .where((p) => p.sourceType != PhotoImportSourceType.photoLibrary)
        .toList();

    if (libraryPhotos.isNotEmpty) {
      final res = await repository.deleteOriginalLibraryAssets(
        libraryPhotos.map((p) => p.sourceAssetId).toList(),
      );
      platformMessage = res.errorMessage;
      if (res.outcome == DeviceAssetDeleteOutcome.permissionDenied) {
        permissionDenied = true;
        failedPhotos.addAll(libraryPhotos);
      } else if (res.outcome == DeviceAssetDeleteOutcome.cancelled) {
        cancelled = true;
        failedPhotos.addAll(libraryPhotos);
      } else {
        for (final photo in libraryPhotos) {
          if (res.deletedIds.contains(photo.sourceAssetId)) {
            deviceDeletedIds.add(photo.id);
            pixoraIdsToRemove.add(photo.id);
          } else if (res.missingIds.contains(photo.sourceAssetId)) {
            missingOriginals.add(photo);
            if (removePixoraIfOriginalAlreadyMissing) {
              pixoraIdsToRemove.add(photo.id);
            }
          } else {
            failedPhotos.add(photo);
          }
        }
      }
    }

    for (final photo in filePhotos) {
      final ref = photo.sourceReference;
      if (kIsWeb || ref == null || ref.isEmpty) {
        missingOriginals.add(photo);
        if (removePixoraIfOriginalAlreadyMissing) {
          pixoraIdsToRemove.add(photo.id);
        }
        continue;
      }
      final file = File(ref);
      if (!await file.exists()) {
        missingOriginals.add(photo);
        if (removePixoraIfOriginalAlreadyMissing) {
          pixoraIdsToRemove.add(photo.id);
        }
        continue;
      }
      try {
        await file.delete();
        deviceDeletedIds.add(photo.id);
        pixoraIdsToRemove.add(photo.id);
      } catch (err) {
        platformMessage ??= 'Could not delete original file: $err';
        failedPhotos.add(photo);
      }
    }

    if (pixoraIdsToRemove.isNotEmpty) {
      await repository.deleteImportedPhotosFromPixora(pixoraIdsToRemove);
      await onPhotosRemoved?.call(pixoraIdsToRemove);
    }

    final msg = _buildMessage(
      pixoraRemovedCount: pixoraIdsToRemove.length,
      deviceDeletedCount: deviceDeletedIds.length,
      missingCount: missingOriginals.length,
      failedCount: failedPhotos.length,
      permissionDenied: permissionDenied,
      cancelled: cancelled,
      platformMessage: platformMessage,
    );

    return PhotoDeletionReport(
      pixoraRemovedIds: pixoraIdsToRemove,
      deviceDeletedIds: deviceDeletedIds,
      missingOriginalPhotos: missingOriginals,
      failedPhotos: failedPhotos,
      permissionDenied: permissionDenied,
      cancelled: cancelled,
      message: msg,
    );
  }

  static String _buildMessage({
    required int pixoraRemovedCount,
    required int deviceDeletedCount,
    required int missingCount,
    required int failedCount,
    required bool permissionDenied,
    required bool cancelled,
    String? platformMessage,
  }) {
    if (permissionDenied) {
      return platformMessage ??
          'Permission required to delete original device photos. Kept in Pixora.';
    }
    if (cancelled && deviceDeletedCount == 0) {
      return platformMessage ??
          'Device deletion cancelled. Photo kept in Pixora.';
    }
    if (missingCount > 0 && deviceDeletedCount == 0 && pixoraRemovedCount == 0) {
      return missingCount == 1
          ? 'Original file is already missing on this device. Photo kept in Pixora.'
          : '$missingCount original files are already missing on this device.';
    }
    if (failedCount > 0 && deviceDeletedCount == 0 && pixoraRemovedCount == 0) {
      return platformMessage ??
          'Could not delete original photo from device. Kept in Pixora.';
    }
    if (deviceDeletedCount > 0 && missingCount == 0 && failedCount == 0) {
      return deviceDeletedCount == 1
          ? 'Deleted original photo from device and removed from Pixora.'
          : 'Deleted $deviceDeletedCount original photos from device and Pixora.';
    }
    return 'Deleted $deviceDeletedCount original(s), removed $pixoraRemovedCount from Pixora'
        '${missingCount > 0 ? ', $missingCount missing on device' : ''}'
        '${failedCount > 0 ? ', $failedCount failed' : ''}.';
  }
}

final photoDeletionServiceProvider = Provider<PhotoDeletionService>((ref) {
  return PhotoDeletionService(
    repository: ref.watch(photoImportRepositoryProvider),
    onPhotosRemoved: (removedIds) async {
      await ref.read(favoritePhotoIdsProvider.notifier).removeAll(removedIds);
      ref.invalidate(importedPhotosProvider);
      ref.invalidate(peopleControllerProvider);
      ref.invalidate(localStorageStatsProvider);
      try {
        await ref.read(importedPhotosProvider.future);
        await ref.read(peopleControllerProvider.future);
      } catch (_) {}
    },
  );
});
