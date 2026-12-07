import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixora/core/database/app_database.dart';
import 'package:pixora/features/ai_spike/persistent_ai_worker.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';
import 'package:pixora/features/face_recognition/data/datasources/face_detection_store.dart';
import 'package:pixora/features/face_recognition/data/services/on_device_face_recognition_stage.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

/// Isolated spike entrypoint comparing:
/// 1) UI-isolate MethodChannel + Isolate.run() pre/postprocessing
/// 2) PersistentAiWorker owning ORT sessions + MethodChannel via BackgroundIsolateBinaryMessenger
void main() {
  if (Platform.isLinux) {
    File('/tmp/pixora_onnx_spike_trace.log').writeAsStringSync('main_entered\n');
  }
  runApp(const _SpikeApp());
}

class _SpikeApp extends StatefulWidget {
  const _SpikeApp();

  @override
  State<_SpikeApp> createState() => _SpikeAppState();
}

class _SpikeAppState extends State<_SpikeApp>
    with SingleTickerProviderStateMixin {
  String _status = 'Running persistent AI worker benchmark...';
  late final AnimationController _uiHeartbeat;

  @override
  void initState() {
    super.initState();
    _uiHeartbeat = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
    if (Platform.isLinux) {
      File('/tmp/pixora_onnx_spike_trace.log')
          .writeAsStringSync('initState_entered\n', mode: FileMode.append);
    }
    Future<void>.delayed(const Duration(milliseconds: 250), _runSpike);
  }

  @override
  void dispose() {
    _uiHeartbeat.dispose();
    super.dispose();
  }

  Future<({List<double> frameIntervalsMs, int peakRssBytes, T value})>
      _measureStage<T>(
    Future<T> Function() work,
  ) async {
    final frameIntervalsMs = <double>[];
    Duration? prevStamp;
    var active = true;
    var peakRss = ProcessInfo.currentRss;

    void onFrame(Duration stamp) {
      if (!active) return;
      if (prevStamp != null) {
        frameIntervalsMs.add((stamp - prevStamp!).inMicroseconds / 1000.0);
      }
      prevStamp = stamp;
      final cur = ProcessInfo.currentRss;
      if (cur > peakRss) peakRss = cur;
    }

    SchedulerBinding.instance.addPersistentFrameCallback(onFrame);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final value = await work();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    active = false;
    final afterRss = ProcessInfo.currentRss;
    if (afterRss > peakRss) peakRss = afterRss;

    return (
      frameIntervalsMs: frameIntervalsMs,
      peakRssBytes: peakRss,
      value: value,
    );
  }

  Map<String, dynamic> _summarizeFrames(List<double> intervals) {
    if (intervals.isEmpty) {
      return {
        'frameCount': 0,
        'maxFrameMs': 0.0,
        'p95FrameMs': 0.0,
        'framesOver16ms': 0,
        'framesOver33ms': 0,
      };
    }
    final sorted = List<double>.from(intervals)..sort();
    final p95Idx = ((sorted.length - 1) * 0.95).round();
    return {
      'frameCount': sorted.length,
      'maxFrameMs': double.parse(sorted.last.toStringAsFixed(2)),
      'p95FrameMs': double.parse(sorted[p95Idx].toStringAsFixed(2)),
      'framesOver16ms': sorted.where((v) => v > 16.7).length,
      'framesOver33ms': sorted.where((v) => v > 33.4).length,
    };
  }

  Future<String> _resolveBaseDir() async {
    if (Platform.isAndroid) {
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) return extDir.path;
      return (await getApplicationDocumentsDirectory()).path;
    }
    return '/home/jod/projects/PHOTO/ai-engine/models/buffalo_l';
  }

  Future<void> _runSpike() async {
    final baseDir = await _resolveBaseDir();
    final String scrfdPath;
    final String arcfacePath;
    final String imagePath;
    final String resultPath;

    if (Platform.isAndroid) {
      scrfdPath = '$baseDir/scrfd_10g.onnx';
      arcfacePath = '$baseDir/arcface_w600k_r50.onnx';
      imagePath = '$baseDir/person_maya.png';
      resultPath = '$baseDir/pixora_persistent_worker_result.json';
    } else {
      scrfdPath =
          '/home/jod/projects/PHOTO/ai-engine/models/buffalo_l/scrfd_10g.onnx';
      arcfacePath =
          '/home/jod/projects/PHOTO/ai-engine/models/buffalo_l/arcface_w600k_r50.onnx';
      imagePath = '/home/jod/projects/PHOTO/mobile/assets/images/person_maya.png';
      resultPath = '/tmp/pixora_persistent_worker_result.json';
    }

    try {
      const phase1Batch = bool.fromEnvironment('PHASE1_BATCH');
      if (phase1Batch) {
        await _runPhase1SmallBatchIntegration(
          scrfdPath: scrfdPath,
          arcfacePath: arcfacePath,
        );
        return;
      }
      const onlyWorker = bool.fromEnvironment('ONLY_WORKER');
      final baselineRssMb = ProcessInfo.currentRss / (1024 * 1024);

      final imageBytes = Uint8List.fromList(await File(imagePath).readAsBytes());
      final decoded = await ScrfdArcFacePrototype.decodeRgba(imageBytes);

      var baseLoadMs = 0;
      var baseAfterLoadRssMb = baselineRssMb;
      var basePeakRssMb = baselineRssMb;
      var baseWarmMs = 0;
      var baseFrameSummary = <String, dynamic>{};

      if (!onlyWorker) {
        // ------------------------------------------------------------------
        // Part A: Baseline (UI isolate owns OrtSession + Isolate.run helpers)
        // ------------------------------------------------------------------
        final swBaseLoad = Stopwatch()..start();
        final baseProto = await ScrfdArcFacePrototype.loadFromPaths(
          scrfdModelPath: scrfdPath,
          arcfaceModelPath: arcfacePath,
          providers: const [OrtProvider.CPU],
        );
        swBaseLoad.stop();
        baseLoadMs = swBaseLoad.elapsedMilliseconds;
        baseAfterLoadRssMb = ProcessInfo.currentRss / (1024 * 1024);

        // Warm-up run
        await baseProto.runOnRgba(
          decoded.rgba,
          width: decoded.width,
          height: decoded.height,
          offloadToIsolate: true,
        );

        final swBaseWarm = Stopwatch()..start();
        final baseMeasured = await _measureStage(
          () => baseProto.runOnRgba(
            decoded.rgba,
            width: decoded.width,
            height: decoded.height,
            offloadToIsolate: true,
          ),
        );
        swBaseWarm.stop();
        baseWarmMs = swBaseWarm.elapsedMilliseconds;
        basePeakRssMb = baseMeasured.peakRssBytes / (1024 * 1024);
        baseFrameSummary = _summarizeFrames(baseMeasured.frameIntervalsMs);

        await baseProto.dispose();
      }

      // ------------------------------------------------------------------
      // Part B: PersistentAiWorker (worker owns OrtSession + MethodChannel)
      // ------------------------------------------------------------------
      final worker = PersistentAiWorker();
      final beforeWorkerRssMb = ProcessInfo.currentRss / (1024 * 1024);
      final initMeasured = await _measureStage(
        () => worker.initialize(
          scrfdModelPath: scrfdPath,
          arcfaceModelPath: arcfacePath,
          providers: const [OrtProvider.CPU],
        ),
      );
      final initRes = initMeasured.value;

      // B0: Verify empirically whether dart:ui decodeRgba works inside background isolate
      String? workerDecodeProbeError;
      await worker.processBatch(
        [AiWorkerTask(id: 'decode_probe', imagePath: imagePath)],
        onEvent: (event) {
          if (event is AiWorkerItemFailure) {
            workerDecodeProbeError = event.error;
          }
        },
      );

      // B1: Sequential warm-up inside worker (root-decoded RGBA transferred zero-copy)
      await worker.processBatch([
        AiWorkerTask(
          id: 'warmup',
          predecodedRgba: decoded.rgba,
          width: decoded.width,
          height: decoded.height,
        ),
      ]);

      // B2: Measured single-item sequential run inside worker
      final workerEvents = <String>[];
      AiWorkerItemSuccess? workerSuccess;
      final swWorkerRun = Stopwatch()..start();
      final workerMeasured = await _measureStage(
        () => worker.processBatch(
          [
            AiWorkerTask(
              id: 'maya_main',
              predecodedRgba: decoded.rgba,
              width: decoded.width,
              height: decoded.height,
            ),
          ],
          onEvent: (event) {
            switch (event) {
              case AiWorkerBatchProgress(:final stage, :final currentTaskId):
                workerEvents.add('progress:$currentTaskId:$stage');
              case AiWorkerItemSuccess():
                workerSuccess = event;
                workerEvents.add('success:${event.taskId}');
              case AiWorkerItemFailure(:final taskId, :final error):
                workerEvents.add('failure:$taskId:$error');
              case AiWorkerBatchDone(:final processedCount, :final errorCount):
                workerEvents.add('done:$processedCount:$errorCount');
            }
          },
        ),
      );
      swWorkerRun.stop();

      // B3: Error recovery test (bad path followed by valid image without reloading)
      final recoveryEvents = <String>[];
      AiWorkerItemSuccess? recoveryFace;
      final recoveryDone = await worker.processBatch(
        [
          const AiWorkerTask(
            id: 'missing_file',
            imagePath: '/tmp/non_existent_pixora_image.png',
          ),
          AiWorkerTask(
            id: 'after_error',
            predecodedRgba: decoded.rgba,
            width: decoded.width,
            height: decoded.height,
          ),
        ],
        onEvent: (event) {
          if (event is AiWorkerItemFailure) {
            recoveryEvents.add('err:${event.taskId}');
          } else if (event is AiWorkerItemSuccess) {
            recoveryFace = event;
            recoveryEvents.add('ok:${event.taskId}');
          }
        },
      );

      // B4: Cooperative cancellation test (3 tasks, cancel once first finishes)
      final cancelEvents = <String>[];
      final cancelDone = await worker.processBatch(
        [
          AiWorkerTask(
            id: 'c1',
            predecodedRgba: decoded.rgba,
            width: decoded.width,
            height: decoded.height,
          ),
          AiWorkerTask(
            id: 'c2',
            predecodedRgba: decoded.rgba,
            width: decoded.width,
            height: decoded.height,
          ),
          AiWorkerTask(
            id: 'c3',
            predecodedRgba: decoded.rgba,
            width: decoded.width,
            height: decoded.height,
          ),
        ],
        onEvent: (event) {
          if (event is AiWorkerItemSuccess) {
            cancelEvents.add('ok:${event.taskId}');
            if (event.taskId == 'c1') {
              worker.cancelAll();
            }
          }
        },
      );

      final swDispose = Stopwatch()..start();
      await worker.dispose();
      swDispose.stop();
      final afterDisposeRssMb = ProcessInfo.currentRss / (1024 * 1024);

      if (workerSuccess == null) {
        throw StateError('maya_main failed in worker: events=$workerEvents');
      }
      final workerFace = workerSuccess!.faces.first;

      final output = <String, dynamic>{
        'platform': Platform.operatingSystem,
        'availableProviders': initRes.availableProviders,
        'baselineIsolateRun': {
          'skipped': onlyWorker,
          'modelLoadMs': baseLoadMs,
          'baselineRssMb': double.parse(baselineRssMb.toStringAsFixed(2)),
          'afterLoadRssMb': double.parse(baseAfterLoadRssMb.toStringAsFixed(2)),
          'peakRssMb': double.parse(basePeakRssMb.toStringAsFixed(2)),
          'warmTotalMs': baseWarmMs,
          'frames': baseFrameSummary,
        },
        'persistentWorker': {
          'beforeInitRssMb': double.parse(beforeWorkerRssMb.toStringAsFixed(2)),
          'modelLoadMs': initRes.modelLoadMs,
          'afterLoadRssMb': initRes.afterLoadRssMb,
          'initFrames': _summarizeFrames(initMeasured.frameIntervalsMs),
          'warmTotalMs': swWorkerRun.elapsedMilliseconds,
          'peakRssMb': double.parse(
            math.max(
              workerMeasured.peakRssBytes / (1024 * 1024),
              workerSuccess!.workerRssMb,
            ).toStringAsFixed(2),
          ),
          'frames': _summarizeFrames(workerMeasured.frameIntervalsMs),
          'decodeInWorker': workerSuccess!.decodeInWorker,
          'workerDecodeProbeError': workerDecodeProbeError,
          'events': workerEvents,
          'batchDone': {
            'cancelled': workerMeasured.value.cancelled,
            'processedCount': workerMeasured.value.processedCount,
            'errorCount': workerMeasured.value.errorCount,
          },
          'errorRecovery': {
            'events': recoveryEvents,
            'processedCount': recoveryDone.processedCount,
            'errorCount': recoveryDone.errorCount,
            'recoveredFaceCount': recoveryFace?.faces.length ?? 0,
          },
          'cancellation': {
            'events': cancelEvents,
            'cancelled': cancelDone.cancelled,
            'processedCount': cancelDone.processedCount,
          },
          'disposeMs': swDispose.elapsedMilliseconds,
          'afterDisposeRssMb': double.parse(afterDisposeRssMb.toStringAsFixed(2)),
        },
        'workerFace0': {
          'score': workerFace.score,
          'bbox': workerFace.bbox,
          'landmarks': workerFace.landmarks,
          'embeddingDim': workerFace.embedding.length,
          'embedding': workerFace.embedding.toList(),
          'detectMs': workerFace.detectMs,
          'preprocessMs': workerFace.preprocessMs,
          'scrfdInferMs': workerFace.scrfdInferMs,
          'postprocessMs': workerFace.postprocessMs,
          'alignMs': workerFace.alignMs,
          'embedMs': workerFace.embedMs,
          'arcfaceInferMs': workerFace.arcfaceInferMs,
        },
      };

      await File(resultPath)
          .writeAsString(const JsonEncoder.withIndent('  ').convert(output));
      if (Platform.isLinux) {
        File('/tmp/pixora_onnx_spike_trace.log')
            .writeAsStringSync('done\n', mode: FileMode.append);
      }
      if (mounted) {
        setState(() => _status = 'Persistent worker benchmark complete.');
      }
      if (Platform.isLinux) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        exit(0);
      }
    } catch (e, st) {
      await File('/tmp/pixora_onnx_spike_error.txt').writeAsString('$e\n$st');
      if (Platform.isLinux) {
        File('/tmp/pixora_onnx_spike_trace.log')
            .writeAsStringSync('error:$e\n', mode: FileMode.append);
      }
      if (mounted) {
        setState(() => _status = 'Error: $e');
      }
      if (Platform.isLinux) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        exit(1);
      }
    }
  }

  Future<void> _runPhase1SmallBatchIntegration({
    required String scrfdPath,
    required String arcfacePath,
  }) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final store = DriftFaceDetectionStore(database: db);
    final now = DateTime.utc(2026, 12, 7, 20, 0);

    Future<ImportedPhoto> seedPhoto(String id, String srcId, String? path) async {
      await db.into(db.importedPhotos).insert(
            ImportedPhotosCompanion.insert(
              id: id,
              sourceAssetId: srcId,
              sourceType: PhotoImportSourceType.filesAndFolders.name,
              displayName: '$id.png',
              capturedAt: now,
              width: 360,
              height: 360,
              sourceReference: path != null ? Value(path) : const Value.absent(),
              importedAt: now,
              processingStatus: 'imported',
            ),
          );
      return ImportedPhoto(
        id: id,
        sourceAssetId: srcId,
        sourceType: PhotoImportSourceType.filesAndFolders,
        displayName: '$id.png',
        capturedAt: now,
        width: 360,
        height: 360,
        sourceReference: path,
        importedAt: now,
        processingStatus: PhotoProcessingStatus.imported,
      );
    }

    final stage = OnDeviceFaceRecognitionStage(
      store: store,
      config: AiModelConfig(
        scrfdModelPath: scrfdPath,
        arcfaceModelPath: arcfacePath,
      ),
    );

    try {
      final baselineRssMb = ProcessInfo.currentRss / (1024 * 1024);
      final maya = await seedPhoto(
        'photo_maya',
        'src_maya',
        '/home/jod/projects/PHOTO/mobile/assets/images/person_maya.png',
      );
      final leo = await seedPhoto(
        'photo_leo',
        'src_leo',
        '/home/jod/projects/PHOTO/mobile/assets/images/person_leo.png',
      );
      final missing = await seedPhoto(
        'photo_missing',
        'src_missing',
        '/tmp/non_existent_phase1_photo.png',
      );
      final sofia = await seedPhoto(
        'photo_sofia',
        'src_sofia',
        '/home/jod/projects/PHOTO/mobile/assets/images/person_sofia.png',
      );

      // Run 1: Explicit batch with 3 real portraits + 1 failing missing file.
      final swBatch = Stopwatch()..start();
      final measured = await _measureStage(
        () => stage.analyzeExplicitBatch(
          photos: [maya, leo, missing, sofia],
        ),
      );
      swBatch.stop();
      final run1 = measured.value;
      final afterBatch1WorkerActive = stage.isWorkerActive;

      // Run 2: Duplicate-processing prevention on already completed photos.
      final run2 = await stage.analyzeExplicitBatch(photos: [maya, leo, sofia]);

      // Run 3: Cancellation on a fresh 2-photo batch.
      final c1 = await seedPhoto(
        'photo_c1',
        'src_c1',
        '/home/jod/projects/PHOTO/mobile/assets/images/person_maya.png',
      );
      final c2 = await seedPhoto(
        'photo_c2',
        'src_c2',
        '/home/jod/projects/PHOTO/mobile/assets/images/person_leo.png',
      );
      final cancelRun = await stage.analyzeExplicitBatch(
        photos: [c1, c2],
        onProgress: (completed, total, photo) {
          if (photo.id == c1.id) {
            stage.requestCancel();
          }
        },
      );

      final peopleRows = await db.select(db.people).get();
      final faceRows = await db.select(db.detectedFaces).get();
      final resultRows = await db.select(db.faceRecognitionResults).get();
      final stateRows = await db.select(db.photoAiStates).get();

      final mayaFace =
          (await store.readDetectedFacesForPhoto('photo_maya')).single;
      final mayaEmb =
          DriftFaceDetectionStore.decodeEmbeddingBlob(mayaFace.embeddingBlob!);
      final mayaNorm = math.sqrt(mayaEmb.fold<double>(0, (s, v) => s + v * v));

      final afterDisposeRssMb = ProcessInfo.currentRss / (1024 * 1024);

      final report = {
        'mode': 'phase1_small_batch_integration',
        'baselineRssMb': double.parse(baselineRssMb.toStringAsFixed(2)),
        'peakRssMb': double.parse(
          (measured.peakRssBytes / (1024 * 1024)).toStringAsFixed(2),
        ),
        'afterDisposeRssMb': double.parse(afterDisposeRssMb.toStringAsFixed(2)),
        'batchDurationMs': swBatch.elapsedMilliseconds,
        'frames': _summarizeFrames(measured.frameIntervalsMs),
        'workerInitCountBatch1PlusBatch3': stage.workerInitCount,
        'workerActiveAfterBatch1': afterBatch1WorkerActive,
        'run1': {
          'processedPhotos': run1.processedPhotos,
          'failedPhotos': run1.failedPhotos,
          'skippedCompletedPhotos': run1.skippedCompletedPhotos,
          'detectedFacesCount': run1.detectedFacesCount,
          'cancelled': run1.cancelled,
        },
        'run2DuplicateCheck': {
          'processedPhotos': run2.processedPhotos,
          'skippedCompletedPhotos': run2.skippedCompletedPhotos,
          'detectedFacesCount': run2.detectedFacesCount,
        },
        'run3Cancellation': {
          'processedPhotos': cancelRun.processedPhotos,
          'cancelled': cancelRun.cancelled,
        },
        'driftVerification': {
          'peopleCount': peopleRows.length,
          'detectedFacesCount': faceRows.length,
          'faceResultsCount': resultRows.length,
          'unidentifiedCount': resultRows
              .where((r) => r.matchStatus == FaceMatchStatusValues.unidentified)
              .length,
          'photoAiStatesCount': stateRows.length,
          'mayaEmbeddingDim': mayaEmb.length,
          'mayaEmbeddingL2Norm': double.parse(mayaNorm.toStringAsFixed(6)),
          'mayaEmbedding': mayaEmb.toList(),
        },
      };

      await File('/tmp/pixora_phase1_batch_result.json')
          .writeAsString(const JsonEncoder.withIndent('  ').convert(report));
      File('/tmp/pixora_onnx_spike_trace.log')
          .writeAsStringSync('phase1_done\n', mode: FileMode.append);

      if (mounted) {
        setState(() => _status = 'Phase 1 small-batch test done.');
      }
    } finally {
      await stage.dispose();
      await db.close();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      exit(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RotationTransition(
                  turns: _uiHeartbeat,
                  child: const Icon(Icons.memory, size: 48),
                ),
                const SizedBox(height: 16),
                Text(_status, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
