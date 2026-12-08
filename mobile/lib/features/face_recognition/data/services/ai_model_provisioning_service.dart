import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/domain/entities/ai_model_manifest.dart';
import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';

/// Response stream returned by [ModelDownloadClient] for a single artifact.
class ModelHttpStreamResponse {
  ModelHttpStreamResponse({
    required this.statusCode,
    required this.stream,
    this.contentLength,
    this.acceptsByteRange = false,
  });

  final int statusCode;
  final int? contentLength;
  final bool acceptsByteRange;
  final Stream<List<int>> stream;
}

/// Pluggable HTTPS transport abstraction for model downloads and test injection.
abstract interface class ModelDownloadClient {
  Future<ModelHttpStreamResponse> openStream({
    required Uri url,
    int rangeStart = 0,
  });

  void close();
}

/// Production `dart:io` [HttpClient] implementation enforcing strict HTTPS.
class SecureHttpModelDownloadClient implements ModelDownloadClient {
  SecureHttpModelDownloadClient({HttpClient Function()? clientFactory})
      : _clientFactory = clientFactory ?? HttpClient.new;

  final HttpClient Function() _clientFactory;
  HttpClient? _activeClient;

  @override
  Future<ModelHttpStreamResponse> openStream({
    required Uri url,
    int rangeStart = 0,
  }) async {
    if (url.scheme.toLowerCase() != 'https') {
      throw const ModelProvisioningException(
        'Insecure URL rejected. Models may only be downloaded over HTTPS.',
        code: ModelProvisioningErrorCode.insecureUrl,
      );
    }

    final client = _activeClient ??= _clientFactory();
    client.connectionTimeout = const Duration(seconds: 20);
    final req = await client.getUrl(url);
    if (rangeStart > 0) {
      req.headers.set(HttpHeaders.rangeHeader, 'bytes=$rangeStart-');
    }
    final resp = await req.close();
    final contentLength = resp.contentLength >= 0 ? resp.contentLength : null;
    final hasRangeHeader = resp.headers.value(HttpHeaders.contentRangeHeader) != null ||
        resp.statusCode == HttpStatus.partialContent;
    return ModelHttpStreamResponse(
      statusCode: resp.statusCode,
      contentLength: contentLength,
      acceptsByteRange: hasRangeHeader,
      stream: resp,
    );
  }

  @override
  void close() {
    _activeClient?.close(force: true);
    _activeClient = null;
  }
}

class ModelProvisioningException implements Exception {
  const ModelProvisioningException(
    this.message, {
    required this.code,
  });

  final String message;
  final ModelProvisioningErrorCode code;

  @override
  String toString() => 'ModelProvisioningException($code): $message';
}

class _DigestAccumulatorSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}

/// Manages explicit, verifiable HTTPS model provisioning, atomic installation,
/// interrupted download recovery, version updates, and model deletion.
///
/// Kept strictly independent of photo import and background library scanning.
class AiModelProvisioningService {
  AiModelProvisioningService({
    required this._readinessService,
    ModelDownloadClient Function()? clientFactory,
    this._availableBytesProvider,
  }) : _clientFactory = clientFactory ?? SecureHttpModelDownloadClient.new;

  static const String installedManifestFileName = 'installed_manifest.json';
  static const String _tempSubdirName = '.tmp_downloads';

  final AiModelReadinessService _readinessService;
  final ModelDownloadClient Function() _clientFactory;
  final Future<int?> Function(String path)? _availableBytesProvider;

  bool _cancelRequested = false;
  ModelDownloadClient? _activeClient;

