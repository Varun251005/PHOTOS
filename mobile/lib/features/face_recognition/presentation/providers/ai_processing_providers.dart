import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_provisioning_service.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/ai_model_manifest.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/settings/presentation/providers/settings_providers.dart';

export 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart'
    show aiModelReadinessServiceProvider;

/// User-facing phases for explicit on-device AI processing.
enum AiBatchUiPhase {
  idle,
  checkingModels,
  running,
  cancelled,
  completed,
  modelsUnavailable,
  error,
}

@immutable
class ExplicitAiBatchState {
  const ExplicitAiBatchState({
    this.phase = AiBatchUiPhase.idle,
    this.readiness,
    this.totalSelected = 0,
    this.processedCount = 0,
    this.failedCount = 0,
    this.skippedCompletedCount = 0,
    this.remainingCount = 0,
    this.detectedFacesCount = 0,
    this.recoverableCount = 0,
    this.recoverablePhotos = const [],
    this.currentPhotoTitle,
    this.statusMessage = 'Select photos to organize faces privately on device.',
    this.errorMessage,
    this.usedFallback = false,
  });

  final AiModelReadinessReport? readiness;
  final AiBatchUiPhase phase;
  final int totalSelected;
  final int processedCount;
  final int failedCount;
  final int skippedCompletedCount;
  final int remainingCount;
  final int detectedFacesCount;
  final int recoverableCount;
  final List<ImportedPhoto> recoverablePhotos;
  final String? currentPhotoTitle;
  final String statusMessage;
  final String? errorMessage;
  final bool usedFallback;

  bool get isRunning =>
      phase == AiBatchUiPhase.checkingModels || phase == AiBatchUiPhase.running;

  double get progressFraction {
    if (totalSelected <= 0) return 0.0;
    final done = (totalSelected - remainingCount).clamp(0, totalSelected);
    return (done / totalSelected).clamp(0.0, 1.0);
  }

  String get phaseLabel => switch (phase) {
        AiBatchUiPhase.idle => 'Ready',
        AiBatchUiPhase.checkingModels => 'Checking models',
        AiBatchUiPhase.running => 'Processing on device',
        AiBatchUiPhase.cancelled => 'Paused / Cancelled',
        AiBatchUiPhase.completed => 'Completed',
        AiBatchUiPhase.modelsUnavailable => 'Models unavailable',
        AiBatchUiPhase.error => 'Attention needed',
      };

  ExplicitAiBatchState copyWith({
    AiBatchUiPhase? phase,
    AiModelReadinessReport? readiness,
    int? totalSelected,
    int? processedCount,
    int? failedCount,
    int? skippedCompletedCount,
    int? remainingCount,
    int? detectedFacesCount,
    int? recoverableCount,
    List<ImportedPhoto>? recoverablePhotos,
    String? currentPhotoTitle,
    bool clearCurrentPhoto = false,
    String? statusMessage,
    String? errorMessage,
    bool clearError = false,
    bool? usedFallback,
  }) {
    return ExplicitAiBatchState(
      phase: phase ?? this.phase,
      readiness: readiness ?? this.readiness,
      totalSelected: totalSelected ?? this.totalSelected,
      processedCount: processedCount ?? this.processedCount,
      failedCount: failedCount ?? this.failedCount,
      skippedCompletedCount:
          skippedCompletedCount ?? this.skippedCompletedCount,
      remainingCount: remainingCount ?? this.remainingCount,
      detectedFacesCount: detectedFacesCount ?? this.detectedFacesCount,
      recoverableCount: recoverableCount ?? this.recoverableCount,
      recoverablePhotos: recoverablePhotos ?? this.recoverablePhotos,
      currentPhotoTitle: clearCurrentPhoto
          ? null
          : (currentPhotoTitle ?? this.currentPhotoTitle),
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      usedFallback: usedFallback ?? this.usedFallback,
    );
  }
}

final aiModelReadinessProvider =
    FutureProvider<AiModelReadinessReport>((ref) async {
  final service = ref.watch(aiModelReadinessServiceProvider);
  final overrideConfig = ref.watch(faceRecognitionConfigProvider);
  return service.checkReadiness(overrideConfig: overrideConfig);
});

