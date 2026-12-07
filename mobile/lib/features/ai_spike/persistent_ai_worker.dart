import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';
import 'package:pixora/features/ai_spike/scrfd_arcface_prototype.dart';

/// Task submitted to [PersistentAiWorker] for sequential inference.
///
/// Supports either [imagePath] (validated/read in the worker) or pre-decoded
/// [predecodedRgba] + [width] + [height] (transferred zero-copy via
/// [TransferableTypedData] when `dart:ui`'s root-isolate image decoder is used).
class AiWorkerTask {
  const AiWorkerTask({
    required this.id,
    this.imagePath,
    this.predecodedRgba,
    this.width,
    this.height,
    this.confThreshold = 0.5,
    this.nmsThreshold = 0.4,
  });

  final String id;
  final String? imagePath;
  final Uint8List? predecodedRgba;
  final int? width;
  final int? height;
  final double confThreshold;
  final double nmsThreshold;
}

/// Progress and completion events emitted by [PersistentAiWorker].
sealed class AiWorkerEvent {
  const AiWorkerEvent();
}

class AiWorkerBatchProgress extends AiWorkerEvent {
  const AiWorkerBatchProgress({
    required this.completed,
    required this.total,
    required this.currentTaskId,
    required this.stage,
  });

  final int completed;
  final int total;
  final String currentTaskId;
  final String stage;
}

class AiWorkerItemSuccess extends AiWorkerEvent {
  const AiWorkerItemSuccess({
    required this.taskId,
    required this.faces,
    required this.totalItemMs,
    required this.decodeInWorker,
    required this.workerRssMb,
  });

  final String taskId;
  final List<PrototypeFaceResult> faces;
  final double totalItemMs;
  final bool decodeInWorker;
  final double workerRssMb;
}

class AiWorkerItemFailure extends AiWorkerEvent {
  const AiWorkerItemFailure({
    required this.taskId,
    required this.error,
  });

  final String taskId;
  final String error;
}

class AiWorkerBatchDone extends AiWorkerEvent {
  const AiWorkerBatchDone({
    required this.batchId,
    required this.cancelled,
    required this.processedCount,
    required this.errorCount,
  });

  final int batchId;
  final bool cancelled;
  final int processedCount;
  final int errorCount;
}

class AiWorkerInitResult {
  const AiWorkerInitResult({
    required this.modelLoadMs,
    required this.availableProviders,
    required this.scrfdInputs,
    required this.scrfdOutputs,
    required this.arcfaceInputs,
    required this.arcfaceOutputs,
    required this.afterLoadRssMb,
  });

  final int modelLoadMs;
  final List<String> availableProviders;
  final List<String> scrfdInputs;
  final List<String> scrfdOutputs;
  final List<String> arcfaceInputs;
  final List<String> arcfaceOutputs;
  final double afterLoadRssMb;
}

/// Persistent single-worker isolate owning SCRFD & ArcFace ORT sessions.
///
/// Uses [BackgroundIsolateBinaryMessenger.ensureInitialized] so all
/// `flutter_onnxruntime` `MethodChannel` calls and large `Float32List`
/// tensor serialization execute off the Dart UI isolate.
class PersistentAiWorker {
  Isolate? _isolate;
  SendPort? _commandPort;
  ReceivePort? _responsePort;
  StreamSubscription<dynamic>? _subscription;

  Completer<AiWorkerInitResult>? _initCompleter;
  final Map<int, Completer<AiWorkerBatchDone>> _batchCompleters = {};
  final Map<int, void Function(AiWorkerEvent)> _batchListeners = {};
  Completer<void>? _disposeCompleter;
  Future<void>? _disposeFuture;
  ReceivePort? _exitPort;
  int _nextBatchId = 1;
  bool _disposed = false;
  bool _disposing = false;

  bool get isReady =>
      _initCompleter?.isCompleted == true && !_disposed && !_disposing && _isolate != null;

  bool get isDisposed => _disposed;

