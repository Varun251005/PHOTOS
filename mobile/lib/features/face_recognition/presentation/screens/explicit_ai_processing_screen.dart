import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/face_recognition/data/services/ai_model_readiness_service.dart';
import 'package:pixora/features/face_recognition/domain/entities/ai_model_manifest.dart';
import 'package:pixora/features/face_recognition/presentation/providers/ai_processing_providers.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/photo_import/presentation/widgets/processing_progress_indicator.dart';
import 'package:pixora/features/settings/presentation/providers/settings_providers.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// Explicit on-device AI face processing screen:
/// - Displays local ONNX model readiness cleanly as a recoverable state.
/// - Lets users select specific imported photos (never full-library auto scan).
/// - Displays live selected/processed/failed/skipped/remaining counts and state.
/// - Supports cooperative cancellation and explicit resumption of interrupted work.
class ExplicitAiProcessingScreen extends ConsumerStatefulWidget {
  const ExplicitAiProcessingScreen({
    super.key,
    this.initialSelectedPhotoIds = const {},
  });

  final Set<String> initialSelectedPhotoIds;

  @override
  ConsumerState<ExplicitAiProcessingScreen> createState() =>
      _ExplicitAiProcessingScreenState();
}

class _ExplicitAiProcessingScreenState
    extends ConsumerState<ExplicitAiProcessingScreen> {
  late final Set<String> _selectedIds = Set<String>.from(
    widget.initialSelectedPhotoIds,
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final aiState = ref.watch(explicitAiProcessingControllerProvider);
    final controller =
        ref.read(explicitAiProcessingControllerProvider.notifier);
    final provisioningState = ref.watch(modelProvisioningControllerProvider);
    final provisioningController =
        ref.read(modelProvisioningControllerProvider.notifier);
    final photosAsync = ref.watch(importedPhotosProvider);
    final allPhotos = photosAsync.value ?? const <ImportedPhoto>[];
    final peopleState = ref.watch(peopleControllerProvider).value;
    final pendingFaces = peopleState?.pendingReviewCount ?? 0;
    final suggestedFaces = peopleState?.suggestedFacesCount ?? 0;
    final unidentifiedFaces =
        peopleState?.unidentifiedOnlyFacesCount ?? pendingFaces;
    final faceRecognitionEnabled =
        ref.watch(settingsControllerProvider).value?.faceRecognitionEnabled ??
            true;

    final selectedPhotos =
        allPhotos.where((p) => _selectedIds.contains(p.id)).toList();
    final readiness = aiState.readiness;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Organize faces'),
            const SizedBox(height: 6),
            Text(
              'Choose specific photos to scan privately on this device.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            _ModelReadinessCard(
              readiness: readiness,
              provisioningState: provisioningState,
              isRunning: aiState.isRunning,
              onRecheck: controller.refreshStatus,
              onDownloadOrResume: provisioningController.startOrResumeDownload,
              onPauseDownload: provisioningController.pauseDownload,
              onDeleteModels: provisioningController.deleteModels,
            ),
            if (!faceRecognitionEnabled) ...[
              const SizedBox(height: 12),
              PixoraCalloutBanner(
                tone: PixoraBannerTone.yellow,
                leadingIcon: Icons.privacy_tip_outlined,
                title: 'Face recognition is turned off',
                subtitle:
                    'You disabled face recognition in Privacy settings. Turn it back on before scanning photos.',
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => context.push('/settings/privacy'),
                    child: Text(
                      'Open Privacy settings',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: palette.goldAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (aiState.recoverableCount > 0 && !aiState.isRunning) ...[
              const SizedBox(height: 12),
              PixoraCalloutBanner(
                tone: PixoraBannerTone.yellow,
                leadingIcon: Icons.restore_rounded,
                title:
                    '${aiState.recoverableCount} interrupted ${aiState.recoverableCount == 1 ? 'photo' : 'photos'} waiting',
                subtitle:
                    'Already completed photos stay saved. Resume only unfinished work.',
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: controller.resumeInterruptedProcessing,
                    child: Text(
                      'Resume interrupted (${aiState.recoverableCount})',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: palette.goldAccent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            _BatchProgressCard(aiState: aiState),
            if (pendingFaces > 0) ...[
              const SizedBox(height: 12),
              PixoraCalloutBanner(
                tone: PixoraBannerTone.green,
                leadingIcon: Icons.face_retouching_natural_rounded,
                title:
                    '$pendingFaces ${pendingFaces == 1 ? 'face' : 'faces'} ready for review',
                subtitle: (suggestedFaces > 0 && unidentifiedFaces > 0)
                    ? '$suggestedFaces suggested · $unidentifiedFaces unidentified — confirm before adding to People albums.'
                    : (suggestedFaces > 0)
                        ? '$suggestedFaces suggested ${suggestedFaces == 1 ? 'match' : 'matches'} ready to confirm.'
                        : 'Confirm or name faces before adding them to People albums.',
                onTap: () => context.push('/people/unidentified'),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Select photos (${_selectedIds.length} chosen)',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (allPhotos.isNotEmpty && !aiState.isRunning)
                  TextButton(
                    onPressed: () {
                      setState(() {
                        if (_selectedIds.length == allPhotos.length) {
                          _selectedIds.clear();
                        } else {
                          _selectedIds
                            ..clear()
                            ..addAll(allPhotos.map((p) => p.id));
                        }
                      });
                    },
                    child: Text(
                      _selectedIds.length == allPhotos.length
                          ? 'Clear'
                          : 'Select all',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: palette.goldAccent,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (allPhotos.isEmpty)
              const PixoraSurfaceCard(
                child: Text(
                  'Import photos first before running on-device face organization.',
                ),
              )
            else
              for (final photo in allPhotos) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PixoraSurfaceCard(
                    borderColor: _selectedIds.contains(photo.id)
                        ? palette.primaryYellow
                        : null,
                    onTap: aiState.isRunning
                        ? null
                        : () {
                            setState(() {
                              if (!_selectedIds.add(photo.id)) {
                                _selectedIds.remove(photo.id);
                              }
                            });
                          },
                    child: Row(
                      children: [
                        PixoraAvatar(
                          name: photo.displayName,
                          imagePath: photo.thumbnailPath,
                          size: 48,
                          borderRadius: 12,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            photo.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          _selectedIds.contains(photo.id)
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: _selectedIds.contains(photo.id)
                              ? palette.goldAccent
                              : palette.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (aiState.isRunning)
            PixoraActionButton(
              label: 'Cancel processing',
              secondary: true,
              onPressed: controller.cancelProcessing,
            )
          else
            PixoraActionButton(
              label: !faceRecognitionEnabled
                  ? 'Face recognition turned off'
                  : (selectedPhotos.isEmpty
                      ? 'Select photos above'
                      : 'Process ${selectedPhotos.length} selected ${selectedPhotos.length == 1 ? 'photo' : 'photos'}'),
              onPressed: (!faceRecognitionEnabled || selectedPhotos.isEmpty)
                  ? null
                  : () => controller.processSelectedPhotos(selectedPhotos),
            ),
          if (!aiState.isRunning &&
              aiState.phase == AiBatchUiPhase.cancelled &&
              aiState.recoverableCount > 0) ...[
            const SizedBox(height: 10),
            PixoraActionButton(
              label: 'Resume remaining (${aiState.recoverableCount})',
              secondary: true,
              onPressed: controller.resumeInterruptedProcessing,
            ),
          ],
        ],
      ),
    );
  }
}

class _ModelReadinessCard extends StatelessWidget {
  const _ModelReadinessCard({
    required this.readiness,
    required this.provisioningState,
    required this.isRunning,
    required this.onRecheck,
    required this.onDownloadOrResume,
    required this.onPauseDownload,
    required this.onDeleteModels,
  });

  final AiModelReadinessReport? readiness;
  final ModelProvisioningState provisioningState;
  final bool isRunning;
  final VoidCallback onRecheck;
  final VoidCallback onDownloadOrResume;
  final VoidCallback onPauseDownload;
  final VoidCallback onDeleteModels;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final status = readiness?.status;

    final (title, baseSubtitle, tone) = switch (status) {
      AiModelReadinessStatus.ready => (
          'ONNX models ready on device',
          'SCRFD (${_mb(readiness!.scrfdSizeBytes)}) & ArcFace (${_mb(readiness!.arcfaceSizeBytes)}) verified.',
          PixoraBannerTone.green,
        ),
      AiModelReadinessStatus.invalid => (
          'ONNX model validation failed',
          readiness?.issueMessage ??
              'Local model files look invalid or corrupted.',
          PixoraBannerTone.yellow,
        ),
      AiModelReadinessStatus.unsupportedWeb => (
          'On-device AI runs on native builds',
          readiness?.issueMessage ?? 'Placeholder fallback active on Web.',
          PixoraBannerTone.yellow,
        ),
      AiModelReadinessStatus.missing || null => (
          'ONNX models not provisioned yet',
          readiness?.issueMessage ??
              'Place scrfd_10g.onnx and arcface_w600k_r50.onnx in ${readiness?.recommendedDirectoryPath ?? 'app support storage'}.',
          PixoraBannerTone.yellow,
        ),
    };

    final subtitle = provisioningState.isDownloading
        ? provisioningState.statusMessage
        : (provisioningState.errorMessage != null &&
                status != AiModelReadinessStatus.ready)
            ? '$baseSubtitle\n${provisioningState.errorMessage}'
            : provisioningState.updateAvailable
                ? '$baseSubtitle\n${provisioningState.statusMessage}'
                : baseSubtitle;

    final canShowDownload = status != AiModelReadinessStatus.unsupportedWeb &&
        (status != AiModelReadinessStatus.ready ||
            provisioningState.updateAvailable);
    final downloadLabel = provisioningState.updateAvailable
        ? 'Update models'
        : (provisioningState.partialBytesOnDisk > 0
            ? 'Resume model download'
            : 'Download models (~191 MB)');

    return PixoraCalloutBanner(
      tone: tone,
      leadingIcon: status == AiModelReadinessStatus.ready
          ? Icons.verified_outlined
          : Icons.inventory_2_outlined,
      title: title,
      subtitle: subtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (provisioningState.isDownloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: provisioningState.progressFraction,
                minHeight: 7,
              ),
            ),
            const SizedBox(height: 6),
          ],
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              TextButton(
                onPressed: (isRunning || provisioningState.isDownloading)
                    ? null
                    : onRecheck,
                child: Text(
                  'Re-check models',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: status == AiModelReadinessStatus.ready
                        ? AppColors.successGreen
                        : palette.goldAccent,
                  ),
                ),
              ),
              if (provisioningState.isDownloading)
                TextButton(
                  onPressed: onPauseDownload,
                  child: Text(
                    'Pause download',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: palette.goldAccent,
                    ),
                  ),
                )
              else if (canShowDownload)
                TextButton(
                  onPressed: isRunning ? null : onDownloadOrResume,
                  child: Text(
                    downloadLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: palette.goldAccent,
                    ),
                  ),
                ),
              if (status == AiModelReadinessStatus.ready &&
                  !provisioningState.isDownloading)
                TextButton(
                  onPressed: isRunning ? null : onDeleteModels,
                  child: Text(
                    'Delete models',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _mb(int bytes) {
    if (bytes <= 0) return '0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _BatchProgressCard extends StatelessWidget {
  const _BatchProgressCard({required this.aiState});

  final ExplicitAiBatchState aiState;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return PixoraSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Processing status · ${aiState.phaseLabel}',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (aiState.usedFallback)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: palette.paleYellowSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Fallback',
                    style: textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            aiState.statusMessage,
            style: textTheme.bodySmall?.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: 10),
          ProcessingProgressIndicator(progress: aiState.progressFraction),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _StatChip(label: 'Selected', value: '${aiState.totalSelected}'),
              _StatChip(label: 'Processed', value: '${aiState.processedCount}'),
              _StatChip(label: 'Failed', value: '${aiState.failedCount}'),
              _StatChip(
                label: 'Skipped completed',
                value: '${aiState.skippedCompletedCount}',
              ),
              _StatChip(label: 'Remaining', value: '${aiState.remainingCount}'),
              _StatChip(
                label: 'Faces found',
                value: '${aiState.detectedFacesCount}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.paleYellowSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $value',
        style: textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: palette.textPrimary,
        ),
      ),
    );
  }
}
