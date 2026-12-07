import 'dart:typed_data';

import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';

/// Abstraction for on-device AI stages (SCRFD + ArcFace) behind photo import.
///
/// The placeholder implementation leaves face counts `null` rather than
/// fabricating recognition numbers when ONNX models are unavailable.
abstract interface class FaceRecognitionStage {
  Future<({int? recognizedPeopleCount, int? facesToReviewCount})> analyzeBatch({
    required int importedCount,
    List<ImportedPhoto> importedPhotos = const [],
    Map<String, Uint8List> inlineBytesByAssetId = const {},
    bool Function()? isCancelled,
  });
}

/// Optional extension for stages supporting cooperative cancellation.
abstract interface class CancellableFaceRecognitionStage
    implements FaceRecognitionStage {
  void requestCancel();
}

/// Placeholder stage used when SCRFD + ArcFace models are not provisioned.
class PlaceholderFaceRecognitionStage implements FaceRecognitionStage {
  const PlaceholderFaceRecognitionStage();

  @override
  Future<({int? recognizedPeopleCount, int? facesToReviewCount})> analyzeBatch({
    required int importedCount,
    List<ImportedPhoto> importedPhotos = const [],
    Map<String, Uint8List> inlineBytesByAssetId = const {},
    bool Function()? isCancelled,
  }) async {
    return (recognizedPeopleCount: null, facesToReviewCount: null);
  }
}

/// Processes selected photos individually, emitting real progress events and
/// persisting recoverable batch state across interruptions or restarts.
class PhotoProcessingService {
  PhotoProcessingService({
    required this._repository,
    this._faceStage = const PlaceholderFaceRecognitionStage(),
  });

  final PhotoImportRepository _repository;
  final FaceRecognitionStage _faceStage;

  bool _cancelRequested = false;

  void requestCancel() {
    _cancelRequested = true;
    final stage = _faceStage;
    if (stage is CancellableFaceRecognitionStage) {
      stage.requestCancel();
    }
  }

  Future<PhotoImportProgress?> loadRecoverableProgress() =>
      _repository.getRecoverableBatchState();

  Future<List<PhotoAsset>> loadRemainingAssets() =>
      _repository.getRemainingBatchAssets();

  Future<void> clearRecoverableProgress() => _repository.clearBatchState();

