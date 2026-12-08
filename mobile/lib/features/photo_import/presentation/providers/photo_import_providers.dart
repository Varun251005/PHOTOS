import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/data/services/image_decoder_preparer.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/photo_import/data/datasources/drift_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/file_import_datasource.dart';
import 'package:pixora/features/photo_import/data/datasources/local_photo_storage.dart';
import 'package:pixora/features/photo_import/data/datasources/photo_library_datasource.dart';
import 'package:pixora/features/photo_import/data/repositories/photo_import_repository_impl.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_import_progress.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/domain/repositories/photo_import_repository.dart';
import 'package:pixora/features/photo_import/domain/services/photo_import_service.dart';
import 'package:pixora/features/photo_import/domain/services/photo_processing_service.dart';
import 'package:pixora/features/settings/presentation/providers/settings_providers.dart';

final photoLibraryDataSourceProvider = Provider<PhotoLibraryDataSource>((ref) {
  return DevicePhotoLibraryDataSource();
});

final fileImportDataSourceProvider = Provider<FileImportDataSource>((ref) {
  return DeviceFileImportDataSource();
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final localPhotoStorageProvider = Provider<LocalPhotoStorage>((ref) {
  return DriftLocalPhotoStorage(
    database: ref.watch(appDatabaseProvider),
  );
});

final photoImportRepositoryProvider = Provider<PhotoImportRepository>((ref) {
  return PhotoImportRepositoryImpl(
    libraryDataSource: ref.watch(photoLibraryDataSourceProvider),
    fileDataSource: ref.watch(fileImportDataSourceProvider),
    localStorage: ref.watch(localPhotoStorageProvider),
  );
});

final photoImportServiceProvider = Provider<PhotoImportService>((ref) {
  return PhotoImportService(ref.watch(photoImportRepositoryProvider));
});

/// Override this provider in tests or custom builds to fix ONNX config paths.
final faceRecognitionConfigProvider = Provider<AiModelConfig?>((ref) => null);

final aiModelReadinessServiceProvider = Provider<AiModelReadinessService>((ref) {
  return AiModelReadinessService();
});

/// Shared async gate preventing overlapping AI batches across import & explicit Organize Faces.
final aiBatchExecutionGateProvider = Provider<AiBatchExecutionGate>((ref) {
  return AiBatchExecutionGate();
});

/// Loads original bytes (including Android/iOS photoLibrary originals) for AI inference,
/// gracefully falling back to local files / cached thumbnails.
final photoEncodedBytesLoaderProvider = Provider<PhotoEncodedBytesLoader>((ref) {
  final repo = ref.watch(photoImportRepositoryProvider);
  return (ImportedPhoto photo, {Uint8List? inlineBytes}) async {
    if (inlineBytes != null && inlineBytes.isNotEmpty) {
      return inlineBytes;
    }
    if (photo.sourceType == PhotoImportSourceType.photoLibrary) {
      final orig = await repo.loadOriginalBytes(photo);
      if (orig != null && orig.isNotEmpty) {
        return orig;
      }
    }
    return defaultLoadEncodedPhotoBytes(photo, inlineBytes: inlineBytes);
  };
});

final driftFaceDetectionStoreProvider = Provider<DriftFaceDetectionStore>((ref) {
  return DriftFaceDetectionStore(database: ref.watch(appDatabaseProvider));
});

final faceRecognitionStageProvider = Provider<FaceRecognitionStage>((ref) {
  final stage = OnDeviceFaceRecognitionStage(
    store: ref.watch(driftFaceDetectionStoreProvider),
    config: ref.watch(faceRecognitionConfigProvider),
    readinessResolver: () => ref
        .read(aiModelReadinessServiceProvider)
        .checkReadiness(overrideConfig: ref.read(faceRecognitionConfigProvider)),
    isFaceRecognitionEnabled: () =>
        ref.read(settingsControllerProvider).value?.faceRecognitionEnabled ??
        true,
    executionGate: ref.watch(aiBatchExecutionGateProvider),
    loadPhotoBytes: ref.watch(photoEncodedBytesLoaderProvider),
    fallbackStage: const PlaceholderFaceRecognitionStage(),
  );
  ref.onDispose(stage.dispose);
  return stage;
});

final photoProcessingServiceProvider = Provider<PhotoProcessingService>((ref) {
  return PhotoProcessingService(
    repository: ref.watch(photoImportRepositoryProvider),
    faceStage: ref.watch(faceRecognitionStageProvider),
  );
});

final importedPhotosProvider = FutureProvider<List<ImportedPhoto>>((ref) {
  return ref.watch(photoImportServiceProvider).getImportedPhotos();
});

/// Manages OS photo-library permission state for Screen 09.
class PhotoPermissionController extends AsyncNotifier<PhotoPermissionState> {
  @override
  Future<PhotoPermissionState> build() {
    return ref.watch(photoImportServiceProvider).checkPermission();
  }

  Future<PhotoPermissionState> requestAccess() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref.read(photoImportServiceProvider).requestPermission(),
    );
    state = result;
    return result.value ?? PhotoPermissionState.denied;
  }

  Future<PhotoPermissionState> chooseSelectedPhotos() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () => ref.read(photoImportServiceProvider).chooseSelectedPhotos(),
    );
    state = result;
    return result.value ?? PhotoPermissionState.denied;
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(photoImportServiceProvider).checkPermission(),
    );
  }

  Future<void> openSettings() {
    return ref.read(photoImportServiceProvider).openSettings();
  }
}

