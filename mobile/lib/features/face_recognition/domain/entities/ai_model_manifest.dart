import 'package:flutter/foundation.dart';

/// Specification for a single downloadable ONNX model artifact.
@immutable
class AiModelArtifactSpec {
  const AiModelArtifactSpec({
    required this.id,
    required this.fileName,
    required this.modelVersion,
    required this.downloadUrl,
    required this.expectedSha256,
    required this.expectedBytes,
  });

  final String id;
  final String fileName;
  final String modelVersion;
  final Uri downloadUrl;
  final String expectedSha256;
  final int expectedBytes;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'fileName': fileName,
        'modelVersion': modelVersion,
        'downloadUrl': downloadUrl.toString(),
        'expectedSha256': expectedSha256,
        'expectedBytes': expectedBytes,
      };

  factory AiModelArtifactSpec.fromJson(Map<String, dynamic> json) {
    return AiModelArtifactSpec(
      id: json['id'] as String,
      fileName: json['fileName'] as String,
      modelVersion: json['modelVersion'] as String,
      downloadUrl: Uri.parse(json['downloadUrl'] as String),
      expectedSha256: (json['expectedSha256'] as String).toLowerCase(),
      expectedBytes: json['expectedBytes'] as int,
    );
  }
}

/// Versioned manifest describing SCRFD + ArcFace ONNX artifacts, integrity
/// hashes, and commercial licensing approval state.
@immutable
class AiModelManifest {
  const AiModelManifest({
    required this.manifestVersion,
    required this.detector,
    required this.embedder,
    this.commercialLicenseVerified = false,
    this.licenseNotice =
        'Pretrained InsightFace buffalo_l weights require verified commercial redistribution rights before public release.',
  });

  final String manifestVersion;
  final AiModelArtifactSpec detector;
  final AiModelArtifactSpec embedder;

  /// Guardrail preventing redistribution or automated commercial delivery of
  /// weights until legal licensing has been explicitly cleared.
  final bool commercialLicenseVerified;
  final String licenseNotice;

  int get totalExpectedBytes => detector.expectedBytes + embedder.expectedBytes;

  List<AiModelArtifactSpec> get artifacts => [detector, embedder];

  Map<String, dynamic> toJson() => <String, dynamic>{
        'manifestVersion': manifestVersion,
        'detector': detector.toJson(),
        'embedder': embedder.toJson(),
        'commercialLicenseVerified': commercialLicenseVerified,
        'licenseNotice': licenseNotice,
      };

  factory AiModelManifest.fromJson(Map<String, dynamic> json) {
    return AiModelManifest(
      manifestVersion: json['manifestVersion'] as String,
      detector: AiModelArtifactSpec.fromJson(
        json['detector'] as Map<String, dynamic>,
      ),
      embedder: AiModelArtifactSpec.fromJson(
        json['embedder'] as Map<String, dynamic>,
      ),
      commercialLicenseVerified:
          json['commercialLicenseVerified'] as bool? ?? false,
      licenseNotice: json['licenseNotice'] as String? ?? '',
    );
  }

  /// Reference manifest matching the validated 191.3 MB buffalo_l ONNX pair.
  ///
  /// Marked `commercialLicenseVerified = false` by default so pretrained weights
  /// are never distributed or fetched commercially without explicit sign-off.
  static AiModelManifest defaultUnapprovedReference({
    Uri? scrfdUri,
    Uri? arcfaceUri,
  }) {
    return AiModelManifest(
      manifestVersion: 'buffalo_l_2026_v1',
      commercialLicenseVerified: false,
      detector: AiModelArtifactSpec(
        id: 'scrfd',
        fileName: 'scrfd_10g.onnx',
        modelVersion: 'scrfd_10g',
        downloadUrl: scrfdUri ??
            Uri.parse(
              'https://huggingface.co/globalnebula/insightface-buffalo-l-onnx/resolve/main/scrfd_10g.onnx',
            ),
        expectedSha256:
            '5838f7fe053675b1c7a08b633df49e7af5495cee0493c7dcf6697200b85b5b91',
        expectedBytes: 16923827,
      ),
      embedder: AiModelArtifactSpec(
        id: 'arcface',
        fileName: 'arcface_w600k_r50.onnx',
        modelVersion: 'arcface_w600k_r50',
        downloadUrl: arcfaceUri ??
            Uri.parse(
              'https://huggingface.co/globalnebula/insightface-buffalo-l-onnx/resolve/main/arcface_w600k_r50.onnx',
            ),
        expectedSha256:
            '4c06341c33c2ca1f86781dab0e829f88ad5b64be9fba56e56bc9ebdefc619e43',
        expectedBytes: 174383860,
      ),
    );
  }
}

