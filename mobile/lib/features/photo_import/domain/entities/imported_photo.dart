import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

/// Processing lifecycle status for an individual imported photo record.
enum PhotoProcessingStatus {
  pending,
  imported,
  failed,
}

/// Locally stored metadata for a photo imported into Pixora.
///
/// Original user files are never moved, renamed, or deleted.
class ImportedPhoto {
  const ImportedPhoto({
    required this.id,
    required this.sourceAssetId,
    required this.sourceType,
    required this.displayName,
    required this.capturedAt,
    required this.width,
    required this.height,
    required this.importedAt,
    required this.processingStatus,
    this.thumbnailPath,
    this.sourceReference,
    this.isLimitedAccess = false,
  });

  final String id;
  final String sourceAssetId;
  final PhotoImportSourceType sourceType;
  final String displayName;
  final DateTime capturedAt;
  final int width;
  final int height;
  final String? thumbnailPath;
  final String? sourceReference;
  final bool isLimitedAccess;
  final DateTime importedAt;
  final PhotoProcessingStatus processingStatus;

  ImportedPhoto copyWith({
    String? thumbnailPath,
    PhotoProcessingStatus? processingStatus,
  }) {
    return ImportedPhoto(
      id: id,
      sourceAssetId: sourceAssetId,
      sourceType: sourceType,
      displayName: displayName,
      capturedAt: capturedAt,
      width: width,
      height: height,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      sourceReference: sourceReference,
      isLimitedAccess: isLimitedAccess,
      importedAt: importedAt,
      processingStatus: processingStatus ?? this.processingStatus,
    );
  }
}
