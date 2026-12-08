import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:pixora/features/ai_spike/persistent_ai_worker.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/data/services/image_decoder_preparer.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/services/photo_processing_service.dart';

/// Worker boundary invoked by [OnDeviceFaceRecognitionStage].
///
/// Decouples sequential worker lifecycle (init once, sequential infer, cancel,
/// dispose) so production runs use [PersistentAiWorkerAdapter] while tests can
/// substitute a deterministic in-memory worker without native ONNX binaries.
abstract interface class FaceInferenceWorker {
  Future<void> initialize(AiModelConfig config);

  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  });

  void requestCancel();

  Future<void> dispose();
}

/// Production [FaceInferenceWorker] backed by [PersistentAiWorker].
class PersistentAiWorkerAdapter implements FaceInferenceWorker {
  PersistentAiWorker? _worker;
  int? _activeBatchId;
  bool _cancelRequested = false;

  @override
  Future<void> initialize(AiModelConfig config) async {
    _cancelRequested = false;
    if (_worker != null && _worker!.isReady) return;
    final worker = PersistentAiWorker();
    _worker = worker;
    await worker.initialize(
      scrfdModelPath: config.scrfdModelPath,
      arcfaceModelPath: config.arcfaceModelPath,
    );
  }

  @override
  Future<List<PrototypeFaceResult>> processPreparedImage({
    required String photoId,
    required AiPreparedImage image,
    required AiModelConfig config,
    bool Function()? isCancelled,
  }) async {
    final worker = _worker;
    if (worker == null || !worker.isReady) {
      throw StateError('PersistentAiWorkerAdapter is not initialized.');
    }
    if (_cancelRequested || (isCancelled?.call() ?? false)) {
      throw const AiProcessingCancelledException(
        'Cancelled before submitting image to worker.',
      );
    }

    List<PrototypeFaceResult>? detected;
    Object? itemError;
    var cancelled = false;

    final completerDone = worker.processBatch(
      [
        AiWorkerTask(
          id: photoId,
          predecodedRgba: image.rgba,
          width: image.width,
          height: image.height,
          confThreshold: config.detectionScoreThreshold,
          nmsThreshold: config.nmsIouThreshold,
        ),
      ],
      onBatchId: (batchId) {
        _activeBatchId = batchId;
        if (_cancelRequested || (isCancelled?.call() ?? false)) {
          worker.cancelBatch(batchId);
        }
      },
      onEvent: (event) {
        if (event is AiWorkerBatchProgress) {
          if (_cancelRequested || (isCancelled?.call() ?? false)) {
            final bid = _activeBatchId;
            if (bid != null) worker.cancelBatch(bid);
          }
        } else if (event is AiWorkerItemSuccess) {
          detected = event.faces;
        } else if (event is AiWorkerItemFailure) {
          itemError = StateError(event.error);
        } else if (event is AiWorkerBatchDone) {
          _activeBatchId = null;
          cancelled = event.cancelled;
        }
      },
    );

    final done = await completerDone;
    _activeBatchId = null;
    if (cancelled || done.cancelled || _cancelRequested || (isCancelled?.call() ?? false)) {
      throw AiProcessingCancelledException('Cancelled during $photoId inference.');
    }
    if (itemError != null) {
      throw itemError!;
    }
    return detected ?? const [];
  }

  @override
  void requestCancel() {
    _cancelRequested = true;
    final worker = _worker;
    if (worker == null || !worker.isReady) return;
    final activeId = _activeBatchId;
    if (activeId != null) {
      worker.cancelBatch(activeId);
    } else {
      worker.cancelAll();
    }
  }

  @override
  Future<void> dispose() async {
    _cancelRequested = true;
    final worker = _worker;
    _worker = null;
    _activeBatchId = null;
    await worker?.dispose();
  }
}

/// Async execution mutex shared across import-triggered and explicit
/// Organize-Faces AI batches so overlapping ONNX worker batches never occur.
class AiBatchExecutionGate {
  Future<void> _tail = Future<void>.value();

