import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

/// Serializable data-transfer model for [PhotoAsset] batch recovery.
class PhotoAssetModel {
  const PhotoAssetModel({
    required this.id,
    required this.title,
    required this.capturedAt,
    required this.width,
    required this.height,
    required this.sourceType,
    this.filePath,
    this.isLimitedAccess = false,
  });

  final String id;
  final String title;
  final DateTime capturedAt;
  final int width;
  final int height;
  final PhotoImportSourceType sourceType;
  final String? filePath;
  final bool isLimitedAccess;

  factory PhotoAssetModel.fromEntity(PhotoAsset entity) {
    return PhotoAssetModel(
      id: entity.id,
      title: entity.title,
      capturedAt: entity.capturedAt,
      width: entity.width,
      height: entity.height,
      sourceType: entity.sourceType,
      filePath: entity.filePath,
      isLimitedAccess: entity.isLimitedAccess,
    );
  }

  PhotoAsset toEntity() {
    return PhotoAsset(
      id: id,
      title: title,
      capturedAt: capturedAt,
      width: width,
      height: height,
      sourceType: sourceType,
      filePath: filePath,
      isLimitedAccess: isLimitedAccess,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'capturedAt': capturedAt.toUtc().toIso8601String(),
      'width': width,
      'height': height,
      'sourceType': sourceType.name,
      'filePath': filePath,
      'isLimitedAccess': isLimitedAccess,
    };
  }

  factory PhotoAssetModel.fromJson(Map<String, dynamic> json) {
    final sourceName = json['sourceType'] as String?;
    final sourceType = PhotoImportSourceType.values.firstWhere(
      (value) => value.name == sourceName,
      orElse: () => PhotoImportSourceType.photoLibrary,
    );

    return PhotoAssetModel(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Photo',
      capturedAt: DateTime.parse(json['capturedAt'] as String),
      width: (json['width'] as num?)?.toInt() ?? 0,
      height: (json['height'] as num?)?.toInt() ?? 0,
      sourceType: sourceType,
      filePath: json['filePath'] as String?,
      isLimitedAccess: (json['isLimitedAccess'] as bool?) ?? false,
    );
  }
}