/// Coordinates explicit user-triggered AI batches, model readiness checks,
/// cancellation, and interrupted-batch resumption without ever running
/// automatic full-library scanning.
class ExplicitAiProcessingController extends Notifier<ExplicitAiBatchState> {
  OnDeviceFaceRecognitionStage? _ownedStage;
  OnDeviceFaceRecognitionStage? _activeStage;
  bool _disposed = false;
  bool _hasStartedOrRefreshed = false;

  @override
  ExplicitAiBatchState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      final owned = _ownedStage;
      _ownedStage = null;
      _activeStage = null;
      if (owned != null) {
        unawaited(owned.dispose());
      }
    });
    Future.microtask(refreshStatus);
    return const ExplicitAiBatchState();
  }

  /// Inspects model readiness and recovers any stale `processing` records from
  /// a prior terminated session without starting inference automatically.
  Future<void> refreshStatus() async {
    if (_disposed || state.isRunning) return;
    try {
      final readiness = await ref
          .read(aiModelReadinessServiceProvider)
          .checkReadiness(
            overrideConfig: ref.read(faceRecognitionConfigProvider),
          );
      if (_disposed) return;

      final store = ref.read(driftFaceDetectionStoreProvider);
      await store.recoverStaleProcessingStates();

      final cfg = readiness.config ?? const AiModelConfig(scrfdModelPath: '', arcfaceModelPath: '');
      final recoverable = await store.readRecoverableAiPhotos(
        detectorVersion: cfg.detectorVersion,
        embeddingModelVersion: cfg.embeddingModelVersion,
      );
      if (_disposed) return;

      _hasStartedOrRefreshed = true;
      state = state.copyWith(
        readiness: readiness,
        recoverableCount: recoverable.length,
        recoverablePhotos: recoverable,
        usedFallback: !readiness.isReady,
        phase: (!readiness.isReady && state.phase == AiBatchUiPhase.idle)
            ? AiBatchUiPhase.idle
            : state.phase,
      );
    } catch (e) {
      if (_disposed) return;
      state = state.copyWith(
        errorMessage: 'Could not inspect AI status: $e',
      );
    }
  }

  OnDeviceFaceRecognitionStage? _resolveStage(AiModelReadinessReport readiness) {
    final providedStage = ref.read(faceRecognitionStageProvider);
    if (providedStage is OnDeviceFaceRecognitionStage &&
        providedStage.modelsAvailable) {
      return providedStage;
    }
    if (!readiness.isReady || readiness.config == null) {
      return null;
    }
    final cfg = readiness.config!;
    if (_ownedStage == null ||
        _ownedStage!.config?.scrfdModelPath != cfg.scrfdModelPath ||
        _ownedStage!.config?.arcfaceModelPath != cfg.arcfaceModelPath ||
        _ownedStage!.config?.recognitionSimilarityThreshold !=
            cfg.recognitionSimilarityThreshold) {
      final prev = _ownedStage;
      if (prev != null) {
        unawaited(prev.dispose());
      }
      _ownedStage = OnDeviceFaceRecognitionStage(
        store: ref.read(driftFaceDetectionStoreProvider),
        config: cfg,
        executionGate: ref.read(aiBatchExecutionGateProvider),
        loadPhotoBytes: ref.read(photoEncodedBytesLoaderProvider),
      );
    }
    return _ownedStage;
  }

  /// Processes only explicitly chosen [photos] sequentially.
  ///
  /// Prevents duplicate concurrent batch submissions while already running.
  Future<void> processSelectedPhotos(List<ImportedPhoto> photos) async {
    if (_disposed || state.isRunning) return;

    final settings = ref.read(settingsControllerProvider).value;
    if (settings != null && !settings.faceRecognitionEnabled) {
      state = state.copyWith(
        phase: AiBatchUiPhase.idle,
        statusMessage:
            'Face recognition is turned off in Privacy settings. Enable it to organize faces.',
      );
      return;
    }

    final seenIds = <String>{};
    final uniquePhotos = <ImportedPhoto>[];
    for (final p in photos) {
      if (seenIds.add(p.id)) {
        uniquePhotos.add(p);
      }
    }
    if (uniquePhotos.isEmpty) {
      state = state.copyWith(
        statusMessage: 'Select one or more photos before starting.',
      );
      return;
    }

    state = state.copyWith(
      phase: AiBatchUiPhase.checkingModels,
      totalSelected: uniquePhotos.length,
      processedCount: 0,
      failedCount: 0,
      skippedCompletedCount: 0,
      remainingCount: uniquePhotos.length,
      detectedFacesCount: 0,
      clearError: true,
      clearCurrentPhoto: true,
      statusMessage: 'Checking local ONNX models...',
    );

    final readiness = await ref
        .read(aiModelReadinessServiceProvider)
        .checkReadiness(
          overrideConfig: ref.read(faceRecognitionConfigProvider),
        );
    if (_disposed) return;

    final stage = _resolveStage(readiness);
    if (!readiness.isReady || stage == null) {
      state = state.copyWith(
        phase: AiBatchUiPhase.modelsUnavailable,
        readiness: readiness,
        usedFallback: true,
        statusMessage: readiness.issueMessage ??
            'Local ONNX models are missing or invalid. Fallback active.',
        errorMessage: readiness.issueMessage,
      );
      return;
    }

    _activeStage = stage;
    state = state.copyWith(
      phase: AiBatchUiPhase.running,
      readiness: readiness,
      usedFallback: false,
      statusMessage:
          'Starting on-device face processing for ${uniquePhotos.length} selected photo(s)...',
    );

    try {
      final result = await stage.analyzeExplicitBatch(
        photos: uniquePhotos,
        onDetailedProgress: (snapshot) {
          if (_disposed) return;
          state = state.copyWith(
            phase: AiBatchUiPhase.running,
            totalSelected: snapshot.totalSelected,
            processedCount: snapshot.processedPhotos,
            failedCount: snapshot.failedPhotos,
            skippedCompletedCount: snapshot.skippedCompletedPhotos,
            remainingCount: snapshot.remainingPhotos,
            detectedFacesCount: snapshot.detectedFacesCount,
            currentPhotoTitle: snapshot.currentPhotoTitle,
            statusMessage: snapshot.currentPhotoTitle != null
                ? '${snapshot.statusLabel}: ${snapshot.currentPhotoTitle}'
                : snapshot.statusLabel,
          );
        },
      );

      if (_disposed) return;
      _activeStage = null;

      final store = ref.read(driftFaceDetectionStoreProvider);
      final cfg = stage.config!;
      final remainingRecoverable = await store.readRecoverableAiPhotos(
        detectorVersion: cfg.detectorVersion,
        embeddingModelVersion: cfg.embeddingModelVersion,
      );
      ref.invalidate(peopleControllerProvider);
      if (_disposed) return;

      final remainingAfter = result.cancelled
          ? (uniquePhotos.length -
                  result.processedPhotos -
                  result.skippedCompletedPhotos -
                  result.failedPhotos)
              .clamp(0, uniquePhotos.length)
          : 0;

      state = state.copyWith(
        phase: result.cancelled
            ? AiBatchUiPhase.cancelled
            : AiBatchUiPhase.completed,
        processedCount: result.processedPhotos,
        failedCount: result.failedPhotos,
        skippedCompletedCount: result.skippedCompletedPhotos,
        remainingCount: remainingAfter,
        detectedFacesCount: result.detectedFacesCount,
        recoverableCount: remainingRecoverable.length,
        recoverablePhotos: remainingRecoverable,
        usedFallback: result.usedFallback,
        clearCurrentPhoto: true,
        statusMessage: result.cancelled
            ? 'Paused cleanly. ${result.processedPhotos} processed, $remainingAfter remaining.'
            : 'Finished ${result.processedPhotos} photo(s) · ${result.detectedFacesCount} face(s) ready to review.',
      );
    } catch (e) {
      if (_disposed) return;
      _activeStage = null;
      state = state.copyWith(
        phase: AiBatchUiPhase.error,
        clearCurrentPhoto: true,
        errorMessage: 'AI processing stopped: $e',
        statusMessage: 'Interrupted. Completed detections were saved safely.',
      );
    }
  }

  /// Explicitly resumes interrupted or previously failed/cancelled AI photos
  /// recorded in `PhotoAiStates` without scanning unselected photos.
  Future<void> resumeInterruptedProcessing() async {
    if (_disposed || state.isRunning) return;
    final settings = ref.read(settingsControllerProvider).value;
    if (settings != null && !settings.faceRecognitionEnabled) {
      state = state.copyWith(
        phase: AiBatchUiPhase.idle,
        statusMessage:
            'Face recognition is turned off in Privacy settings. Enable it to resume.',
      );
      return;
    }
    if (!_hasStartedOrRefreshed) {
      await refreshStatus();
    } else {
      await refreshStatus();
    }
    if (_disposed) return;

    final pending = state.recoverablePhotos;
    if (pending.isEmpty) {
      state = state.copyWith(
        statusMessage: 'No interrupted photos waiting to resume.',
      );
      return;
    }
    await processSelectedPhotos(pending);
  }

  /// Requests cooperative cancellation of the currently running explicit batch.
  void cancelProcessing() {
    if (!state.isRunning) return;
    _activeStage?.requestCancel();
    state = state.copyWith(
      statusMessage: 'Pausing safely after the current step...',
    );
  }
}