  Future<T> runExclusive<T>(Future<T> Function() action) {
    final prev = _tail.catchError((_) {});
    final completer = Completer<T>();
    final next = prev.then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    _tail = next.catchError((_) {});
    return completer.future;
  }
}

/// Production [FaceRecognitionStage] wrapping a sequential persistent worker
/// and Drift persistence, with automatic [PlaceholderFaceRecognitionStage]
/// fallback when model weights are not yet provisioned on device.
class OnDeviceFaceRecognitionStage
    implements CancellableFaceRecognitionStage {
  OnDeviceFaceRecognitionStage({
    required this.store,
    this.config,
    this.readinessResolver,
    this.isFaceRecognitionEnabled,
    this.executionGate,
    FaceInferenceWorker Function()? workerFactory,
    this.loadPhotoBytes = defaultLoadEncodedPhotoBytes,
    this.prepareEncodedImage = defaultPrepareEncodedImage,
    this.fallbackStage = const PlaceholderFaceRecognitionStage(),
    this.disposeWorkerAfterBatch = true,
    bool? isDebugBuildOverride,
    this.debugLogSink,
  })  : _workerFactory = workerFactory ?? PersistentAiWorkerAdapter.new,
        _isDebugBuild = isDebugBuildOverride ?? kDebugMode;

  final DriftFaceDetectionStore store;
  final AiModelConfig? config;
  final Future<AiModelReadinessReport> Function()? readinessResolver;
  final bool Function()? isFaceRecognitionEnabled;
  final AiBatchExecutionGate? executionGate;
  final FaceInferenceWorker Function() _workerFactory;
  final PhotoEncodedBytesLoader loadPhotoBytes;
  final PhotoRgbaPreparer prepareEncodedImage;
  final FaceRecognitionStage fallbackStage;
  final bool disposeWorkerAfterBatch;
  final bool _isDebugBuild;
  final void Function(String message)? debugLogSink;

  FaceInferenceWorker? _worker;
  Future<FaceInferenceWorker>? _initFuture;
  Future<void>? _disposeFuture;
  Future<void>? _batchTail;
  bool _initialized = false;
  bool _cancelRequested = false;

  /// Total number of worker initializations performed by this stage instance.
  int workerInitCount = 0;

  /// Whether a persistent worker isolate is currently initialized and active.
  bool get isWorkerActive => _initialized && _worker != null;

  /// Returns `true` when running on a supported native platform and both
  /// configured ONNX model files exist locally.
  bool get modelsAvailable {
    final cfg = config;
    if (kIsWeb || cfg == null) return false;
    return File(cfg.scrfdModelPath).existsSync() &&
        File(cfg.arcfaceModelPath).existsSync();
  }

  Future<FaceInferenceWorker> _ensureWorkerInitialized(AiModelConfig cfg) async {
    if (_disposeFuture != null) {
      await _disposeFuture;
    }
    if (_initialized && _worker != null) {
      return _worker!;
    }
    if (_initFuture != null) {
      return _initFuture!;
    }
    final completer = Completer<FaceInferenceWorker>();
    _initFuture = completer.future;

    () async {
      final worker = _workerFactory();
      try {
        workerInitCount++;
        await worker.initialize(cfg);
        _worker = worker;
        _initialized = true;
        completer.complete(worker);
      } catch (e, st) {
        _worker = null;
        _initialized = false;
        _initFuture = null;
        await worker.dispose();
        completer.completeError(e, st);
      }
    }();

    return _initFuture!;
  }

  Future<void> _shutdownWorker() {
    if (_disposeFuture != null) {
      return _disposeFuture!;
    }
    late final Future<void> future;
    future = () async {
      try {
        final inFlight = _initFuture;
        if (inFlight != null) {
          try {
            await inFlight;
          } catch (_) {}
        }
        final worker = _worker;
        _worker = null;
        _initialized = false;
        _initFuture = null;
        await worker?.dispose();
      } finally {
        if (identical(_disposeFuture, future)) {
          _disposeFuture = null;
        }
      }
    }();
    _disposeFuture = future;
    return future;
  }

  @override
  void requestCancel() {
    _cancelRequested = true;
    _worker?.requestCancel();
  }

  Future<void> dispose() async {
    _cancelRequested = true;
    _worker?.requestCancel();
    await _shutdownWorker();
  }

  bool _isBatchCancelled(bool Function()? externalCancel) {
    return _cancelRequested || (externalCancel?.call() ?? false);
  }

  @override
  Future<({int? recognizedPeopleCount, int? facesToReviewCount})> analyzeBatch({
    required int importedCount,
    List<ImportedPhoto> importedPhotos = const [],
    Map<String, Uint8List> inlineBytesByAssetId = const {},
    bool Function()? isCancelled,
  }) async {
    if (importedPhotos.isEmpty || !(isFaceRecognitionEnabled?.call() ?? true)) {
      return fallbackStage.analyzeBatch(
        importedCount: importedCount,
        importedPhotos: importedPhotos,
        inlineBytesByAssetId: inlineBytesByAssetId,
        isCancelled: isCancelled,
      );
    }

    AiModelConfig? effectiveConfig = modelsAvailable ? config : null;
    if (effectiveConfig == null && readinessResolver != null) {
      final readiness = await readinessResolver!();
      if (readiness.isReady && readiness.config != null) {
        effectiveConfig = readiness.config;
      }
    }

    if (effectiveConfig == null || !_hasLocalModels(effectiveConfig)) {
      return fallbackStage.analyzeBatch(
        importedCount: importedCount,
        importedPhotos: importedPhotos,
        inlineBytesByAssetId: inlineBytesByAssetId,
        isCancelled: isCancelled,
      );
    }

    final batchResult = await analyzeExplicitBatch(
      photos: importedPhotos,
      overrideConfig: effectiveConfig,
      inlineBytesByAssetId: inlineBytesByAssetId,
      isCancelled: isCancelled,
    );

    if (batchResult.usedFallback) {
      return fallbackStage.analyzeBatch(
        importedCount: importedCount,
        importedPhotos: importedPhotos,
        inlineBytesByAssetId: inlineBytesByAssetId,
        isCancelled: isCancelled,
      );
    }

    final pendingReviewTotal = await store.countPendingReviewFaces();
    return (
      recognizedPeopleCount: batchResult.autoConfirmedFacesCount,
      facesToReviewCount: pendingReviewTotal,
    );
  }

  /// Runs import-time on-device AI analysis and returns the full
  /// [AiBatchRunResult] breakdown, or `null` when AI models are not ready or
  /// face recognition is disabled.
  Future<AiBatchRunResult?> analyzeImportBatchDetailed({
    required List<ImportedPhoto> importedPhotos,
    Map<String, Uint8List> inlineBytesByAssetId = const {},
    bool Function()? isCancelled,
  }) async {
    if (importedPhotos.isEmpty || !(isFaceRecognitionEnabled?.call() ?? true)) {
      return null;
    }

    AiModelConfig? effectiveConfig = modelsAvailable ? config : null;
    if (effectiveConfig == null && readinessResolver != null) {
      final readiness = await readinessResolver!();
      if (readiness.isReady && readiness.config != null) {
        effectiveConfig = readiness.config;
      }
    }

    if (effectiveConfig == null || !_hasLocalModels(effectiveConfig)) {
      return null;
    }

    final batchResult = await analyzeExplicitBatch(
      photos: importedPhotos,
      overrideConfig: effectiveConfig,
      inlineBytesByAssetId: inlineBytesByAssetId,
      isCancelled: isCancelled,
    );
    if (batchResult.usedFallback) {
      return null;
    }
    return batchResult;
  }

  static bool _hasLocalModels(AiModelConfig cfg) {
    if (kIsWeb) return false;
    return File(cfg.scrfdModelPath).existsSync() &&
        File(cfg.arcfaceModelPath).existsSync();
  }

  /// Recovers interrupted stale `processing` records and retries only photos
  /// already selected for AI processing without scanning the entire library.
  Future<AiBatchRunResult> recoverInterruptedBatch({
    Map<String, Uint8List> inlineBytesByAssetId = const {},
    bool Function()? isCancelled,
    void Function(int completed, int total, ImportedPhoto photo)? onProgress,
    void Function(AiBatchProgressSnapshot snapshot)? onDetailedProgress,
  }) async {
    final cfg = config;
    if (!modelsAvailable || cfg == null) {
      await store.recoverStaleProcessingStates();
      return const AiBatchRunResult(
        processedPhotos: 0,
        skippedCompletedPhotos: 0,
        failedPhotos: 0,
        detectedFacesCount: 0,
        cancelled: false,
        usedFallback: true,
      );
    }

    await store.recoverStaleProcessingStates();
    final recoverable = await store.readRecoverableAiPhotos(
      detectorVersion: cfg.detectorVersion,
      embeddingModelVersion: cfg.embeddingModelVersion,
    );
    if (recoverable.isEmpty) {
      return const AiBatchRunResult(
        processedPhotos: 0,
        skippedCompletedPhotos: 0,
        failedPhotos: 0,
        detectedFacesCount: 0,
        cancelled: false,
        usedFallback: false,
      );
    }
    return analyzeExplicitBatch(
      photos: recoverable,
      inlineBytesByAssetId: inlineBytesByAssetId,
      isCancelled: isCancelled,
      onProgress: onProgress,
      onDetailedProgress: onDetailedProgress,
    );
  }

  /// Processes only explicitly provided [photos] sequentially using one shared
  /// persistent worker, persisting embeddings & states transactionally in Drift.
  ///
  /// Concurrent calls are serialized so at most one batch executes at a time.
  Future<AiBatchRunResult> analyzeExplicitBatch({
    required List<ImportedPhoto> photos,
    AiModelConfig? overrideConfig,
    Map<String, Uint8List> inlineBytesByAssetId = const {},
    bool Function()? isCancelled,
    void Function(int completed, int total, ImportedPhoto photo)? onProgress,
    void Function(AiBatchProgressSnapshot snapshot)? onDetailedProgress,
  }) {
    final gate = executionGate;
    if (gate != null) {
      return gate.runExclusive(
        () => _runSerializedBatch(
          photos: photos,
          overrideConfig: overrideConfig,
          inlineBytesByAssetId: inlineBytesByAssetId,
          isCancelled: isCancelled,
          onProgress: onProgress,
          onDetailedProgress: onDetailedProgress,
        ),
      );
    }
    final prev = _batchTail ?? Future<void>.value();
    final completer = Completer<AiBatchRunResult>();
    final nextTail = prev.catchError((_) {}).then((_) async {
      try {
        final result = await _runSerializedBatch(
          photos: photos,
          overrideConfig: overrideConfig,
          inlineBytesByAssetId: inlineBytesByAssetId,
          isCancelled: isCancelled,
          onProgress: onProgress,
          onDetailedProgress: onDetailedProgress,
        );
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    _batchTail = nextTail;
    nextTail.whenComplete(() {
      if (identical(_batchTail, nextTail)) {
        _batchTail = null;
      }
    });
    return completer.future;
  }

  Future<AiBatchRunResult> _runSerializedBatch({
    required List<ImportedPhoto> photos,
    AiModelConfig? overrideConfig,
    required Map<String, Uint8List> inlineBytesByAssetId,
    bool Function()? isCancelled,
    void Function(int completed, int total, ImportedPhoto photo)? onProgress,
    void Function(AiBatchProgressSnapshot snapshot)? onDetailedProgress,
  }) async {
    final cfg = overrideConfig ?? config;
    if (cfg == null || !_hasLocalModels(cfg)) {
      return const AiBatchRunResult(
        processedPhotos: 0,
        skippedCompletedPhotos: 0,
        failedPhotos: 0,
        detectedFacesCount: 0,
        cancelled: false,
        usedFallback: true,
      );
    }

    _cancelRequested = false;
    var processed = 0;
    var skippedCompleted = 0;
    var failed = 0;
    var detectedTotal = 0;
    var autoConfirmedFaces = 0;
    var suggestedFaces = 0;
    var unidentifiedFaces = 0;
    var regeneratedEmbeddings = 0;
    var redetected = 0;
    var cancelled = false;

    try {
      // Recover any stale interrupted rows and mark explicit batch items pending
      // before reading or decoding so crash before first item is still recoverable.
      await store.recoverStaleProcessingStates();
      await store.ensureBatchPhotosQueued(
        photos: photos,
        detectorVersion: cfg.detectorVersion,
        embeddingModelVersion: cfg.embeddingModelVersion,
      );

      for (var i = 0; i < photos.length; i++) {
        final photo = photos[i];

        // Checkpoint 1: before starting/reading next photo.
        if (_isBatchCancelled(isCancelled)) {
          cancelled = true;
          final priorDecision = await store.evaluatePhotoProcessing(
            photo.id,
            detectorVersion: cfg.detectorVersion,
            embeddingModelVersion: cfg.embeddingModelVersion,
          );
          if (priorDecision != PhotoReprocessDecision.skipCompleted) {
            await store.markPhotoCancelled(
              photoId: photo.id,
              detectorVersion: cfg.detectorVersion,
              embeddingModelVersion: cfg.embeddingModelVersion,
            );
          }
          break;
        }

        final decision = await store.evaluatePhotoProcessing(
          photo.id,
          detectorVersion: cfg.detectorVersion,
          embeddingModelVersion: cfg.embeddingModelVersion,
        );
        if (decision == PhotoReprocessDecision.skipCompleted) {
          skippedCompleted++;
          onProgress?.call(i + 1, photos.length, photo);
          onDetailedProgress?.call(
            AiBatchProgressSnapshot(
              totalSelected: photos.length,
              processedPhotos: processed,
              failedPhotos: failed,
              skippedCompletedPhotos: skippedCompleted,
              remainingPhotos: photos.length - (i + 1),
              detectedFacesCount: detectedTotal,
              currentPhotoId: photo.id,
              currentPhotoTitle: photo.displayName,
              statusLabel: 'Skipped completed',
            ),
          );
          continue;
        }

        onDetailedProgress?.call(
          AiBatchProgressSnapshot(
            totalSelected: photos.length,
            processedPhotos: processed,
            failedPhotos: failed,
            skippedCompletedPhotos: skippedCompleted,
            remainingPhotos: photos.length - i,
            detectedFacesCount: detectedTotal,
            currentPhotoId: photo.id,
            currentPhotoTitle: photo.displayName,
            statusLabel: _initialized ? 'Processing' : 'Loading models',
          ),
        );

        final worker = await _ensureWorkerInitialized(cfg);
        await store.markPhotoProcessing(
          photoId: photo.id,
          detectorVersion: cfg.detectorVersion,
          embeddingModelVersion: cfg.embeddingModelVersion,
        );

        try {
          // Checkpoint 2: before reading photo bytes.
          if (_isBatchCancelled(isCancelled)) {
            throw const AiProcessingCancelledException(
              'Cancelled before reading photo.',
            );
          }

          final encoded = await loadPhotoBytes(
            photo,
            inlineBytes: inlineBytesByAssetId[photo.sourceAssetId],
          );
          final prepared = await prepareEncodedImage(
            encoded,
            maxDimension: cfg.maxDecodeDimension,
            knownWidth: photo.width,
            knownHeight: photo.height,
          );

          // Checkpoint 3: after image decoding, before worker SCRFD inference.
          if (_isBatchCancelled(isCancelled)) {
            throw const AiProcessingCancelledException(
              'Cancelled after image decoding.',
            );
          }

          final rawFaces = await worker.processPreparedImage(
            photoId: photo.id,
            image: prepared,
            config: cfg,
            isCancelled: () => _isBatchCancelled(isCancelled),
          );

          if (_isDebugBuild) {
            final thresholdText = cfg.recognitionSimilarityThreshold != null
                ? cfg.recognitionSimilarityThreshold!.toStringAsFixed(4)
                : 'null';
            (debugLogSink ?? debugPrint)(
              '[PixoraAI] onnx_inference_complete photo_id=${jsonEncode(photo.id)} '
              'detected_faces=${rawFaces.length} '
              'detector=${cfg.detectorVersion} '
              'embedder=${cfg.embeddingModelVersion} '
              'threshold=$thresholdText',
            );
          }

          // Checkpoint 4: before Drift database persistence.
          if (_isBatchCancelled(isCancelled)) {
            throw const AiProcessingCancelledException(
              'Cancelled before Drift persistence.',
            );
          }

          final scaleX = prepared.originalWidth / prepared.width;
          final scaleY = prepared.originalHeight / prepared.height;

          final records = <DetectedFaceRecord>[];
          for (var faceIdx = 0; faceIdx < rawFaces.length; faceIdx++) {
            final f = rawFaces[faceIdx];
            final normed = DriftFaceDetectionStore.validateAndNormalizeEmbedding(
              f.embedding,
            );
            records.add(
              DetectedFaceRecord(
                faceIndex: faceIdx,
                bboxLeft: f.bbox[0] * scaleX,
                bboxTop: f.bbox[1] * scaleY,
                bboxRight: f.bbox[2] * scaleX,
                bboxBottom: f.bbox[3] * scaleY,
                confidence: f.score,
                landmarks: f.landmarks
                    .map((pt) => [pt[0] * scaleX, pt[1] * scaleY])
                    .toList(),
                embedding: normed,
                detectorVersion: cfg.detectorVersion,
                embeddingModelVersion: cfg.embeddingModelVersion,
              ),
            );
          }

          final persistenceSummary = await store.saveCompletedPhotoDetections(
            photoId: photo.id,
            faces: records,
            detectorVersion: cfg.detectorVersion,
            embeddingModelVersion: cfg.embeddingModelVersion,
            recognitionSimilarityThreshold: cfg.recognitionSimilarityThreshold,
            suggestionSimilarityThreshold: cfg.effectiveSuggestionThreshold,
            autoConfirmSimilarityThreshold: cfg.autoConfirmSimilarityThreshold,
            autoConfirmMargin: cfg.autoConfirmMargin,
            allowAutoConfirm: cfg.allowAutoConfirm,
          );
          detectedTotal += records.length;
          autoConfirmedFaces += persistenceSummary.autoConfirmedCount;
          suggestedFaces += persistenceSummary.suggestedCount;
          unidentifiedFaces += persistenceSummary.unidentifiedCount;
          processed++;
          if (decision == PhotoReprocessDecision.regenerateEmbeddings) {
            regeneratedEmbeddings++;
          } else if (decision == PhotoReprocessDecision.redoDetection) {
            redetected++;
          }
        } on AiProcessingCancelledException {
          cancelled = true;
          await store.markPhotoCancelled(
            photoId: photo.id,
            detectorVersion: cfg.detectorVersion,
            embeddingModelVersion: cfg.embeddingModelVersion,
          );
          break;
        } catch (e) {
          failed++;
          await store.markPhotoFailed(
            photoId: photo.id,
            detectorVersion: cfg.detectorVersion,
            embeddingModelVersion: cfg.embeddingModelVersion,
            errorMessage: e.toString(),
          );
        }

        onProgress?.call(i + 1, photos.length, photo);
        onDetailedProgress?.call(
          AiBatchProgressSnapshot(
            totalSelected: photos.length,
            processedPhotos: processed,
            failedPhotos: failed,
            skippedCompletedPhotos: skippedCompleted,
            remainingPhotos: photos.length - (i + 1),
            detectedFacesCount: detectedTotal,
            currentPhotoId: photo.id,
            currentPhotoTitle: photo.displayName,
            statusLabel: 'Processing',
          ),
        );
      }
    } finally {
      if (disposeWorkerAfterBatch) {
        await _shutdownWorker();
      }
    }

    return AiBatchRunResult(
      processedPhotos: processed,
      skippedCompletedPhotos: skippedCompleted,
      failedPhotos: failed,
      detectedFacesCount: detectedTotal,
      autoConfirmedFacesCount: autoConfirmedFaces,
      suggestedFacesCount: suggestedFaces,
      unidentifiedFacesCount: unidentifiedFaces,
      cancelled: cancelled,
      usedFallback: false,
      regeneratedEmbeddingPhotos: regeneratedEmbeddings,
      redetectedPhotos: redetected,
    );
  }
}