final photoPermissionControllerProvider =
    AsyncNotifierProvider<PhotoPermissionController, PhotoPermissionState>(
  PhotoPermissionController.new,
);

/// UI state for Screen 11 (Photo Selection).
class PhotoSelectionState {
  const PhotoSelectionState({
    this.assets = const [],
    this.selectedIds = const {},
    this.alreadyImportedIds = const {},
    this.totalLibraryCount = 0,
    this.currentPage = 0,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.sourceLabel = 'Camera roll',
  });

  final List<PhotoAsset> assets;
  final Set<String> selectedIds;
  final Set<String> alreadyImportedIds;
  final int totalLibraryCount;
  final int currentPage;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final String sourceLabel;

  int get selectedCount => selectedIds.length;

  bool get allSelected =>
      assets.isNotEmpty && selectedIds.length == assets.length;

  List<PhotoAsset> get selectedAssets =>
      assets.where((asset) => selectedIds.contains(asset.id)).toList();

  PhotoSelectionState copyWith({
    List<PhotoAsset>? assets,
    Set<String>? selectedIds,
    Set<String>? alreadyImportedIds,
    int? totalLibraryCount,
    int? currentPage,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    String? sourceLabel,
  }) {
    return PhotoSelectionState(
      assets: assets ?? this.assets,
      selectedIds: selectedIds ?? this.selectedIds,
      alreadyImportedIds: alreadyImportedIds ?? this.alreadyImportedIds,
      totalLibraryCount: totalLibraryCount ?? this.totalLibraryCount,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      sourceLabel: sourceLabel ?? this.sourceLabel,
    );
  }
}

/// Manages paginated photo loading, multi-selection, and thumbnail caching.
class PhotoSelectionController extends Notifier<PhotoSelectionState> {
  static const int _pageSize = 60;
  final Map<String, Future<Uint8List?>> _thumbnailFutures =
      <String, Future<Uint8List?>>{};

  @override
  PhotoSelectionState build() => const PhotoSelectionState();

  Future<void> loadFromPhotoLibrary() async {
    _thumbnailFutures.clear();
    state = const PhotoSelectionState(
      isLoading: true,
      sourceLabel: 'Camera roll',
    );

    try {
      final service = ref.read(photoImportServiceProvider);
      final existing = await service.getImportedPhotos();
      final importedSet = existing.map((e) => e.sourceAssetId).toSet();

      final firstPage = await service.loadLibraryPage(
        page: 0,
        pageSize: _pageSize,
      );

      state = PhotoSelectionState(
        assets: firstPage.assets,
        totalLibraryCount: firstPage.totalCount,
        currentPage: 0,
        hasMore: firstPage.hasMore,
        alreadyImportedIds: importedSet,
        isLoading: false,
        sourceLabel: 'Camera roll',
      );
    } catch (error) {
      state = PhotoSelectionState(
        isLoading: false,
        errorMessage: error.toString(),
        sourceLabel: 'Camera roll',
      );
    }
  }

  Future<void> loadNextPage() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true, clearError: true);
    try {
      final nextPageIndex = state.currentPage + 1;
      final pageData = await ref.read(photoImportServiceProvider).loadLibraryPage(
            page: nextPageIndex,
            pageSize: _pageSize,
          );

      final existingIds = state.assets.map((a) => a.id).toSet();
      final appended = pageData.assets
          .where((asset) => !existingIds.contains(asset.id))
          .toList();

      state = state.copyWith(
        assets: [...state.assets, ...appended],
        totalLibraryCount: pageData.totalCount,
        currentPage: nextPageIndex,
        hasMore: pageData.hasMore,
        isLoadingMore: false,
      );
    } catch (error) {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> loadCustomSourceAssets(
    List<PhotoAsset> customAssets, {
    required String sourceLabel,
    bool preselectAll = true,
  }) async {
    _thumbnailFutures.clear();
    final service = ref.read(photoImportServiceProvider);
    final existing = await service.getImportedPhotos();
    final importedSet = existing.map((e) => e.sourceAssetId).toSet();

    state = PhotoSelectionState(
      assets: customAssets,
      selectedIds:
          preselectAll ? customAssets.map((a) => a.id).toSet() : const {},
      alreadyImportedIds: importedSet,
      totalLibraryCount: customAssets.length,
      currentPage: 0,
      hasMore: false,
      isLoading: false,
      sourceLabel: sourceLabel,
    );
  }

  void toggleSelection(String assetId) {
    final next = Set<String>.from(state.selectedIds);
    if (!next.add(assetId)) {
      next.remove(assetId);
    }
    state = state.copyWith(selectedIds: next);
  }

  void selectAll() {
    state = state.copyWith(
      selectedIds: state.assets.map((a) => a.id).toSet(),
    );
  }

  void deselectAll() {
    state = state.copyWith(selectedIds: const {});
  }

  void toggleSelectAll() {
    if (state.allSelected) {
      deselectAll();
    } else {
      selectAll();
    }
  }

  Future<Uint8List?> getThumbnailFuture(PhotoAsset asset) {
    return _thumbnailFutures.putIfAbsent(
      asset.id,
      () => ref.read(photoImportServiceProvider).loadThumbnail(asset),
    );
  }
}