  /// Ingests [assets] one by one, deduplicating and storing local thumbnails,
  /// then runs [FaceRecognitionStage] without blocking background continuation.
  Stream<PhotoImportProgress> processAssets({
    required List<PhotoAsset> assets,
    PhotoImportProgress? resumeFrom,
  }) async* {
    _cancelRequested = false;

    final uniqueAssets = _deduplicateInput(assets);
    final batchId = resumeFrom?.batchId.isNotEmpty == true
        ? resumeFrom!.batchId
        : 'batch_${DateTime.now().microsecondsSinceEpoch}';
    final totalCount =
        resumeFrom != null && resumeFrom.totalCount > uniqueAssets.length
            ? resumeFrom.totalCount
            : uniqueAssets.length;
    var processed = resumeFrom?.processedCount ?? 0;
    var imported = resumeFrom?.importedCount ?? 0;
    var skipped = resumeFrom?.skippedDuplicateCount ?? 0;
    var failed = resumeFrom?.failedCount ?? 0;
    final importedBatchPhotos = <ImportedPhoto>[];
    final inlineBytesByAssetId = <String, Uint8List>{};
    final previewIds = uniqueAssets.take(4).map((a) => a.id).toList();

    var progress = PhotoImportProgress(
      batchId: batchId,
      totalCount: totalCount,
      processedCount: processed,
      importedCount: imported,
      skippedDuplicateCount: skipped,
      failedCount: failed,
      stage: PhotoProcessingStage.preparing,
      statusMessage: 'Preparing $totalCount photos on device...',
      previewAssets: previewIds,
    );
    await _repository.saveBatchProgress(progress, uniqueAssets);
    yield progress;

    if (uniqueAssets.isEmpty) {
      final completed = progress.copyWith(
        stage: PhotoProcessingStage.completed,
        statusMessage: 'All photos processed.',
      );
      await _repository.clearBatchState();
      yield completed;
      return;
    }

    for (var i = 0; i < uniqueAssets.length; i++) {
      if (_cancelRequested) {
        final cancelled = progress.copyWith(
          stage: PhotoProcessingStage.cancelled,
          statusMessage:
              'Import paused after $processed of $totalCount photos.',
        );
        await _repository.saveBatchProgress(
          cancelled,
          uniqueAssets.sublist(i),
        );
        yield cancelled;
        return;
      }

      final asset = uniqueAssets[i];
      try {
        final ingested = await _repository.ingestSingleAsset(asset);
        if (ingested != null) {
          if (ingested.processingStatus == PhotoProcessingStatus.failed) {
            failed++;
          } else {
            imported++;
            importedBatchPhotos.add(ingested);
            if (asset.inlinePreviewBytes != null) {
              inlineBytesByAssetId[asset.id] = asset.inlinePreviewBytes!;
            }
          }
        } else {
          skipped++;
        }
      } catch (_) {
        failed++;
      }

      processed++;
      final remaining =
          i + 1 < uniqueAssets.length ? uniqueAssets.sublist(i + 1) : <PhotoAsset>[];

      progress = progress.copyWith(
        processedCount: processed,
        importedCount: imported,
        skippedDuplicateCount: skipped,
        failedCount: failed,
        stage: PhotoProcessingStage.importing,
        statusMessage: '$processed of $totalCount photos · Saving thumbnails locally',
      );
      await _repository.saveBatchProgress(progress, remaining);
      yield progress;

      // Yield briefly to keep UI frame animations smooth across large batches.
      await Future<void>.delayed(const Duration(milliseconds: 24));
    }

    progress = progress.copyWith(
      stage: PhotoProcessingStage.aiPlaceholder,
      statusMessage: importedBatchPhotos.isEmpty
          ? 'Preparing on-device face grouping stage...'
          : 'Scanning ${importedBatchPhotos.length} imported photos on device...',
    );
    yield progress;

    int? recognizedPeopleCount;
    int? facesToReviewCount;
    int? aiProcessedPhotos;
    int? aiDetectedFacesCount;
    int? aiAutoConfirmedCount;
    int? aiSuggestedCount;
    int? aiUnidentifiedCount;
    int? aiFailedPhotos;
    int? aiSkippedPhotos;

    final stage = _faceStage;
    if (stage is OnDeviceFaceRecognitionStage) {
      final detailed = await stage.analyzeImportBatchDetailed(
        importedPhotos: importedBatchPhotos,
        inlineBytesByAssetId: inlineBytesByAssetId,
        isCancelled: () => _cancelRequested,
      );
      if (detailed != null) {
        aiProcessedPhotos = detailed.processedPhotos;
        aiDetectedFacesCount = detailed.detectedFacesCount;
        aiAutoConfirmedCount = detailed.autoConfirmedFacesCount;
        aiSuggestedCount = detailed.suggestedFacesCount;
        aiUnidentifiedCount = detailed.unidentifiedFacesCount;
        aiFailedPhotos = detailed.failedPhotos;
        aiSkippedPhotos = detailed.skippedCompletedPhotos;
        recognizedPeopleCount = detailed.autoConfirmedFacesCount;
        facesToReviewCount =
            detailed.suggestedFacesCount + detailed.unidentifiedFacesCount;
      } else {
        final fallbackResult = await stage.fallbackStage.analyzeBatch(
          importedCount: imported,
          importedPhotos: importedBatchPhotos,
          inlineBytesByAssetId: inlineBytesByAssetId,
          isCancelled: () => _cancelRequested,
        );
        recognizedPeopleCount = fallbackResult.recognizedPeopleCount;
        facesToReviewCount = fallbackResult.facesToReviewCount;
      }
    } else {
      final aiResult = await _faceStage.analyzeBatch(
        importedCount: imported,
        importedPhotos: importedBatchPhotos,
        inlineBytesByAssetId: inlineBytesByAssetId,
        isCancelled: () => _cancelRequested,
      );
      recognizedPeopleCount = aiResult.recognizedPeopleCount;
      facesToReviewCount = aiResult.facesToReviewCount;
    }

    final completed = progress.copyWith(
      stage: PhotoProcessingStage.completed,
      statusMessage: '$imported of $totalCount photos tucked in.',
      recognizedPeopleCount: recognizedPeopleCount,
      facesToReviewCount: facesToReviewCount,
      aiProcessedPhotos: aiProcessedPhotos,
      aiDetectedFacesCount: aiDetectedFacesCount,
      aiAutoConfirmedCount: aiAutoConfirmedCount,
      aiSuggestedCount: aiSuggestedCount,
      aiUnidentifiedCount: aiUnidentifiedCount,
      aiFailedPhotos: aiFailedPhotos,
      aiSkippedPhotos: aiSkippedPhotos,
    );
    await _repository.clearBatchState();
    yield completed;
  }

  List<PhotoAsset> _deduplicateInput(List<PhotoAsset> input) {
    final seen = <String>{};
    final result = <PhotoAsset>[];
    for (final asset in input) {
      if (seen.add(asset.id)) {
        result.add(asset);
      }
    }
    return result;
  }
}