/// Metadata persisted atomically beside installed ONNX models on device.
@immutable
class InstalledModelRecord {
  const InstalledModelRecord({
    required this.manifestVersion,
    required this.detectorVersion,
    required this.embeddingModelVersion,
    required this.scrfdSha256,
    required this.arcfaceSha256,
    required this.installedAtUtc,
  });

  final String manifestVersion;
  final String detectorVersion;
  final String embeddingModelVersion;
  final String scrfdSha256;
  final String arcfaceSha256;
  final DateTime installedAtUtc;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'manifestVersion': manifestVersion,
        'detectorVersion': detectorVersion,
        'embeddingModelVersion': embeddingModelVersion,
        'scrfdSha256': scrfdSha256,
        'arcfaceSha256': arcfaceSha256,
        'installedAtUtc': installedAtUtc.toUtc().toIso8601String(),
      };

  factory InstalledModelRecord.fromJson(Map<String, dynamic> json) {
    return InstalledModelRecord(
      manifestVersion: json['manifestVersion'] as String,
      detectorVersion: json['detectorVersion'] as String,
      embeddingModelVersion: json['embeddingModelVersion'] as String,
      scrfdSha256: (json['scrfdSha256'] as String).toLowerCase(),
      arcfaceSha256: (json['arcfaceSha256'] as String).toLowerCase(),
      installedAtUtc:
          DateTime.tryParse(json['installedAtUtc'] as String? ?? '')?.toUtc() ??
              DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

enum ModelProvisioningPhase {
  idle,
  downloading,
  verifying,
  paused,
  installed,
  updateAvailable,
  licenseBlocked,
  error,
}

enum ModelProvisioningErrorCode {
  none,
  licenseUnverified,
  insecureUrl,
  insufficientStorage,
  checksumMismatch,
  invalidModelFile,
  networkError,
  cancelled,
}

@immutable
class ModelProvisioningState {
  const ModelProvisioningState({
    this.phase = ModelProvisioningPhase.idle,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.partialBytesOnDisk = 0,
    this.currentArtifactName,
    this.installedRecord,
    this.updateAvailable = false,
    this.errorCode = ModelProvisioningErrorCode.none,
    this.statusMessage = 'Models checked on device.',
    this.errorMessage,
  });

  final ModelProvisioningPhase phase;
  final int downloadedBytes;
  final int totalBytes;
  final int partialBytesOnDisk;
  final String? currentArtifactName;
  final InstalledModelRecord? installedRecord;
  final bool updateAvailable;
  final ModelProvisioningErrorCode errorCode;
  final String statusMessage;
  final String? errorMessage;

  bool get isDownloading =>
      phase == ModelProvisioningPhase.downloading ||
      phase == ModelProvisioningPhase.verifying;

  double get progressFraction {
    if (totalBytes <= 0) return 0.0;
    return (downloadedBytes / totalBytes).clamp(0.0, 1.0);
  }

  ModelProvisioningState copyWith({
    ModelProvisioningPhase? phase,
    int? downloadedBytes,
    int? totalBytes,
    int? partialBytesOnDisk,
    String? currentArtifactName,
    bool clearArtifactName = false,
    InstalledModelRecord? installedRecord,
    bool clearInstalledRecord = false,
    bool? updateAvailable,
    ModelProvisioningErrorCode? errorCode,
    String? statusMessage,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ModelProvisioningState(
      phase: phase ?? this.phase,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      partialBytesOnDisk: partialBytesOnDisk ?? this.partialBytesOnDisk,
      currentArtifactName: clearArtifactName
          ? null
          : (currentArtifactName ?? this.currentArtifactName),
      installedRecord: clearInstalledRecord
          ? null
          : (installedRecord ?? this.installedRecord),
      updateAvailable: updateAvailable ?? this.updateAvailable,
      errorCode: errorCode ?? this.errorCode,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