final photoSelectionControllerProvider =
    NotifierProvider<PhotoSelectionController, PhotoSelectionState>(
  PhotoSelectionController.new,
);

/// Manages active, in-app, or recovered photo import processing state.
class PhotoProcessingController extends Notifier<PhotoImportProgress> {
  StreamSubscription<PhotoImportProgress>? _subscription;
  List<PhotoAsset> _previewAssets = const [];
  bool _hasStartedOrLoaded = false;

  List<PhotoAsset> get previewAssets => _previewAssets;

  /// True only while an active async ingestion stream is currently running.
  bool get isActivelyProcessing => _subscription != null && state.isRunning;

  @override
  PhotoImportProgress build() {
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });
    Future.microtask(_restoreInterruptedBatchOnLaunch);
    return const PhotoImportProgress.idle();
  }

  Future<void> _restoreInterruptedBatchOnLaunch() async {
    if (_hasStartedOrLoaded) return;
    try {
      // Transition any stale PhotoAiStates left in `processing` back to
      // `pending` on startup without initiating full-library scanning.
      await ref
          .read(driftFaceDetectionStoreProvider)
          .recoverStaleProcessingStates();
    } catch (_) {
      // Do not fail app launch if AI recovery inspection encounters an error.
    }

    if (_hasStartedOrLoaded) return;
    try {
      final service = ref.read(photoProcessingServiceProvider);
      final savedProgress = await service.loadRecoverableProgress();
      if (_hasStartedOrLoaded || savedProgress == null) return;
      final remaining = await service.loadRemainingAssets();
      if (remaining.isEmpty) {
        await service.clearRecoverableProgress();
        return;
      }
      _previewAssets = remaining.take(5).toList();
      state = savedProgress.copyWith(
        stage: PhotoProcessingStage.cancelled,
        statusMessage:
            'Import interrupted after ${savedProgress.processedCount} of ${savedProgress.totalCount} photos.',
      );
    } catch (_) {
      // Do not fail app launch if recovery inspection encounters transient error.
    }
  }

  Future<void> startImport(List<PhotoAsset> assets) async {
    _hasStartedOrLoaded = true;
    await _subscription?.cancel();
    _subscription = null;
    _previewAssets = assets.take(5).toList();

    final service = ref.read(photoProcessingServiceProvider);
    _subscription = service.processAssets(assets: assets).listen(
      (progress) {
        state = progress;
        if (progress.isComplete) {
          _subscription = null;
          ref.invalidate(importedPhotosProvider);
        }
      },
      onError: (Object error) {
        _subscription = null;
        state = state.copyWith(
          stage: PhotoProcessingStage.failed,
          errorMessage: error.toString(),
          statusMessage: 'Import interrupted. Already saved photos are safe.',
        );
      },
      onDone: () {
        _subscription = null;
      },
    );
  }

  Future<void> resumeRecoverableBatch() async {
    _hasStartedOrLoaded = true;
    final service = ref.read(photoProcessingServiceProvider);
    final savedProgress = await service.loadRecoverableProgress();
    final remaining = await service.loadRemainingAssets();
    if (savedProgress == null || remaining.isEmpty) return;

    await _subscription?.cancel();
    _subscription = null;
    _previewAssets = remaining.take(5).toList();

    _subscription = service
        .processAssets(assets: remaining, resumeFrom: savedProgress)
        .listen(
      (progress) {
        state = progress;
        if (progress.isComplete) {
          _subscription = null;
          ref.invalidate(importedPhotosProvider);
        }
      },
      onError: (Object error) {
        _subscription = null;
        state = state.copyWith(
          stage: PhotoProcessingStage.failed,
          errorMessage: error.toString(),
          statusMessage: 'Could not resume import.',
        );
      },
      onDone: () {
        _subscription = null;
      },
    );
  }

  Future<void> discardRecoverableBatch() async {
    await _subscription?.cancel();
    _subscription = null;
    _previewAssets = const [];
    await ref.read(photoProcessingServiceProvider).clearRecoverableProgress();
    state = const PhotoImportProgress.idle();
  }

  void cancelImport() {
    ref.read(photoProcessingServiceProvider).requestCancel();
  }

  void reset() {
    _subscription?.cancel();
    _subscription = null;
    _previewAssets = const [];
    state = const PhotoImportProgress.idle();
  }
}

final photoProcessingControllerProvider =
    NotifierProvider<PhotoProcessingController, PhotoImportProgress>(
  PhotoProcessingController.new,
);