  /// Spawns the persistent isolate and loads SCRFD and ArcFace models once.
  ///
  /// Can be called safely after [dispose] to reinitialize a fresh worker.
  Future<AiWorkerInitResult> initialize({
    required String scrfdModelPath,
    required String arcfaceModelPath,
    List<OrtProvider> providers = const [OrtProvider.CPU],
    int? intraOpNumThreads,
  }) async {
    if (_disposing && _disposeFuture != null) {
      await _disposeFuture;
    }
    if (_isolate != null && !_disposed) {
      return _initCompleter!.future;
    }
    _disposed = false;
    _disposing = false;
    _disposeFuture = null;
    final token = ServicesBinding.rootIsolateToken;
    if (token == null) {
      throw StateError(
        'ServicesBinding.rootIsolateToken is null; initialize WidgetsFlutterBinding first.',
      );
    }

    _responsePort = ReceivePort();
    _exitPort = ReceivePort();
    _initCompleter = Completer<AiWorkerInitResult>();
    final readyPort = Completer<SendPort>();

    _exitPort!.listen((_) {
      if (_initCompleter != null && !_initCompleter!.isCompleted) {
        _initCompleter!.completeError(
          StateError('Worker isolate exited before completing initialization.'),
        );
      }
      _failPendingBatches(
        StateError('Worker isolate terminated unexpectedly.'),
      );
      _isolate = null;
      _commandPort = null;
      _disposed = true;
    });

    _subscription = _responsePort!.listen((dynamic message) {
      final msg = message as Map<Object?, Object?>;
      final type = msg['type'] as String;

      switch (type) {
        case 'ready':
          readyPort.complete(msg['commandPort'] as SendPort);
        case 'init_ok':
          _initCompleter?.complete(
            AiWorkerInitResult(
              modelLoadMs: msg['modelLoadMs'] as int,
              availableProviders:
                  List<String>.from(msg['availableProviders'] as List),
              scrfdInputs: List<String>.from(msg['scrfdInputs'] as List),
              scrfdOutputs: List<String>.from(msg['scrfdOutputs'] as List),
              arcfaceInputs: List<String>.from(msg['arcfaceInputs'] as List),
              arcfaceOutputs: List<String>.from(msg['arcfaceOutputs'] as List),
              afterLoadRssMb: msg['afterLoadRssMb'] as double,
            ),
          );
        case 'init_err':
          _initCompleter?.completeError(
            StateError(msg['error'] as String),
          );
        case 'progress':
          final batchId = msg['batchId'] as int;
          _batchListeners[batchId]?.call(
            AiWorkerBatchProgress(
              completed: msg['completed'] as int,
              total: msg['total'] as int,
              currentTaskId: msg['taskId'] as String,
              stage: msg['stage'] as String,
            ),
          );
        case 'item_ok':
          final batchId = msg['batchId'] as int;
          final rawFaces = msg['faces'] as List<Object?>;
          final faces = rawFaces.map((raw) {
            final f = raw as Map<Object?, Object?>;
            final embTransfer = f['embedding'] as TransferableTypedData;
            final embBytes = embTransfer.materialize();
            return PrototypeFaceResult(
              bbox: List<double>.from(f['bbox'] as List),
              score: f['score'] as double,
              landmarks: (f['landmarks'] as List)
                  .map((pt) => List<double>.from(pt as List))
                  .toList(),
              embedding: embBytes.asFloat32List(),
              detectMs: f['detectMs'] as double,
              alignMs: f['alignMs'] as double,
              embedMs: f['embedMs'] as double,
              preprocessMs: f['preprocessMs'] as double,
              scrfdInferMs: f['scrfdInferMs'] as double,
              postprocessMs: f['postprocessMs'] as double,
              arcfaceInferMs: f['arcfaceInferMs'] as double,
            );
          }).toList();
          _batchListeners[batchId]?.call(
            AiWorkerItemSuccess(
              taskId: msg['taskId'] as String,
              faces: faces,
              totalItemMs: msg['totalItemMs'] as double,
              decodeInWorker: msg['decodeInWorker'] as bool,
              workerRssMb: msg['workerRssMb'] as double,
            ),
          );
        case 'item_err':
          final batchId = msg['batchId'] as int;
          _batchListeners[batchId]?.call(
            AiWorkerItemFailure(
              taskId: msg['taskId'] as String,
              error: msg['error'] as String,
            ),
          );
        case 'batch_done':
          final batchId = msg['batchId'] as int;
          final done = AiWorkerBatchDone(
            batchId: batchId,
            cancelled: msg['cancelled'] as bool,
            processedCount: msg['processedCount'] as int,
            errorCount: msg['errorCount'] as int,
          );
          _batchListeners[batchId]?.call(done);
          _batchListeners.remove(batchId);
          _batchCompleters.remove(batchId)?.complete(done);
        case 'disposed':
          _disposeCompleter?.complete();
      }
    });

    _isolate = await Isolate.spawn(
      _workerEntrypoint,
      {
        'replyPort': _responsePort!.sendPort,
        'token': token,
      },
      onExit: _exitPort!.sendPort,
      debugName: 'PixoraAiWorkerIsolate',
    );

    _commandPort = await readyPort.future;
    if (_disposed || _disposing) {
      throw StateError('Worker was disposed during initialization.');
    }
    _commandPort!.send({
      'cmd': 'init',
      'scrfdModelPath': scrfdModelPath,
      'arcfaceModelPath': arcfaceModelPath,
      'providers': providers.map((p) => p.index).toList(),
      'intraOpNumThreads': intraOpNumThreads,
    });

    return _initCompleter!.future;
  }

