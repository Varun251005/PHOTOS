import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

/// Thrown when cooperative cancellation interrupts face detection or embedding.
class AiProcessingCancelledException implements Exception {
  const AiProcessingCancelledException([
    this.message = 'On-device AI processing was cancelled.',
  ]);

  final String message;

  @override
  String toString() => 'AiProcessingCancelledException: $message';
}

/// Isolated spike result for one detected & embedded face.
class PrototypeFaceResult {
  const PrototypeFaceResult({
    required this.bbox,
    required this.score,
    required this.landmarks,
    required this.embedding,
    required this.detectMs,
    required this.alignMs,
    required this.embedMs,
    this.preprocessMs = 0.0,
    this.scrfdInferMs = 0.0,
    this.postprocessMs = 0.0,
    this.arcfaceInferMs = 0.0,
  });

  final List<double> bbox; // [x1, y1, x2, y2] in original image pixels
  final double score;
  final List<List<double>> landmarks; // 5 x [x, y]
  final Float32List embedding; // 512-D L2-normalized
  final double detectMs;
  final double alignMs;
  final double embedMs;
  final double preprocessMs;
  final double scrfdInferMs;
  final double postprocessMs;
  final double arcfaceInferMs;
}

/// Isolated on-device ONNX Runtime prototype for SCRFD + 5-point alignment + ArcFace.
///
/// Mirrors `/home/jod/projects/PHOTO/ai-engine` preprocessing and decoding contracts
/// without touching production UI, Drift tables, or photo-import workflows.
class ScrfdArcFacePrototype {
  ScrfdArcFacePrototype({
    required this.scrfdSession,
    required this.arcfaceSession,
  });

  final OrtSession scrfdSession;
  final OrtSession arcfaceSession;

  static const int scrfdSize = 640;
  static const int arcfaceSize = 112;

  static const List<List<double>> _arcfaceRefLandmarks = [
    [38.2946, 51.6963],
    [73.5318, 51.5014],
    [56.0252, 71.7366],
    [41.5493, 92.3655],
    [70.7299, 92.2041],
  ];

  static Future<ScrfdArcFacePrototype> loadFromPaths({
    required String scrfdModelPath,
    required String arcfaceModelPath,
    List<OrtProvider> providers = const [OrtProvider.CPU],
    int? intraOpNumThreads,
  }) async {
    final ort = OnnxRuntime();
    final options = OrtSessionOptions(
      providers: providers,
      intraOpNumThreads: intraOpNumThreads,
    );
    final scrfd = await ort.createSession(scrfdModelPath, options: options);
    final arcface = await ort.createSession(arcfaceModelPath, options: options);
    return ScrfdArcFacePrototype(
      scrfdSession: scrfd,
      arcfaceSession: arcface,
    );
  }

  Future<void> dispose() async {
    await scrfdSession.close();
    await arcfaceSession.close();
  }

