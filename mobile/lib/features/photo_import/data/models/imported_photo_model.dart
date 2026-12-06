import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

/// Serializable metadata record for locally imported photos.
class ImportedPhotoModel {
  const ImportedPhotoModel({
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

  factory ImportedPhotoModel.fromEntity(ImportedPhoto entity) {
    return ImportedPhotoModel(
      id: entity.id,
      sourceAssetId: entity.sourceAssetId,
      sourceType: entity.sourceType,
      displayName: entity.displayName,
      capturedAt: entity.capturedAt,
      width: entity.width,
      height: entity.height,
      thumbnailPath: entity.thumbnailPath,
      sourceReference: entity.sourceReference,
      isLimitedAccess: entity.isLimitedAccess,
      importedAt: entity.importedAt,
      processingStatus: entity.processingStatus,
    );
  }

  ImportedPhoto toEntity() {
    return ImportedPhoto(
      id: id,
      sourceAssetId: sourceAssetId,
      sourceType: sourceType,
      displayName: displayName,
      capturedAt: capturedAt,
      width: width,
      height: height,
      thumbnailPath: thumbnailPath,
      sourceReference: sourceReference,
      isLimitedAccess: isLimitedAccess,
      importedAt: importedAt,
      processingStatus: processingStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'sourceAssetId': sourceAssetId,
      'sourceType': sourceType.name,
      'displayName': displayName,
      'capturedAt': capturedAt.toUtc().toIso8601String(),
      'width': width,
      'height': height,
      'thumbnailPath': thumbnailPath,
      'sourceReference': sourceReference,
      'isLimitedAccess': isLimitedAccess,
      'importedAt': importedAt.toUtc().toIso8601String(),
      'processingStatus': processingStatus.name,
    };
  }

  factory ImportedPhotoModel.fromJson(Map<String, dynamic> json) {
    final sourceName = json['sourceType'] as String?;
    final statusName = json['processingStatus'] as String?;

    return ImportedPhotoModel(
      id: json['id'] as String,
      sourceAssetId: json['sourceAssetId'] as String,
      sourceType: PhotoImportSourceType.values.firstWhere(
        (v) => v.name == sourceName,
        orElse: () => PhotoImportSourceType.photoLibrary,
      ),
      displayName: (json['displayName'] as String?) ?? 'Photo',
      capturedAt: DateTime.parse(json['capturedAt'] as String),
      width: (json['width'] as num?)?.toInt() ?? 0,
      height: (json['height'] as num?)?.toInt() ?? 0,
      thumbnailPath: json['thumbnailPath'] as String?,
      sourceReference: json['sourceReference'] as String?,
      isLimitedAccess: (json['isLimitedAccess'] as bool?) ?? false,
      importedAt: DateTime.parse(json['importedAt'] as String),
      processingStatus: PhotoProcessingStatus.values.firstWhere(
        (v) => v.name == statusName,
        orElse: () => PhotoProcessingStatus.imported,
      ),
    );
  }
}