  /// Processes [tasks] strictly sequentially inside the worker isolate.
  ///
  /// When [onBatchId] is provided, delivers the allocated batch id immediately
  /// before queuing so callers can cancel that exact batch deterministically.
  Future<AiWorkerBatchDone> processBatch(
    List<AiWorkerTask> tasks, {
    void Function(AiWorkerEvent event)? onEvent,
    void Function(int batchId)? onBatchId,
  }) {
    if (_disposed || _disposing || _commandPort == null || _isolate == null) {
      throw StateError('PersistentAiWorker is not initialized or is disposed.');
    }
    final batchId = _nextBatchId++;
    onBatchId?.call(batchId);
    final completer = Completer<AiWorkerBatchDone>();
    _batchCompleters[batchId] = completer;
    if (onEvent != null) {
      _batchListeners[batchId] = onEvent;
    }

    _commandPort!.send({
      'cmd': 'process_batch',
      'batchId': batchId,
      'tasks': tasks
          .map(
            (t) => {
              'id': t.id,
              'imagePath': t.imagePath,
              'rgbaTransfer': t.predecodedRgba != null
                  ? TransferableTypedData.fromList([t.predecodedRgba!])
                  : null,
              'width': t.width,
              'height': t.height,
              'confThreshold': t.confThreshold,
              'nmsThreshold': t.nmsThreshold,
            },
          )
          .toList(),
    });
    return completer.future;
  }

  /// Requests cooperative cancellation of the currently queued/running batch.
  void cancelBatch(int batchId) {
    if (_disposed || _disposing || _commandPort == null || _isolate == null) {
      return;
    }
    _commandPort!.send({'cmd': 'cancel_batch', 'batchId': batchId});
  }

  /// Requests cooperative cancellation of all active queued batches.
  void cancelAll() {
    if (_disposed || _disposing || _commandPort == null || _isolate == null) {
      return;
    }
    for (final batchId in _batchCompleters.keys.toList()) {
      cancelBatch(batchId);
    }
  }

  void _failPendingBatches(Object error) {
    if (_batchCompleters.isEmpty) return;
    final ids = _batchCompleters.keys.toList();
    for (final batchId in ids) {
      _batchListeners.remove(batchId);
      final completer = _batchCompleters.remove(batchId);
      if (completer != null && !completer.isCompleted) {
        completer.completeError(error);
      }
    }
  }