  /// Inspects installed manifest metadata, partial `.part` downloads on disk,
  /// and whether [manifest] represents an update over the installed version.
  Future<ModelProvisioningState> inspectProvisioningState(
    AiModelManifest manifest,
  ) async {
    final modelDir = await _readinessService.resolveModelDirectoryPath();
    if (modelDir.startsWith('unsupported://')) {
      return const ModelProvisioningState(
        phase: ModelProvisioningPhase.idle,
        statusMessage: 'Model downloads run on native mobile/desktop builds.',
      );
    }

    final installed = await readInstalledManifest(modelDir);
    final readiness = await _readinessService.checkReadiness(
      overrideConfig: AiModelConfig(
        scrfdModelPath: '$modelDir/${manifest.detector.fileName}',
        arcfaceModelPath: '$modelDir/${manifest.embedder.fileName}',
      ),
    );
    final partialBytes = _sumPartialBytes(modelDir, manifest);

    final matchesInstalledVersion = readiness.isReady &&
        installed != null &&
        installed.manifestVersion == manifest.manifestVersion &&
        installed.scrfdSha256 == manifest.detector.expectedSha256.toLowerCase() &&
        installed.arcfaceSha256 == manifest.embedder.expectedSha256.toLowerCase();

    final updateAvailable = readiness.isReady && !matchesInstalledVersion;

    if (!manifest.commercialLicenseVerified && !readiness.isReady) {
      return ModelProvisioningState(
        phase: ModelProvisioningPhase.licenseBlocked,
        totalBytes: manifest.totalExpectedBytes,
        partialBytesOnDisk: partialBytes,
        installedRecord: installed,
        errorCode: ModelProvisioningErrorCode.licenseUnverified,
        statusMessage: manifest.licenseNotice,
        errorMessage: manifest.licenseNotice,
      );
    }

    if (updateAvailable) {
      return ModelProvisioningState(
        phase: ModelProvisioningPhase.updateAvailable,
        totalBytes: manifest.totalExpectedBytes,
        partialBytesOnDisk: partialBytes,
        installedRecord: installed,
        updateAvailable: true,
        statusMessage: installed == null
            ? 'Manually provisioned models active. Verified manifest update available.'
            : 'Update available (${installed.manifestVersion} -> ${manifest.manifestVersion}).',
      );
    }

    if (readiness.isReady) {
      return ModelProvisioningState(
        phase: ModelProvisioningPhase.installed,
        downloadedBytes: manifest.totalExpectedBytes,
        totalBytes: manifest.totalExpectedBytes,
        installedRecord: installed,
        statusMessage:
            'Models ready (${installed?.manifestVersion ?? 'local'}) for offline inference.',
      );
    }

    if (partialBytes > 0) {
      return ModelProvisioningState(
        phase: ModelProvisioningPhase.paused,
        downloadedBytes: partialBytes,
        totalBytes: manifest.totalExpectedBytes,
        partialBytesOnDisk: partialBytes,
        installedRecord: installed,
        statusMessage: 'Paused model download ready to resume.',
      );
    }

    return ModelProvisioningState(
      phase: ModelProvisioningPhase.idle,
      totalBytes: manifest.totalExpectedBytes,
      installedRecord: installed,
      statusMessage: 'Ready to download AI models (~191 MB) for offline use.',
    );
  }

