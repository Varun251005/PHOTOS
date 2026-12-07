/// Current stage of the local photo import & processing pipeline.
enum PhotoProcessingStage {
  idle,
  preparing,
  importing,
  aiPlaceholder,
  completed,
  cancelled,
  failed,
}

/// Real-time progress snapshot emitted during photo import and preparation.
///
/// [recognizedPeopleCount] and [facesToReviewCount] remain `null` until actual
/// on-device face detection/recognition models run in a future phase.
class PhotoImportProgress {
  const PhotoImportProgress({
    required this.batchId,
    required this.totalCount,
    required this.processedCount,
    required this.importedCount,
    required this.skippedDuplicateCount,
    required this.failedCount,
    required this.stage,
    required this.statusMessage,
    this.errorMessage,
    this.recognizedPeopleCount,
    this.facesToReviewCount,
    this.aiProcessedPhotos,
    this.aiDetectedFacesCount,
    this.aiAutoConfirmedCount,
    this.aiSuggestedCount,
    this.aiUnidentifiedCount,
    this.aiFailedPhotos,
    this.aiSkippedPhotos,
    this.previewAssets = const [],
  });

  const PhotoImportProgress.idle()
      : batchId = '',
        totalCount = 0,
        processedCount = 0,
        importedCount = 0,
        skippedDuplicateCount = 0,
        failedCount = 0,
        stage = PhotoProcessingStage.idle,
        statusMessage = '',
        errorMessage = null,
        recognizedPeopleCount = null,
        facesToReviewCount = null,
        aiProcessedPhotos = null,
        aiDetectedFacesCount = null,
        aiAutoConfirmedCount = null,
        aiSuggestedCount = null,
        aiUnidentifiedCount = null,
        aiFailedPhotos = null,
        aiSkippedPhotos = null,
        previewAssets = const [];

  final String batchId;
  final int totalCount;
  final int processedCount;
  final int importedCount;
  final int skippedDuplicateCount;
  final int failedCount;
  final PhotoProcessingStage stage;
  final String statusMessage;
  final String? errorMessage;
  final int? recognizedPeopleCount;
  final int? facesToReviewCount;
  final int? aiProcessedPhotos;
  final int? aiDetectedFacesCount;
  final int? aiAutoConfirmedCount;
  final int? aiSuggestedCount;
  final int? aiUnidentifiedCount;
  final int? aiFailedPhotos;
  final int? aiSkippedPhotos;
  final List<String> previewAssets;

  double get fraction {
    if (totalCount <= 0) return 0.0;
    return (processedCount / totalCount).clamp(0.0, 1.0);
  }

  bool get isRunning =>
      stage == PhotoProcessingStage.preparing ||
      stage == PhotoProcessingStage.importing ||
      stage == PhotoProcessingStage.aiPlaceholder;

  bool get isComplete => stage == PhotoProcessingStage.completed;

  bool get hasAiResults =>
      recognizedPeopleCount != null && facesToReviewCount != null;

  PhotoImportProgress copyWith({
    String? batchId,
    int? totalCount,
    int? processedCount,
    int? importedCount,
    int? skippedDuplicateCount,
    int? failedCount,
    PhotoProcessingStage? stage,
    String? statusMessage,
    String? errorMessage,
    int? recognizedPeopleCount,
    int? facesToReviewCount,
    int? aiProcessedPhotos,
    int? aiDetectedFacesCount,
    int? aiAutoConfirmedCount,
    int? aiSuggestedCount,
    int? aiUnidentifiedCount,
    int? aiFailedPhotos,
    int? aiSkippedPhotos,
    List<String>? previewAssets,
  }) {
    return PhotoImportProgress(
      batchId: batchId ?? this.batchId,
      totalCount: totalCount ?? this.totalCount,
      processedCount: processedCount ?? this.processedCount,
      importedCount: importedCount ?? this.importedCount,
      skippedDuplicateCount:
          skippedDuplicateCount ?? this.skippedDuplicateCount,
      failedCount: failedCount ?? this.failedCount,
      stage: stage ?? this.stage,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: errorMessage,
      recognizedPeopleCount:
          recognizedPeopleCount ?? this.recognizedPeopleCount,
      facesToReviewCount: facesToReviewCount ?? this.facesToReviewCount,
      aiProcessedPhotos: aiProcessedPhotos ?? this.aiProcessedPhotos,
      aiDetectedFacesCount: aiDetectedFacesCount ?? this.aiDetectedFacesCount,
      aiAutoConfirmedCount: aiAutoConfirmedCount ?? this.aiAutoConfirmedCount,
      aiSuggestedCount: aiSuggestedCount ?? this.aiSuggestedCount,
      aiUnidentifiedCount: aiUnidentifiedCount ?? this.aiUnidentifiedCount,
      aiFailedPhotos: aiFailedPhotos ?? this.aiFailedPhotos,
      aiSkippedPhotos: aiSkippedPhotos ?? this.aiSkippedPhotos,
      previewAssets: previewAssets ?? this.previewAssets,
    );
  }
}
