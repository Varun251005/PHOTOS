import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pixora/core/errors/app_exceptions.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

/// Abstraction for picking image files/folders or capturing a new photo.
abstract interface class FileImportDataSource {
  Future<List<PhotoAsset>> pickFilesOrFolder();
  Future<PhotoAsset?> capturePhoto();
}

/// Implementation backed by `file_picker` and `image_picker`.
class DeviceFileImportDataSource implements FileImportDataSource {
  DeviceFileImportDataSource({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  static const Set<String> _supportedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
    'heif',
  };

  @override
  Future<List<PhotoAsset>> pickFilesOrFolder() async {
    try {
      if (!kIsWeb &&
          (Platform.isAndroid ||
              Platform.isLinux ||
              Platform.isMacOS ||
              Platform.isWindows)) {
        final dirUri = await FilePicker.pickDirectory(
          dialogTitle: 'Choose a photo folder',
        );
        if (dirUri != null) {
          if (dirUri.scheme == 'file') {
            return _scanDirectoryForImages(Directory.fromUri(dirUri));
          }
          // Non-file tree URIs (e.g. Android SAF content://) fall through
          // to multi-image picker so users can select files inside the folder.
        }
      }

      final picked = await FilePicker.pickFiles(
        dialogTitle: 'Select photos to import',
        type: FileType.image,
      );
      if (picked.isEmpty) {
        return const [];
      }

      final results = <PhotoAsset>[];
      for (final file in picked) {
        final size = file.lengthSync() ?? await file.length() ?? 0;
        final id = _stableFileId(file.path ?? file.uri.toString(), size);
        DateTime capturedAt = DateTime.now();
        if (!kIsWeb && file.path != null) {
          try {
            capturedAt = File(file.path!).lastModifiedSync();
          } catch (_) {}
        }
        Uint8List? previewBytes;
        if (kIsWeb || file.path == null) {
          try {
            previewBytes = await file.readAsBytes();
          } catch (_) {}
        }
        results.add(
          PhotoAsset(
            id: id,
            title: file.name,
            capturedAt: capturedAt,
            width: 0,
            height: 0,
            sourceType: PhotoImportSourceType.filesAndFolders,
            filePath: file.path,
            inlinePreviewBytes: previewBytes,
          ),
        );
      }
      return results;
    } on PlatformException catch (error) {
      throw PhotoImportException(
        error.message ?? 'Could not open file picker.',
      );
    } catch (error) {
      throw PhotoImportException('File selection failed: $error');
    }
  }

  @override
  Future<PhotoAsset?> capturePhoto() async {
    try {
      final captured = await _imagePicker.pickImage(
        source: ImageSource.camera,
        requestFullMetadata: false,
      );
      if (captured == null) {
        return null;
      }

      Uint8List? previewBytes;
      if (kIsWeb) {
        previewBytes = await captured.readAsBytes();
      }

      return PhotoAsset(
        id: 'cam_${DateTime.now().microsecondsSinceEpoch}_${captured.name}',
        title: captured.name,
        capturedAt: DateTime.now(),
        width: 0,
        height: 0,
        sourceType: PhotoImportSourceType.camera,
        filePath: kIsWeb ? null : captured.path,
        inlinePreviewBytes: previewBytes,
      );
    } on PlatformException catch (error) {
      throw PhotoImportException(
        error.message ?? 'Could not access the camera.',
      );
    } catch (error) {
      throw PhotoImportException('Camera capture failed: $error');
    }
  }

  Future<List<PhotoAsset>> _scanDirectoryForImages(Directory directory) async {
    final assets = <PhotoAsset>[];
    if (!await directory.exists()) return assets;

    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.isNotEmpty
          ? entity.uri.pathSegments.last
          : entity.path;
      final dotIndex = name.lastIndexOf('.');
      if (dotIndex < 0) continue;
      final ext = name.substring(dotIndex + 1).toLowerCase();
      if (!_supportedExtensions.contains(ext)) continue;

      try {
        final stat = await entity.stat();
        assets.add(
          PhotoAsset(
            id: _stableFileId(entity.path, stat.size),
            title: name,
            capturedAt: stat.modified,
            width: 0,
            height: 0,
            sourceType: PhotoImportSourceType.filesAndFolders,
            filePath: entity.path,
          ),
        );
      } catch (_) {
        // Skip unreadable files without failing the entire folder import.
      }
    }

    assets.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
    return assets;
  }

  String _stableFileId(String pathOrName, int size) {
    return 'file_${pathOrName.hashCode}_$size';
  }
}
