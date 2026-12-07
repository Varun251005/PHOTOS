import 'dart:typed_data';

/// Origin source from which a user selects photos to import into Pixora.
enum PhotoImportSourceType {
  photoLibrary,
  filesAndFolders,
  camera,
}

/// Lightweight selectable photo reference before local ingestion completes.
///
/// Thumbnails are loaded lazily on demand rather than holding full-resolution
/// image buffers in memory.
class PhotoAsset {
  const PhotoAsset({
    required this.id,
    required this.title,
    required this.capturedAt,
    required this.width,
    required this.height,
    required this.sourceType,
    this.filePath,
    this.inlinePreviewBytes,
    this.isLimitedAccess = false,
  });

  final String id;
  final String title;
  final DateTime capturedAt;
  final int width;
  final int height;
  final PhotoImportSourceType sourceType;
  final String? filePath;
  final Uint8List? inlinePreviewBytes;
  final bool isLimitedAccess;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoAsset && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