final explicitAiProcessingControllerProvider =
    NotifierProvider<ExplicitAiProcessingController, ExplicitAiBatchState>(
  ExplicitAiProcessingController.new,
);

final aiModelManifestProvider = Provider<AiModelManifest>((ref) {
  return AiModelManifest.defaultUnapprovedReference();
});

final aiModelProvisioningServiceProvider =
    Provider<AiModelProvisioningService>((ref) {
  return AiModelProvisioningService(
    readinessService: ref.watch(aiModelReadinessServiceProvider),
  );
});

/// Controls explicit HTTPS model downloads, pause/resume, upgrades, and
/// deletion completely independent from photo import workflows.
class ModelProvisioningController extends Notifier<ModelProvisioningState> {
  bool _disposed = false;

  @override
  ModelProvisioningState build() {
    _disposed = false;
    final svc = ref.read(aiModelProvisioningServiceProvider);
    ref.onDispose(() {
      _disposed = true;
      svc.requestCancel();
    });
    Future.microtask(refreshProvisioningStatus);
    return const ModelProvisioningState();
  }

  Future<void> refreshProvisioningStatus() async {
    if (_disposed || state.isDownloading) return;
    final manifest = ref.read(aiModelManifestProvider);
    final svc = ref.read(aiModelProvisioningServiceProvider);
    final inspected = await svc.inspectProvisioningState(manifest);
    if (!_disposed) {
      state = inspected;
    }
  }