  /// Downloads missing bytes over HTTPS into temporary `.part` files, verifies
  /// streaming SHA-256 and protobuf headers, and atomically installs models.
  Future<ModelProvisioningState> downloadAndInstall(
    AiModelManifest manifest, {
    void Function(ModelProvisioningState state)? onProgress,
    bool allowUnverifiedLicenseForTesting = false,
  }) async {
    _cancelRequested = false;

    if (!manifest.commercialLicenseVerified &&
        !allowUnverifiedLicenseForTesting) {
      final blocked = ModelProvisioningState(
        phase: ModelProvisioningPhase.licenseBlocked,
        totalBytes: manifest.totalExpectedBytes,
        errorCode: ModelProvisioningErrorCode.licenseUnverified,
        statusMessage: manifest.licenseNotice,
        errorMessage: manifest.licenseNotice,
      );
      onProgress?.call(blocked);
      return blocked;
    }

    for (final artifact in manifest.artifacts) {
      if (artifact.downloadUrl.scheme.toLowerCase() != 'https') {
        final insecure = ModelProvisioningState(
          phase: ModelProvisioningPhase.error,
          totalBytes: manifest.totalExpectedBytes,
          errorCode: ModelProvisioningErrorCode.insecureUrl,
          statusMessage: 'HTTPS required for model downloads.',
          errorMessage:
              'Rejected non-HTTPS URL for ${artifact.fileName}: ${artifact.downloadUrl}',
        );
        onProgress?.call(insecure);
        return insecure;
      }
    }

    final modelDir = await _readinessService.resolveModelDirectoryPath();
    if (modelDir.startsWith('unsupported://')) {
      return const ModelProvisioningState(
        phase: ModelProvisioningPhase.error,
        errorCode: ModelProvisioningErrorCode.networkError,
        statusMessage: 'Model download is unsupported on Web.',
        errorMessage: 'Model download requires native file storage.',
      );
    }

    final dir = Directory(modelDir);
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final tmpDir = Directory('$modelDir/$_tempSubdirName');
    if (!tmpDir.existsSync()) {
      tmpDir.createSync(recursive: true);
    }

    final remainingNeeded = _estimateRemainingBytes(modelDir, manifest);
    final freeBytes = await _checkFreeBytes(modelDir);
    if (freeBytes != null && remainingNeeded > 0) {
      // Require 10% headroom above remaining payload + staging rename safety.
      final requiredWithHeadroom = (remainingNeeded * 1.1).ceil();
      if (freeBytes < requiredWithHeadroom) {
        final partial = _sumPartialBytes(modelDir, manifest);
        final errState = ModelProvisioningState(
          phase: ModelProvisioningPhase.error,
          downloadedBytes: partial,
          totalBytes: manifest.totalExpectedBytes,
          partialBytesOnDisk: partial,
          errorCode: ModelProvisioningErrorCode.insufficientStorage,
          statusMessage: 'Not enough free device storage to download AI models.',
          errorMessage:
              'Need at least ${(requiredWithHeadroom / (1024 * 1024)).toStringAsFixed(0)} MB free; ${(freeBytes / (1024 * 1024)).toStringAsFixed(0)} MB available.',
        );
        onProgress?.call(errState);
        return errState;
      }
    }

    final client = _clientFactory();
    _activeClient = client;
    var cumulativeBytes = 0;
    final stagedPaths = <String, String>{};

    try {
      for (final artifact in manifest.artifacts) {
        if (_cancelRequested) {
          return _buildCancelledState(modelDir, manifest);
        }

        final stagedFile = File('${tmpDir.path}/${artifact.fileName}.staged');
        if (stagedFile.existsSync() &&
            await _verifyFile(stagedFile, artifact) == null) {
          cumulativeBytes += stagedFile.lengthSync();
          stagedPaths[artifact.id] = stagedFile.path;
          continue;
        }

        final partFile = File('${tmpDir.path}/${artifact.fileName}.part');
        var existingBytes = partFile.existsSync() ? partFile.lengthSync() : 0;
        if (artifact.expectedBytes > 0 && existingBytes > artifact.expectedBytes) {
          partFile.deleteSync();
          existingBytes = 0;
        }

        var skipTransfer =
            artifact.expectedBytes > 0 && existingBytes == artifact.expectedBytes;

        if (!skipTransfer) {
          final resp = await client.openStream(
            url: artifact.downloadUrl,
            rangeStart: existingBytes,
          );

          if (resp.statusCode == 416 &&
              existingBytes > 0 &&
              existingBytes == artifact.expectedBytes) {
            skipTransfer = true;
          } else if (resp.statusCode == HttpStatus.partialContent &&
              resp.acceptsByteRange &&
              existingBytes > 0) {
            // Append from existingBytes offset cleanly.
          } else if (resp.statusCode >= 200 && resp.statusCode < 300) {
            // Server ignored Range or returned 200 OK; reset partial file cleanly.
            if (partFile.existsSync()) {
              partFile.deleteSync();
            }
            existingBytes = 0;
          } else {
            throw ModelProvisioningException(
              'Download failed for ${artifact.fileName} (HTTP ${resp.statusCode}).',
              code: ModelProvisioningErrorCode.networkError,
            );
          }

          if (!skipTransfer) {
            final raf = await partFile.open(
              mode: existingBytes > 0 ? FileMode.append : FileMode.write,
            );
            var artifactWritten = existingBytes;
            try {
              onProgress?.call(
                ModelProvisioningState(
                  phase: ModelProvisioningPhase.downloading,
                  downloadedBytes: cumulativeBytes + artifactWritten,
                  totalBytes: manifest.totalExpectedBytes,
                  partialBytesOnDisk: cumulativeBytes + artifactWritten,
                  currentArtifactName: artifact.fileName,
                  statusMessage:
                      'Downloading ${artifact.fileName} (${_formatProgressMb(cumulativeBytes + artifactWritten, manifest.totalExpectedBytes)})...',
                ),
              );

              await for (final chunk in resp.stream) {
                if (_cancelRequested) {
                  await raf.flush();
                  await raf.close();
                  return _buildCancelledState(modelDir, manifest);
                }
                await raf.writeFrom(chunk);
                artifactWritten += chunk.length;
                onProgress?.call(
                  ModelProvisioningState(
                    phase: ModelProvisioningPhase.downloading,
                    downloadedBytes: cumulativeBytes + artifactWritten,
                    totalBytes: manifest.totalExpectedBytes,
                    partialBytesOnDisk: cumulativeBytes + artifactWritten,
                    currentArtifactName: artifact.fileName,
                    statusMessage:
                        'Downloading ${artifact.fileName} (${_formatProgressMb(cumulativeBytes + artifactWritten, manifest.totalExpectedBytes)})...',
                  ),
                );
              }
              await raf.flush();
            } finally {
              await raf.close();
            }
          }
        }

        if (_cancelRequested) {
          return _buildCancelledState(modelDir, manifest);
        }

        onProgress?.call(
          ModelProvisioningState(
            phase: ModelProvisioningPhase.verifying,
            downloadedBytes: cumulativeBytes + partFile.lengthSync(),
            totalBytes: manifest.totalExpectedBytes,
            partialBytesOnDisk: cumulativeBytes + partFile.lengthSync(),
            currentArtifactName: artifact.fileName,
            statusMessage: 'Verifying SHA-256 integrity for ${artifact.fileName}...',
          ),
        );

        final verifyErr = await _verifyFile(partFile, artifact);
        if (verifyErr != null) {
          // Delete corrupted `.part` so next retry downloads cleanly.
          if (partFile.existsSync()) {
            partFile.deleteSync();
          }
          throw ModelProvisioningException(
            verifyErr,
            code: verifyErr.contains('SHA-256')
                ? ModelProvisioningErrorCode.checksumMismatch
                : ModelProvisioningErrorCode.invalidModelFile,
          );
        }

        if (stagedFile.existsSync()) {
          stagedFile.deleteSync();
        }
        await partFile.rename(stagedFile.path);
        cumulativeBytes += stagedFile.lengthSync();
        stagedPaths[artifact.id] = stagedFile.path;
      }

      // Atomic installation of both verified staged models and manifest metadata.
      for (final artifact in manifest.artifacts) {
        final stagedPath = stagedPaths[artifact.id]!;
        final targetPath = '$modelDir/${artifact.fileName}';
        await File(stagedPath).rename(targetPath);
      }

      final record = InstalledModelRecord(
        manifestVersion: manifest.manifestVersion,
        detectorVersion: manifest.detector.modelVersion,
        embeddingModelVersion: manifest.embedder.modelVersion,
        scrfdSha256: manifest.detector.expectedSha256.toLowerCase(),
        arcfaceSha256: manifest.embedder.expectedSha256.toLowerCase(),
        installedAtUtc: DateTime.now().toUtc(),
      );
      await _writeInstalledManifestAtomically(modelDir, record);

      if (tmpDir.existsSync()) {
        tmpDir.deleteSync(recursive: true);
      }

      final installedState = ModelProvisioningState(
        phase: ModelProvisioningPhase.installed,
        downloadedBytes: manifest.totalExpectedBytes,
        totalBytes: manifest.totalExpectedBytes,
        installedRecord: record,
        statusMessage:
            'Models verified & installed (${record.manifestVersion}). Ready for offline inference.',
      );
      onProgress?.call(installedState);
      return installedState;
    } on ModelProvisioningException catch (e) {
      final partial = _sumPartialBytes(modelDir, manifest);
      final failed = ModelProvisioningState(
        phase: ModelProvisioningPhase.error,
        downloadedBytes: partial,
        totalBytes: manifest.totalExpectedBytes,
        partialBytesOnDisk: partial,
        errorCode: e.code,
        statusMessage: 'Model download failed.',
        errorMessage: e.message,
      );
      onProgress?.call(failed);
      return failed;
    } on FileSystemException catch (e) {
      final isSpaceError = _isInsufficientStorageException(e);
      final partial = _sumPartialBytes(modelDir, manifest);
      final failed = ModelProvisioningState(
        phase: ModelProvisioningPhase.error,
        downloadedBytes: partial,
        totalBytes: manifest.totalExpectedBytes,
        partialBytesOnDisk: partial,
        errorCode: isSpaceError
            ? ModelProvisioningErrorCode.insufficientStorage
            : ModelProvisioningErrorCode.networkError,
        statusMessage: isSpaceError
            ? 'Not enough storage space to finish model download.'
            : 'File system error during model installation.',
        errorMessage: e.osError?.message ?? e.message,
      );
      onProgress?.call(failed);
      return failed;
    } catch (e) {
      if (_cancelRequested) {
        final cancelled = _buildCancelledState(modelDir, manifest);
        onProgress?.call(cancelled);
        return cancelled;
      }
      final partial = _sumPartialBytes(modelDir, manifest);
      final failed = ModelProvisioningState(
        phase: ModelProvisioningPhase.error,
        downloadedBytes: partial,
        totalBytes: manifest.totalExpectedBytes,
        partialBytesOnDisk: partial,
        errorCode: ModelProvisioningErrorCode.networkError,
        statusMessage: 'Model download interrupted. You can safely resume.',
        errorMessage: e.toString(),
      );
      onProgress?.call(failed);
      return failed;
    } finally {
      _activeClient = null;
      client.close();
    }
  }