  /// Decode PNG/JPEG bytes into raw RGBA `(width, height, rgbaBytes)` via `dart:ui`.
  static Future<({int width, int height, Uint8List rgba})> decodeRgba(
    Uint8List encodedBytes,
  ) async {
    final codec = await ui.instantiateImageCodec(encodedBytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final width = image.width;
    final height = image.height;
    image.dispose();
    codec.dispose();
    if (byteData == null) {
      throw StateError('Failed to decode RGBA bytes from image.');
    }
    return (width: width, height: height, rgba: byteData.buffer.asUint8List());
  }

  /// Runs SCRFD detection, 5-point similarity alignment, and ArcFace embedding.
  Future<List<PrototypeFaceResult>> runOnEncodedImage(
    Uint8List encodedBytes, {
    double confThreshold = 0.5,
    double nmsThreshold = 0.4,
    bool offloadToIsolate = true,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() ?? false) {
      throw const AiProcessingCancelledException('Cancelled before decode.');
    }
    final decoded = await decodeRgba(encodedBytes);
    return runOnRgba(
      decoded.rgba,
      width: decoded.width,
      height: decoded.height,
      confThreshold: confThreshold,
      nmsThreshold: nmsThreshold,
      offloadToIsolate: offloadToIsolate,
      isCancelled: isCancelled,
    );
  }

  Future<List<PrototypeFaceResult>> runOnRgba(
    Uint8List rgba, {
    required int width,
    required int height,
    double confThreshold = 0.5,
    double nmsThreshold = 0.4,
    bool offloadToIsolate = true,
    bool Function()? isCancelled,
  }) async {
    void checkCancelled(String stage) {
      if (isCancelled?.call() ?? false) {
        throw AiProcessingCancelledException('Cancelled before $stage.');
      }
    }

    checkCancelled('SCRFD preprocessing');
    final swDet = Stopwatch()..start();

    // 1. SCRFD aspect-preserving resize + top-left zero-pad + RGB (x-127.5)/128.0
    final swPre = Stopwatch()..start();
    final prep = offloadToIsolate
        ? await Isolate.run(
            () => _prepareScrfdInput(rgba: rgba, width: width, height: height),
          )
        : _prepareScrfdInput(rgba: rgba, width: width, height: height);
    swPre.stop();
    final preprocessMs = swPre.elapsedMicroseconds / 1000.0;

    checkCancelled('SCRFD inference');

    final swInfer = Stopwatch()..start();
    final inputName = scrfdSession.inputNames.first;
    final inputTensor =
        await OrtValue.fromList(prep.input, [1, 3, scrfdSize, scrfdSize]);
    Map<String, OrtValue> rawOutputs = const {};
    final outArrays = <List<double>>[];
    try {
      rawOutputs = await scrfdSession.run({inputName: inputTensor});
    } finally {
      await inputTensor.dispose();
    }

    final outNames = scrfdSession.outputNames;
    try {
      for (final name in outNames) {
        final val = rawOutputs[name]!;
        final flat = await val.asFlattenedList();
        outArrays.add(flat.map((e) => (e as num).toDouble()).toList());
      }
    } finally {
      for (final val in rawOutputs.values) {
        await val.dispose();
      }
    }
    swInfer.stop();
    final scrfdInferMs = swInfer.elapsedMicroseconds / 1000.0;

    checkCancelled('SCRFD postprocessing');

    final swPost = Stopwatch()..start();
    final detScale = prep.detScale;
    final dets = offloadToIsolate
        ? await Isolate.run(
            () => _decodeScrfd(
              outputs: outArrays,
              detScale: detScale,
              origWidth: width,
              origHeight: height,
              confThreshold: confThreshold,
              nmsThreshold: nmsThreshold,
            ),
          )
        : _decodeScrfd(
            outputs: outArrays,
            detScale: detScale,
            origWidth: width,
            origHeight: height,
            confThreshold: confThreshold,
            nmsThreshold: nmsThreshold,
          );
    swPost.stop();
    final postprocessMs = swPost.elapsedMicroseconds / 1000.0;

    swDet.stop();
    final detectMs = swDet.elapsedMicroseconds / 1000.0;

    final results = <PrototypeFaceResult>[];
    for (final det in dets) {
      checkCancelled('face alignment');

      // 2. 5-point similarity alignment (112x112) + ArcFace NCHW normalization
      final swAlign = Stopwatch()..start();
      final landmarks = det.landmarks;
      final arcInput = offloadToIsolate
          ? await Isolate.run(
              () => _alignAndBuildArcfaceInput(
                rgba: rgba,
                srcWidth: width,
                srcHeight: height,
                landmarks: landmarks,
              ),
            )
          : _alignAndBuildArcfaceInput(
              rgba: rgba,
              srcWidth: width,
              srcHeight: height,
              landmarks: landmarks,
            );
      swAlign.stop();
      final alignMs = swAlign.elapsedMicroseconds / 1000.0;

      checkCancelled('ArcFace inference');

      // 3. ArcFace inference + L2 normalization
      final swEmbed = Stopwatch()..start();
      final arcTensor =
          await OrtValue.fromList(arcInput, [1, 3, arcfaceSize, arcfaceSize]);
      Map<String, OrtValue> arcOuts = const {};
      List<double> rawEmb;
      try {
        arcOuts =
            await arcfaceSession.run({arcfaceSession.inputNames.first: arcTensor});
      } finally {
        await arcTensor.dispose();
      }
      try {
        final embVal = arcOuts[arcfaceSession.outputNames.first]!;
        rawEmb = (await embVal.asFlattenedList())
            .map((e) => (e as num).toDouble())
            .toList();
      } finally {
        for (final val in arcOuts.values) {
          await val.dispose();
        }
      }
      final arcfaceInferMs = swEmbed.elapsedMicroseconds / 1000.0;

      final normed = _l2Normalize(rawEmb);
      swEmbed.stop();

      results.add(
        PrototypeFaceResult(
          bbox: det.bbox,
          score: det.score,
          landmarks: det.landmarks,
          embedding: normed,
          detectMs: detectMs,
          alignMs: alignMs,
          embedMs: swEmbed.elapsedMicroseconds / 1000.0,
          preprocessMs: preprocessMs,
          scrfdInferMs: scrfdInferMs,
          postprocessMs: postprocessMs,
          arcfaceInferMs: arcfaceInferMs,
        ),
      );
    }

    return results;
  }

  static ({Float32List input, double detScale}) _prepareScrfdInput({
    required Uint8List rgba,
    required int width,
    required int height,
  }) {
    final imRatio = height / width;
    final int newH;
    final int newW;
    if (imRatio > 1.0) {
      newH = scrfdSize;
      newW = math.max(1, (newH / imRatio).round());
    } else {
      newW = scrfdSize;
      newH = math.max(1, (newW * imRatio).round());
    }
    final detScale = newH / height;

    const plane = scrfdSize * scrfdSize;
    final scrfdInput = Float32List(3 * plane);
    const padVal = -127.5 / 128.0;
    scrfdInput.fillRange(0, scrfdInput.length, padVal);

    for (var dy = 0; dy < newH; dy++) {
      final sy = ((dy + 0.5) / newH * height - 0.5).clamp(0.0, height - 1.0);
      final y0 = sy.floor();
      final y1 = math.min(y0 + 1, height - 1);
      final wy = sy - y0;

      for (var dx = 0; dx < newW; dx++) {
        final sx = ((dx + 0.5) / newW * width - 0.5).clamp(0.0, width - 1.0);
        final x0 = sx.floor();
        final x1 = math.min(x0 + 1, width - 1);
        final wx = sx - x0;

        final idx00 = (y0 * width + x0) * 4;
        final idx01 = (y0 * width + x1) * 4;
        final idx10 = (y1 * width + x0) * 4;
        final idx11 = (y1 * width + x1) * 4;

        final dstIdx = dy * scrfdSize + dx;
        for (var c = 0; c < 3; c++) {
          final v00 = rgba[idx00 + c].toDouble();
          final v01 = rgba[idx01 + c].toDouble();
          final v10 = rgba[idx10 + c].toDouble();
          final v11 = rgba[idx11 + c].toDouble();
          final interp = (v00 * (1 - wx) + v01 * wx) * (1 - wy) +
              (v10 * (1 - wx) + v11 * wx) * wy;
          scrfdInput[c * plane + dstIdx] = (interp - 127.5) / 128.0;
        }
      }
    }
    return (input: scrfdInput, detScale: detScale);
  }

  static Float32List _alignAndBuildArcfaceInput({
    required Uint8List rgba,
    required int srcWidth,
    required int srcHeight,
    required List<List<double>> landmarks,
  }) {
    final m = _estimateSimilarity2x3(landmarks, _arcfaceRefLandmarks);
    final alignedRgb = _warpAffineBilinearRgb(
      rgba: rgba,
      srcWidth: srcWidth,
      srcHeight: srcHeight,
      matrix2x3: m,
      outSize: arcfaceSize,
    );

    const arcPlane = arcfaceSize * arcfaceSize;
    final arcInput = Float32List(3 * arcPlane);
    for (var i = 0; i < arcPlane; i++) {
      arcInput[i] = (alignedRgb[i * 3] - 127.5) / 127.5;
      arcInput[arcPlane + i] = (alignedRgb[i * 3 + 1] - 127.5) / 127.5;
      arcInput[2 * arcPlane + i] = (alignedRgb[i * 3 + 2] - 127.5) / 127.5;
    }
    return arcInput;
  }

  static Float32List _l2Normalize(List<double> vec) {
    var sumSq = 0.0;
    for (final v in vec) {
      sumSq += v * v;
    }
    final norm = math.sqrt(sumSq);
    final out = Float32List(vec.length);
    if (norm <= 1e-12) return out;
    for (var i = 0; i < vec.length; i++) {
      out[i] = vec[i] / norm;
    }
    return out;
  }

  static List<_RawDet> _decodeScrfd({
    required List<List<double>> outputs,
    required double detScale,
    required int origWidth,
    required int origHeight,
    required double confThreshold,
    required double nmsThreshold,
  }) {
    const strides = [8, 16, 32];
    const fmc = 3;
    const numAnchors = 2;
    final candidates = <_RawDet>[];

    for (var idx = 0; idx < fmc; idx++) {
      final stride = strides[idx];
      final scores = outputs[idx];
      final boxes = outputs[idx + fmc];
      final kpss = outputs[idx + fmc * 2];

      final fh = scrfdSize ~/ stride;
      final fw = scrfdSize ~/ stride;

      var anchorIdx = 0;
      for (var y = 0; y < fh; y++) {
        for (var x = 0; x < fw; x++) {
          final cx = x * stride.toDouble();
          final cy = y * stride.toDouble();
          for (var a = 0; a < numAnchors; a++) {
            final score = scores[anchorIdx];
            if (score >= confThreshold) {
              final bBase = anchorIdx * 4;
              final x1 = ((cx - boxes[bBase] * stride) / detScale)
                  .clamp(0.0, origWidth.toDouble());
              final y1 = ((cy - boxes[bBase + 1] * stride) / detScale)
                  .clamp(0.0, origHeight.toDouble());
              final x2 = ((cx + boxes[bBase + 2] * stride) / detScale)
                  .clamp(0.0, origWidth.toDouble());
              final y2 = ((cy + boxes[bBase + 3] * stride) / detScale)
                  .clamp(0.0, origHeight.toDouble());

              final kBase = anchorIdx * 10;
              final lms = <List<double>>[];
              for (var k = 0; k < 5; k++) {
                final lx = ((cx + kpss[kBase + k * 2] * stride) / detScale)
                    .clamp(0.0, origWidth.toDouble());
                final ly = ((cy + kpss[kBase + k * 2 + 1] * stride) / detScale)
                    .clamp(0.0, origHeight.toDouble());
                lms.add([lx, ly]);
              }
              candidates.add(
                _RawDet(bbox: [x1, y1, x2, y2], score: score, landmarks: lms),
              );
            }
            anchorIdx++;
          }
        }
      }
    }

    candidates.sort((a, b) => b.score.compareTo(a.score));
    final kept = <_RawDet>[];
    for (final c in candidates) {
      var suppress = false;
      for (final k in kept) {
        if (_iou(c.bbox, k.bbox) > nmsThreshold) {
          suppress = true;
          break;
        }
      }
      if (!suppress) kept.add(c);
    }
    return kept;
  }

  static double _iou(List<double> a, List<double> b) {
    final ix1 = math.max(a[0], b[0]);
    final iy1 = math.max(a[1], b[1]);
    final ix2 = math.min(a[2], b[2]);
    final iy2 = math.min(a[3], b[3]);
    final iw = math.max(0.0, ix2 - ix1 + 1.0);
    final ih = math.max(0.0, iy2 - iy1 + 1.0);
    final inter = iw * ih;
    final areaA = math.max(0.0, a[2] - a[0] + 1.0) * math.max(0.0, a[3] - a[1] + 1.0);
    final areaB = math.max(0.0, b[2] - b[0] + 1.0) * math.max(0.0, b[3] - b[1] + 1.0);
    final union = areaA + areaB - inter;
    return union > 0.0 ? inter / union : 0.0;
  }

  /// Closed-form 2D similarity transform (scale, rotation, translation) from 5 points.
  static List<double> _estimateSimilarity2x3(
    List<List<double>> src,
    List<List<double>> dst,
  ) {
    final n = src.length;
    var smx = 0.0, smy = 0.0, dmx = 0.0, dmy = 0.0;
    for (var i = 0; i < n; i++) {
      smx += src[i][0];
      smy += src[i][1];
      dmx += dst[i][0];
      dmy += dst[i][1];
    }
    smx /= n;
    smy /= n;
    dmx /= n;
    dmy /= n;

    // For 2D similarity [a -b tx; b a ty], least-squares solution:
    // a = sum((sx*dx + sy*dy)) / sum(sx^2 + sy^2)
    // b = sum((sx*dy - sy*dx)) / sum(sx^2 + sy^2)
    var numA = 0.0, numB = 0.0, den = 0.0;
    for (var i = 0; i < n; i++) {
      final sx = src[i][0] - smx;
      final sy = src[i][1] - smy;
      final dx = dst[i][0] - dmx;
      final dy = dst[i][1] - dmy;
      numA += sx * dx + sy * dy;
      numB += sx * dy - sy * dx;
      den += sx * sx + sy * sy;
    }
    final a = numA / den;
    final b = numB / den;
    final tx = dmx - (a * smx - b * smy);
    final ty = dmy - (b * smx + a * smy);
    return [a, -b, tx, b, a, ty];
  }

  static Uint8List _warpAffineBilinearRgb({
    required Uint8List rgba,
    required int srcWidth,
    required int srcHeight,
    required List<double> matrix2x3,
    required int outSize,
  }) {
    final a = matrix2x3[0], b = matrix2x3[1], tx = matrix2x3[2];
    final c = matrix2x3[3], d = matrix2x3[4], ty = matrix2x3[5];
    final det = a * d - b * c;
    final invA = d / det, invB = -b / det;
    final invC = -c / det, invD = a / det;

    final out = Uint8List(outSize * outSize * 3);
    for (var y = 0; y < outSize; y++) {
      for (var x = 0; x < outSize; x++) {
        final dx = x - tx;
        final dy = y - ty;
        final sx = invA * dx + invB * dy;
        final sy = invC * dx + invD * dy;

        if (sx < 0 || sx >= srcWidth - 1 || sy < 0 || sy >= srcHeight - 1) {
          continue;
        }
        final x0 = sx.floor();
        final y0 = sy.floor();
        final wx = sx - x0;
        final wy = sy - y0;

        final i00 = (y0 * srcWidth + x0) * 4;
        final i01 = (y0 * srcWidth + x0 + 1) * 4;
        final i10 = ((y0 + 1) * srcWidth + x0) * 4;
        final i11 = ((y0 + 1) * srcWidth + x0 + 1) * 4;

        final dstIdx = (y * outSize + x) * 3;
        for (var ch = 0; ch < 3; ch++) {
          final v = (rgba[i00 + ch] * (1 - wx) + rgba[i01 + ch] * wx) * (1 - wy) +
              (rgba[i10 + ch] * (1 - wx) + rgba[i11 + ch] * wx) * wy;
          out[dstIdx + ch] = v.round().clamp(0, 255);
        }
      }
    }
    return out;
  }
}

class _RawDet {
  _RawDet({
    required this.bbox,
    required this.score,
    required this.landmarks,
  });

  final List<double> bbox;
  final double score;
  final List<List<double>> landmarks;
}
