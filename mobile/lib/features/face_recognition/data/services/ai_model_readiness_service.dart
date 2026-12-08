import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';

/// Readiness classification for local SCRFD + ArcFace ONNX models.
enum AiModelReadinessStatus {
  missing,
  invalid,
  ready,
  unsupportedWeb,
}

/// Result of checking and validating local ONNX model files before opening
/// ONNX Runtime sessions.
@immutable
class AiModelReadinessReport {
  const AiModelReadinessReport({
    required this.status,
    required this.scrfdPath,
    required this.arcfacePath,
    required this.scrfdExists,
    required this.arcfaceExists,
    required this.scrfdSizeBytes,
    required this.arcfaceSizeBytes,
    required this.recommendedDirectoryPath,
    this.config,
    this.issueMessage,
  });

  final AiModelReadinessStatus status;
  final String scrfdPath;
  final String arcfacePath;
  final bool scrfdExists;
  final bool arcfaceExists;
  final int scrfdSizeBytes;
  final int arcfaceSizeBytes;
  final String recommendedDirectoryPath;
  final AiModelConfig? config;
  final String? issueMessage;

  bool get isReady => status == AiModelReadinessStatus.ready && config != null;
}

/// Validates local ONNX model availability separately from photo import and
/// inference, keeping missing or corrupt files as recoverable user states.
class AiModelReadinessService {
  AiModelReadinessService({
    this.modelDirectoryProvider,
    this.minValidModelBytes = 1024 * 1024,
    bool? isDebugBuildOverride,
    String? debugThresholdDefineOverride,
    this.debugLogSink,
  })  : _isDebugBuild = isDebugBuildOverride ?? kDebugMode,
        _debugThresholdDefine =
            debugThresholdDefineOverride ?? _rawDebugThresholdDefine;

  static const String scrfdFileName = 'scrfd_10g.onnx';
  static const String arcfaceFileName = 'arcface_w600k_r50.onnx';

  /// Build-time `--dart-define` key enabling developer threshold overrides in
  /// debug builds (`flutter build apk --debug --dart-define=PIXORA_DEBUG_RECOGNITION_THRESHOLD=...`).
  static const String debugThresholdDefineKey =
      'PIXORA_DEBUG_RECOGNITION_THRESHOLD';
  static const String debugSuggestionThresholdDefineKey =
      'PIXORA_DEBUG_SUGGESTION_THRESHOLD';
  static const String debugAutoConfirmDefineKey = 'PIXORA_DEBUG_AUTO_CONFIRM';
  static const String debugAutoConfirmThresholdDefineKey =
      'PIXORA_DEBUG_AUTO_CONFIRM_THRESHOLD';
  static const String debugAutoConfirmMarginDefineKey =
      'PIXORA_DEBUG_AUTO_CONFIRM_MARGIN';

  static const String _rawDebugThresholdDefine = String.fromEnvironment(
    debugThresholdDefineKey,
  );
  static const String _rawDebugSuggestionThresholdDefine =
      String.fromEnvironment(debugSuggestionThresholdDefineKey);
  static const String _rawDebugAutoConfirmDefine = String.fromEnvironment(
    debugAutoConfirmDefineKey,
  );
  static const String _rawDebugAutoConfirmThresholdDefine =
      String.fromEnvironment(debugAutoConfirmThresholdDefineKey);
  static const String _rawDebugAutoConfirmMarginDefine = String.fromEnvironment(
    debugAutoConfirmMarginDefineKey,
  );

  final Future<String> Function()? modelDirectoryProvider;
  final int minValidModelBytes;
  final bool _isDebugBuild;
  final String _debugThresholdDefine;
  final void Function(String message)? debugLogSink;