  /// Cancels an active download while preserving partial `.part` bytes on disk
  /// so resumption can continue from the saved byte offset.
  void requestCancel() {
    _cancelRequested = true;
    _activeClient?.close();
  }

  /// Deletes installed ONNX model files, manifest metadata, and temporary files
  /// without affecting imported photos, Drift face records, or People profiles.
  Future<void> deleteInstalledModels({AiModelManifest? manifest}) async {
    requestCancel();
    final modelDir = await _readinessService.resolveModelDirectoryPath();
    if (modelDir.startsWith('unsupported://')) return;

    final scrfdName =
        manifest?.detector.fileName ?? AiModelReadinessService.scrfdFileName;
    final arcName =
        manifest?.embedder.fileName ?? AiModelReadinessService.arcfaceFileName;

    for (final name in [scrfdName, arcName, installedManifestFileName]) {
      final f = File('$modelDir/$name');
      if (f.existsSync()) {
        await f.delete();
      }
    }
    final tmpDir = Directory('$modelDir/$_tempSubdirName');
    if (tmpDir.existsSync()) {
      await tmpDir.delete(recursive: true);
    }
  }

  Future<InstalledModelRecord?> readInstalledManifest(String modelDir) async {
    final file = File('$modelDir/$installedManifestFileName');
    if (!file.existsSync()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      return InstalledModelRecord.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeInstalledManifestAtomically(
    String modelDir,
    InstalledModelRecord record,
  ) async {
    final tmp = File('$modelDir/$installedManifestFileName.tmp');
    final target = File('$modelDir/$installedManifestFileName');
    await tmp.writeAsString(jsonEncode(record.toJson()), flush: true);
    await tmp.rename(target.path);
  }

  Future<String?> _verifyFile(File file, AiModelArtifactSpec spec) async {
    if (!file.existsSync()) {
      return 'Downloaded file ${spec.fileName} is missing.';
    }
    final size = file.lengthSync();
    if (spec.expectedBytes > 0 && size != spec.expectedBytes) {
      return '${spec.fileName} size mismatch (expected ${spec.expectedBytes} bytes, got $size).';
    }

    RandomAccessFile? raf;
    try {
      raf = file.openSync(mode: FileMode.read);
      final header = raf.readSync(16);
      final headerErr = AiModelReadinessService.validateOnnxHeaderBytes(header);
      if (headerErr != null) {
        return '${spec.fileName}: $headerErr';
      }
    } finally {
      raf?.closeSync();
    }

    final digestSink = _DigestAccumulatorSink();
    final converter = sha256.startChunkedConversion(digestSink);
    await for (final chunk in file.openRead()) {
      converter.add(chunk);
    }
    converter.close();
    final actualSha = digestSink.value?.toString().toLowerCase() ?? '';
    final expectedSha = spec.expectedSha256.toLowerCase();
    if (actualSha != expectedSha) {
      return 'SHA-256 verification failed for ${spec.fileName} (expected $expectedSha, got $actualSha).';
    }
    return null;
  }

  ModelProvisioningState _buildCancelledState(
    String modelDir,
    AiModelManifest manifest,
  ) {
    final partial = _sumPartialBytes(modelDir, manifest);
    return ModelProvisioningState(
      phase: ModelProvisioningPhase.paused,
      downloadedBytes: partial,
      totalBytes: manifest.totalExpectedBytes,
      partialBytesOnDisk: partial,
      errorCode: ModelProvisioningErrorCode.cancelled,
      statusMessage: 'Model download paused ($partial bytes saved for resume).',
    );
  }

  int _sumPartialBytes(String modelDir, AiModelManifest manifest) {
    var total = 0;
    for (final artifact in manifest.artifacts) {
      final part = File('$modelDir/$_tempSubdirName/${artifact.fileName}.part');
      final staged =
          File('$modelDir/$_tempSubdirName/${artifact.fileName}.staged');
      if (staged.existsSync()) {
        total += staged.lengthSync();
      } else if (part.existsSync()) {
        total += part.lengthSync();
      }
    }
    return total;
  }

  int _estimateRemainingBytes(String modelDir, AiModelManifest manifest) {
    final partial = _sumPartialBytes(modelDir, manifest);
    return (manifest.totalExpectedBytes - partial)
        .clamp(0, manifest.totalExpectedBytes);
  }

  Future<int?> _checkFreeBytes(String path) async {
    if (_availableBytesProvider != null) {
      return _availableBytesProvider(path);
    }
    if (Platform.isLinux || Platform.isAndroid || Platform.isMacOS) {
      try {
        final res = await Process.run('df', ['-Pk', path]);
        if (res.exitCode == 0) {
          final lines = (res.stdout as String).trim().split('\n');
          if (lines.length >= 2) {
            final cols = lines.last.trim().split(RegExp(r'\s+'));
            if (cols.length >= 4) {
              final availKb = int.tryParse(cols[3]);
              if (availKb != null) return availKb * 1024;
            }
          }
        }
      } catch (_) {}
    }
    return null;
  }

  bool _isInsufficientStorageException(FileSystemException e) {
    final errNo = e.osError?.errorCode;
    final msg = (e.osError?.message ?? e.message).toLowerCase();
    return errNo == 28 || msg.contains('no space') || msg.contains('disk full');
  }

  static String _formatProgressMb(int downloaded, int total) {
    final dlMb = (downloaded / (1024 * 1024)).toStringAsFixed(1);
    final totMb = (total / (1024 * 1024)).toStringAsFixed(1);
    return '$dlMb / $totMb MB';
  }
}
