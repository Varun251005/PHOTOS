import 'dart:typed_data';

/// Configuration for local on-device SCRFD + ArcFace inference.
///
/// Intentionally keeps identity matching thresholds unset (`null`) until
/// calibrated recognition thresholds are explicitly approved for production.
class AiModelConfig {
  const AiModelConfig({
    required this.scrfdModelPath,
    required this.arcfaceModelPath,
    this.detectorVersion = 'scrfd_10g',
    this.embeddingModelVersion = 'arcface_w600k_r50',
    this.maxDecodeDimension = 1024,
    this.detectionScoreThreshold = 0.5,
    this.nmsIouThreshold = 0.4,
    this.recognitionSimilarityThreshold,
    this.suggestionSimilarityThreshold,
    this.autoConfirmSimilarityThreshold,
    this.autoConfirmMargin,
    this.allowAutoConfirm = false,
  });

  final String scrfdModelPath;
  final String arcfaceModelPath;
  final String detectorVersion;
  final String embeddingModelVersion;
  final int maxDecodeDimension;
  final double detectionScoreThreshold;
  final double nmsIouThreshold;

  /// Kept `null` in production until calibrated thresholds are approved.
  final double? recognitionSimilarityThreshold;

  /// Independently configurable threshold for persisting `match_status = 'suggested'`
  /// without enabling automatic confirmation. Kept `null` in production.
  final double? suggestionSimilarityThreshold;

  /// Effective suggestion threshold (prefers [suggestionSimilarityThreshold],
  /// falling back to [recognitionSimilarityThreshold]).
  double? get effectiveSuggestionThreshold =>
      suggestionSimilarityThreshold ?? recognitionSimilarityThreshold;

  /// Calibrated threshold + top-1/top-2 margin required for automatic
  /// `confirmed` assignment when [allowAutoConfirm] is explicitly enabled.
  final double? autoConfirmSimilarityThreshold;
  final double? autoConfirmMargin;
  final bool allowAutoConfirm;
}

/// Decoded and bounded RGBA buffer ready for `TransferableTypedData` handoff.
class AiPreparedImage {
  const AiPreparedImage({
    required this.rgba,
    required this.width,
    required this.height,
    required this.originalWidth,
    required this.originalHeight,
  });

  final Uint8List rgba;
  final int width;
  final int height;
  final int originalWidth;
  final int originalHeight;

  bool get wasDownsampled =>
      width != originalWidth || height != originalHeight;
}

/// Validated face detection and 512-D L2-normalized embedding for persistence.
class DetectedFaceRecord {
  const DetectedFaceRecord({
    required this.faceIndex,
    required this.bboxLeft,
    required this.bboxTop,
    required this.bboxRight,
    required this.bboxBottom,
    required this.confidence,
    required this.landmarks,
    required this.embedding,
    required this.detectorVersion,
    required this.embeddingModelVersion,
  });

  final int faceIndex;
  final double bboxLeft;
  final double bboxTop;
  final double bboxRight;
  final double bboxBottom;
  final double confidence;
  final List<List<double>> landmarks; // 5 x [x, y]
  final Float32List embedding; // 512-D L2-normalized
  final String detectorVersion;
  final String embeddingModelVersion;
}

/// Lifecycle state values persisted per photo in `PhotoAiStates`.
abstract final class AiProcessingStatusValues {
  static const String pending = 'pending';
  static const String processing = 'processing';
  static const String completed = 'completed';
  static const String failed = 'failed';
  static const String cancelled = 'cancelled';
}

/// Lifecycle status values persisted in `FaceRecognitionResults`.
abstract final class FaceMatchStatusValues {
  static const String unidentified = 'unidentified';
  static const String suggested = 'suggested';
  static const String confirmed = 'confirmed';
}

/// Audit-trail provenance values persisted in `FaceRecognitionResults.assignmentSource`.
abstract final class FaceAssignmentSourceValues {
  static const String userConfirmed = 'user_confirmed';
  static const String autoConfirmed = 'auto_confirmed';
  static const String suggested = 'suggested';
  static const String unassigned = 'unassigned';
  static const String dismissed = 'dismissed';
}

/// Decision for how a photo should be handled given stored `PhotoAiStates`.
enum PhotoReprocessDecision {
  skipCompleted,
  regenerateEmbeddings,
  redoDetection,
  runFresh,
}

/// Detailed live progress snapshot emitted by [OnDeviceFaceRecognitionStage].
class AiBatchProgressSnapshot {
  const AiBatchProgressSnapshot({
    required this.totalSelected,
    required this.processedPhotos,
    required this.failedPhotos,
    required this.skippedCompletedPhotos,
    required this.remainingPhotos,
    required this.detectedFacesCount,
    this.currentPhotoId,
    this.currentPhotoTitle,
    this.statusLabel = 'Processing',
  });

  final int totalSelected;
  final int processedPhotos;
  final int failedPhotos;
  final int skippedCompletedPhotos;
  final int remainingPhotos;
  final int detectedFacesCount;
  final String? currentPhotoId;
  final String? currentPhotoTitle;
  final String statusLabel;
}

/// Result summary for a single sequentially processed batch.
class AiBatchRunResult {
  const AiBatchRunResult({
    required this.processedPhotos,
    required this.skippedCompletedPhotos,
    required this.failedPhotos,
    required this.detectedFacesCount,
    required this.cancelled,
    required this.usedFallback,
    this.regeneratedEmbeddingPhotos = 0,
    this.redetectedPhotos = 0,
    this.autoConfirmedFacesCount = 0,
    this.suggestedFacesCount = 0,
    this.unidentifiedFacesCount = 0,
  });

  final int processedPhotos;
  final int skippedCompletedPhotos;
  final int failedPhotos;
  final int detectedFacesCount;
  final bool cancelled;
  final bool usedFallback;
  final int regeneratedEmbeddingPhotos;
  final int redetectedPhotos;
  final int autoConfirmedFacesCount;
  final int suggestedFacesCount;
  final int unidentifiedFacesCount;
}