  /// Resolves the developer threshold override strictly in debug builds.
  ///
  /// Release and profile builds (`isDebugBuild == false`) unconditionally return
  /// `null`, ignoring any build-time override. Returns `null` when omitted or
  /// invalid so production defaults remain uncalibrated (`null`).
  static double? resolveDebugThresholdOverride({
    String rawDefine = _rawDebugThresholdDefine,
    bool isDebugBuild = kDebugMode,
    void Function(String message)? debugLogSink,
  }) {
    if (!isDebugBuild) {
      return null;
    }
    final trimmed = rawDefine.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite || parsed < -1.0 || parsed > 1.0) {
      (debugLogSink ?? debugPrint)(
        '[PixoraAI] config_warning invalid $debugThresholdDefineKey="$trimmed"; ignoring and keeping threshold=null.',
      );
      return null;
    }
    return parsed;
  }

  static ({bool allowAutoConfirm, double? threshold, double? margin})
      resolveDebugAutoConfirmPolicy({
    String rawAllow = _rawDebugAutoConfirmDefine,
    String rawThreshold = _rawDebugAutoConfirmThresholdDefine,
    String rawMargin = _rawDebugAutoConfirmMarginDefine,
    bool isDebugBuild = kDebugMode,
  }) {
    if (!isDebugBuild) {
      return (allowAutoConfirm: false, threshold: null, margin: null);
    }
    final enabled = rawAllow.trim().toLowerCase() == 'true';
    if (!enabled) {
      return (allowAutoConfirm: false, threshold: null, margin: null);
    }
    final t = double.tryParse(rawThreshold.trim());
    final m = double.tryParse(rawMargin.trim());
    if (t == null ||
        !t.isFinite ||
        t < -1.0 ||
        t > 1.0 ||
        m == null ||
        !m.isFinite ||
        m < 0.0 ||
        m > 2.0) {
      return (allowAutoConfirm: false, threshold: null, margin: null);
    }
    return (allowAutoConfirm: true, threshold: t, margin: m);
  }

  String? _cachedDirPath;

  Future<String> resolveModelDirectoryPath() async {
    if (modelDirectoryProvider != null) {
      return modelDirectoryProvider!();
    }
    if (kIsWeb) return 'unsupported://web';
    if (_cachedDirPath != null) return _cachedDirPath!;
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return '';
    }
    try {
      final supportDir = await getApplicationSupportDirectory();
      final resolved = '${supportDir.path}/pixora_models';
      _cachedDirPath = resolved;
      return resolved;
    } catch (_) {
      return '';
    }
  }

  /// Checks whether both [scrfd_10g.onnx] and [arcface_w600k_r50.onnx] exist
  /// and pass file/header validation prior to creating ONNX Runtime sessions.
  Future<AiModelReadinessReport> checkReadiness({
    AiModelConfig? overrideConfig,
  }) async {
    final recDir = await resolveModelDirectoryPath();
    final scrfdPath = overrideConfig?.scrfdModelPath ?? '$recDir/$scrfdFileName';
    final arcfacePath =
        overrideConfig?.arcfaceModelPath ?? '$recDir/$arcfaceFileName';

    if (kIsWeb) {
      return AiModelReadinessReport(
        status: AiModelReadinessStatus.unsupportedWeb,
        scrfdPath: scrfdPath,
        arcfacePath: arcfacePath,
        scrfdExists: false,
        arcfaceExists: false,
        scrfdSizeBytes: 0,
        arcfaceSizeBytes: 0,
        recommendedDirectoryPath: recDir,
        issueMessage:
            'On-device ONNX inference runs on native mobile/desktop builds; using placeholder fallback on Web.',
      );
    }

    final scrfdCheck = await _validateModelFile(
      scrfdPath,
      minBytes: minValidModelBytes,
    );
    final arcCheck = await _validateModelFile(
      arcfacePath,
      minBytes: minValidModelBytes,
    );

    if (!scrfdCheck.exists || !arcCheck.exists) {
      final missingNames = <String>[
        if (!scrfdCheck.exists) scrfdFileName,
        if (!arcCheck.exists) arcfaceFileName,
      ];
      return AiModelReadinessReport(
        status: AiModelReadinessStatus.missing,
        scrfdPath: scrfdPath,
        arcfacePath: arcfacePath,
        scrfdExists: scrfdCheck.exists,
        arcfaceExists: arcCheck.exists,
        scrfdSizeBytes: scrfdCheck.sizeBytes,
        arcfaceSizeBytes: arcCheck.sizeBytes,
        recommendedDirectoryPath: recDir,
        issueMessage:
            'Missing local ONNX model(s): ${missingNames.join(', ')}. Photo import still works normally.',
      );
    }

    if (!scrfdCheck.valid || !arcCheck.valid) {
      final reasons = <String>[
        if (!scrfdCheck.valid) '$scrfdFileName: ${scrfdCheck.error}',
        if (!arcCheck.valid) '$arcfaceFileName: ${arcCheck.error}',
      ];
      return AiModelReadinessReport(
        status: AiModelReadinessStatus.invalid,
        scrfdPath: scrfdPath,
        arcfacePath: arcfacePath,
        scrfdExists: true,
        arcfaceExists: true,
        scrfdSizeBytes: scrfdCheck.sizeBytes,
        arcfaceSizeBytes: arcCheck.sizeBytes,
        recommendedDirectoryPath: recDir,
        issueMessage: reasons.join(' '),
      );
    }

    final installedVersions = _readInstalledVersionsSync(recDir);
    final debugThreshold = overrideConfig == null
        ? resolveDebugThresholdOverride(
            rawDefine: _debugThresholdDefine,
            isDebugBuild: _isDebugBuild,
            debugLogSink: debugLogSink,
          )
        : null;
    final debugSuggestionThreshold = overrideConfig == null
        ? resolveDebugThresholdOverride(
            rawDefine: _rawDebugSuggestionThresholdDefine,
            isDebugBuild: _isDebugBuild,
            debugLogSink: debugLogSink,
          )
        : null;
    final debugAutoPolicy = overrideConfig == null
        ? resolveDebugAutoConfirmPolicy(isDebugBuild: _isDebugBuild)
        : (allowAutoConfirm: false, threshold: null, margin: null);
    final validatedConfig = overrideConfig ??
        AiModelConfig(
          scrfdModelPath: scrfdPath,
          arcfaceModelPath: arcfacePath,
          detectorVersion: installedVersions?.detectorVersion ?? 'scrfd_10g',
          embeddingModelVersion:
              installedVersions?.embeddingModelVersion ?? 'arcface_w600k_r50',
          recognitionSimilarityThreshold: debugThreshold,
          suggestionSimilarityThreshold: debugSuggestionThreshold,
          autoConfirmSimilarityThreshold: debugAutoPolicy.threshold,
          autoConfirmMargin: debugAutoPolicy.margin,
          allowAutoConfirm: debugAutoPolicy.allowAutoConfirm,
        );
    if (_isDebugBuild) {
      (debugLogSink ?? debugPrint)(
        '[PixoraAI] config_resolved scrfd_ready=true arcface_ready=true '
        'detector=${validatedConfig.detectorVersion} '
        'embedder=${validatedConfig.embeddingModelVersion} '
        'recognition_threshold=${validatedConfig.recognitionSimilarityThreshold ?? 'null'} '
        'suggestion_threshold=${validatedConfig.effectiveSuggestionThreshold ?? 'null'}',
      );
    }

    return AiModelReadinessReport(
      status: AiModelReadinessStatus.ready,
      scrfdPath: scrfdPath,
      arcfacePath: arcfacePath,
      scrfdExists: true,
      arcfaceExists: true,
      scrfdSizeBytes: scrfdCheck.sizeBytes,
      arcfaceSizeBytes: arcCheck.sizeBytes,
      recommendedDirectoryPath: recDir,
      config: validatedConfig,
    );
  }

  Future<({bool exists, bool valid, int sizeBytes, String? error})>
      _validateModelFile(
    String path, {
    required int minBytes,
  }) async {
    final stat = FileStat.statSync(path);
    if (stat.type == FileSystemEntityType.notFound) {
      return (exists: false, valid: false, sizeBytes: 0, error: 'Not found');
    }
    if (stat.type != FileSystemEntityType.file) {
      return (
        exists: true,
        valid: false,
        sizeBytes: 0,
        error: 'Path is not a regular file.',
      );
    }

    final file = File(path);
    final size = stat.size;
    if (size <= 0) {
      return (
        exists: true,
        valid: false,
        sizeBytes: 0,
        error: 'Model file is empty (0 bytes).',
      );
    }
    if (size < minBytes) {
      return (
        exists: true,
        valid: false,
        sizeBytes: size,
        error: 'Model file looks truncated ($size bytes).',
      );
    }

    RandomAccessFile? raf;
    try {
      raf = file.openSync(mode: FileMode.read);
      final header = raf.readSync(16);
      final headerError = validateOnnxHeaderBytes(header);
      if (headerError != null) {
        return (
          exists: true,
          valid: false,
          sizeBytes: size,
          error: headerError,
        );
      }

      return (exists: true, valid: true, sizeBytes: size, error: null);
    } finally {
      raf?.closeSync();
    }
  }

  ({String detectorVersion, String embeddingModelVersion})?
      _readInstalledVersionsSync(String dir) {
    final manifestFile = File('$dir/installed_manifest.json');
    if (!manifestFile.existsSync()) return null;
    try {
      final decoded = jsonDecode(manifestFile.readAsStringSync());
      if (decoded is! Map<String, dynamic>) return null;
      final det = decoded['detectorVersion'] as String?;
      final emb = decoded['embeddingModelVersion'] as String?;
      if (det == null || emb == null || det.isEmpty || emb.isEmpty) {
        return null;
      }
      return (detectorVersion: det, embeddingModelVersion: emb);
    } catch (_) {
      return null;
    }
  }

  /// Validates the initial bytes of a binary ONNX ModelProto file without
  /// loading the entire weights file into memory. Returns `null` when valid.
  static String? validateOnnxHeaderBytes(List<int> header) {
    if (header.isEmpty) {
      return 'Could not read model header.';
    }
    if (header.every((b) => b == 0)) {
      return 'Model header is corrupted (all-zero bytes).';
    }
    final first = header.first;
    // Guard against HTML/JSON/plain-text error downloads stored as .onnx.
    if (first == 0x3C || first == 0x7B || first == 0x5B) {
      return 'File appears to be text/HTML rather than binary ONNX protobuf.';
    }
    // ONNX ModelProto uses protobuf wire format: field >= 1, wireType in 0..5.
    final wireType = first & 0x07;
    final fieldNum = first >> 3;
    if (fieldNum == 0 || wireType > 5) {
      return 'Invalid ONNX protobuf header tag (0x${first.toRadixString(16)}).';
    }
    return null;
  }
}