  /// Cleanly closes ONNX Runtime sessions and shuts down the worker isolate.
  ///
  /// Safe to call multiple times or concurrently.
  Future<void> dispose() {
    if (_disposeFuture != null) {
      return _disposeFuture!;
    }
    if (_disposed) {
      return Future.value();
    }
    _disposing = true;
    _disposed = true;

    final future = () async {
      try {
        if (_commandPort != null && _isolate != null) {
          cancelAll();
          _disposeCompleter = Completer<void>();
          _commandPort!.send({'cmd': 'dispose'});
          await _disposeCompleter!.future.timeout(
            const Duration(seconds: 5),
            onTimeout: () {},
          );
        }
        _failPendingBatches(
          StateError('PersistentAiWorker disposed before batch completion.'),
        );
      } finally {
        await _subscription?.cancel();
        _subscription = null;
        _responsePort?.close();
        _responsePort = null;
        _exitPort?.close();
        _exitPort = null;
        _isolate?.kill(priority: Isolate.immediate);
        _isolate = null;
        _commandPort = null;
        _disposeCompleter = null;
        _disposing = false;
      }
    }();
    _disposeFuture = future;
    return future;
  }
}

/// Top-level worker isolate loop.
Future<void> _workerEntrypoint(Map<String, Object?> bootstrap) async {
  final replyPort = bootstrap['replyPort']! as SendPort;
  final token = bootstrap['token']! as RootIsolateToken;

  // Bind MethodChannel messenger in this background isolate to bypass Root UI isolate.
  BackgroundIsolateBinaryMessenger.ensureInitialized(token);

  final commandPort = ReceivePort();
  replyPort.send({'type': 'ready', 'commandPort': commandPort.sendPort});

  ScrfdArcFacePrototype? proto;
  final cancelledBatches = <int>{};
  final queue = StreamController<Map<Object?, Object?>>();

  // Dedicated sequential processor so cancel_batch messages arriving on commandPort
  // flip `cancelledBatches` immediately without waiting behind active inference.
  Future<void> runQueue() async {
    await for (final msg in queue.stream) {
      final cmd = msg['cmd'] as String;
      if (cmd == 'init') {
        try {
          final swLoad = Stopwatch()..start();
          final ort = OnnxRuntime();
          final providersRaw = List<int>.from(msg['providers'] as List);
          final providers =
              providersRaw.map((idx) => OrtProvider.values[idx]).toList();
          final availableProviders =
              (await ort.getAvailableProviders()).map((p) => p.name).toList();
          proto = await ScrfdArcFacePrototype.loadFromPaths(
            scrfdModelPath: msg['scrfdModelPath'] as String,
            arcfaceModelPath: msg['arcfaceModelPath'] as String,
            providers: providers,
            intraOpNumThreads: msg['intraOpNumThreads'] as int?,
          );
          swLoad.stop();
          replyPort.send({
            'type': 'init_ok',
            'modelLoadMs': swLoad.elapsedMilliseconds,
            'availableProviders': availableProviders,
            'scrfdInputs': proto!.scrfdSession.inputNames,
            'scrfdOutputs': proto!.scrfdSession.outputNames,
            'arcfaceInputs': proto!.arcfaceSession.inputNames,
            'arcfaceOutputs': proto!.arcfaceSession.outputNames,
            'afterLoadRssMb':
                double.parse((ProcessInfo.currentRss / (1024 * 1024)).toStringAsFixed(2)),
          });
        } catch (e) {
          replyPort.send({'type': 'init_err', 'error': e.toString()});
        }
      } else if (cmd == 'process_batch') {
        final batchId = msg['batchId'] as int;
        final tasks = List<Map<Object?, Object?>>.from(msg['tasks'] as List);
        var processed = 0;
        var errors = 0;
        var cancelled = false;

        for (var i = 0; i < tasks.length; i++) {
          if (cancelledBatches.contains(batchId)) {
            cancelled = true;
            break;
          }
          final task = tasks[i];
          final taskId = task['id'] as String;
          final imagePath = task['imagePath'] as String?;
          final rgbaTransfer = task['rgbaTransfer'] as TransferableTypedData?;
          final preWidth = task['width'] as int?;
          final preHeight = task['height'] as int?;
          final conf = (task['confThreshold'] as num).toDouble();
          final nms = (task['nmsThreshold'] as num).toDouble();

          replyPort.send({
            'type': 'progress',
            'batchId': batchId,
            'completed': i,
            'total': tasks.length,
            'taskId': taskId,
            'stage': 'decoding',
          });

          try {
            if (proto == null) {
              throw StateError('Worker models are not initialized.');
            }
            final swItem = Stopwatch()..start();
            final Uint8List rgba;
            final int width;
            final int height;
            final bool decodedInWorker;

            if (rgbaTransfer != null && preWidth != null && preHeight != null) {
              rgba = rgbaTransfer.materialize().asUint8List();
              width = preWidth;
              height = preHeight;
              decodedInWorker = false;
            } else if (imagePath != null) {
              final encodedBytes = await File(imagePath).readAsBytes();
              final decoded = await ScrfdArcFacePrototype.decodeRgba(
                Uint8List.fromList(encodedBytes),
              );
              rgba = decoded.rgba;
              width = decoded.width;
              height = decoded.height;
              decodedInWorker = true;
            } else {
              throw ArgumentError('Task $taskId missing both rgba and imagePath.');
            }

            if (cancelledBatches.contains(batchId)) {
              cancelled = true;
              break;
            }

            replyPort.send({
              'type': 'progress',
              'batchId': batchId,
              'completed': i,
              'total': tasks.length,
              'taskId': taskId,
              'stage': 'inferring',
            });

            // Already running inside the background isolate, so run Dart
            // pre/postprocessing inline here to avoid nested Isolate.run copies.
            final faces = await proto!.runOnRgba(
              rgba,
              width: width,
              height: height,
              confThreshold: conf,
              nmsThreshold: nms,
              offloadToIsolate: false,
              isCancelled: () => cancelledBatches.contains(batchId),
            );
            swItem.stop();

            if (cancelledBatches.contains(batchId)) {
              cancelled = true;
              break;
            }

            replyPort.send({
              'type': 'item_ok',
              'batchId': batchId,
              'taskId': taskId,
              'totalItemMs': swItem.elapsedMicroseconds / 1000.0,
              'decodeInWorker': decodedInWorker,
              'workerRssMb': double.parse(
                (ProcessInfo.currentRss / (1024 * 1024)).toStringAsFixed(2),
              ),
              'faces': faces
                  .map(
                    (f) => {
                      'bbox': f.bbox,
                      'score': f.score,
                      'landmarks': f.landmarks,
                      'embedding': TransferableTypedData.fromList([f.embedding]),
                      'detectMs': f.detectMs,
                      'alignMs': f.alignMs,
                      'embedMs': f.embedMs,
                      'preprocessMs': f.preprocessMs,
                      'scrfdInferMs': f.scrfdInferMs,
                      'postprocessMs': f.postprocessMs,
                      'arcfaceInferMs': f.arcfaceInferMs,
                    },
                  )
                  .toList(),
            });
            processed++;
          } on AiProcessingCancelledException {
            cancelled = true;
            break;
          } catch (e) {
            errors++;
            replyPort.send({
              'type': 'item_err',
              'batchId': batchId,
              'taskId': taskId,
              'error': e.toString(),
            });
          }
        }

        cancelledBatches.remove(batchId);
        replyPort.send({
          'type': 'batch_done',
          'batchId': batchId,
          'cancelled': cancelled,
          'processedCount': processed,
          'errorCount': errors,
        });
      } else if (cmd == 'dispose') {
        try {
          await proto?.dispose();
          proto = null;
        } finally {
          replyPort.send({'type': 'disposed'});
          commandPort.close();
          await queue.close();
        }
        return;
      }
    }
  }

  unawaited(runQueue());

  await for (final dynamic raw in commandPort) {
    final msg = raw as Map<Object?, Object?>;
    final cmd = msg['cmd'] as String;
    if (cmd == 'cancel_batch') {
      cancelledBatches.add(msg['batchId'] as int);
    } else {
      queue.add(msg);
    }
  }
}