  Future<void> startOrResumeDownload({
    bool allowUnverifiedLicenseForTesting = false,
  }) async {
    if (_disposed || state.isDownloading) return;
    final manifest = ref.read(aiModelManifestProvider);
    final svc = ref.read(aiModelProvisioningServiceProvider);

    state = state.copyWith(
      phase: ModelProvisioningPhase.downloading,
      clearError: true,
      statusMessage: 'Preparing secure HTTPS model download...',
    );

    final finalState = await svc.downloadAndInstall(
      manifest,
      allowUnverifiedLicenseForTesting: allowUnverifiedLicenseForTesting,
      onProgress: (progress) {
        if (!_disposed) {
          state = progress;
        }
      },
    );

    if (!_disposed) {
      state = finalState;
      await ref.read(explicitAiProcessingControllerProvider.notifier).refreshStatus();
    }
  }

  void pauseDownload() {
    if (!state.isDownloading) return;
    ref.read(aiModelProvisioningServiceProvider).requestCancel();
  }

  Future<void> deleteModels() async {
    if (_disposed) return;
    final manifest = ref.read(aiModelManifestProvider);
    final svc = ref.read(aiModelProvisioningServiceProvider);
    await svc.deleteInstalledModels(manifest: manifest);
    if (_disposed) return;
    await refreshProvisioningStatus();
    await ref.read(explicitAiProcessingControllerProvider.notifier).refreshStatus();
  }
}

final modelProvisioningControllerProvider =
    NotifierProvider<ModelProvisioningController, ModelProvisioningState>(
  ModelProvisioningController.new,
);
