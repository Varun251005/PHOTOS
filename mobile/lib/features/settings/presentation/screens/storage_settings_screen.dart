import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 31 · Local Storage usage & cache management screen ("Room for more").
class StorageSettingsScreen extends ConsumerStatefulWidget {
  const StorageSettingsScreen({super.key});

  @override
  ConsumerState<StorageSettingsScreen> createState() =>
      _StorageSettingsScreenState();
}

class _StorageSettingsScreenState extends ConsumerState<StorageSettingsScreen> {
  bool _clearing = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final statsAsync = ref.watch(localStorageStatsProvider);

    final stats = statsAsync.value ??
        const LocalStorageStats(
          photoCount: 0,
          thumbnailBytes: 0,
          faceDataBytes: 0,
          tempBytes: 0,
          failedCount: 0,
        );

    final totalFormatted = LocalStorageStats.formatBytes(stats.totalBytes);
    final thumbsFormatted = LocalStorageStats.formatBytes(stats.thumbnailBytes);
    final faceFormatted = LocalStorageStats.formatBytes(stats.faceDataBytes);
    final tempFormatted = LocalStorageStats.formatBytes(stats.tempBytes);

    final totalPositive = stats.totalBytes > 0 ? stats.totalBytes : 1;
    final thumbWeight = stats.thumbnailBytes > 0
        ? ((stats.thumbnailBytes / totalPositive) * 100).round().clamp(1, 100)
        : 0;
    final faceWeight = stats.faceDataBytes > 0
        ? ((stats.faceDataBytes / totalPositive) * 100).round().clamp(1, 100)
        : 0;
    final tempWeight = stats.tempBytes > 0
        ? ((stats.tempBytes / totalPositive) * 100).round().clamp(1, 100)
        : 0;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Room for more'),
            const SizedBox(height: 6),
            Text(
              'Your memories, without the clutter.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            PixoraCalloutBanner(
              title: '$totalFormatted used',
              subtitle: 'Local Pixora data on this device.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$totalFormatted on this device',
                    style: textTheme.headlineMedium?.copyWith(
                      fontSize: 26,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 14,
                      width: double.infinity,
                      color: const Color(0xFFE8DFB8),
                      child: stats.totalBytes == 0
                          ? const SizedBox.shrink()
                          : Row(
                              children: [
                                if (thumbWeight > 0)
                                  Expanded(
                                    flex: thumbWeight,
                                    child: Container(
                                      color: AppColors.primaryYellow,
                                    ),
                                  ),
                                if (faceWeight > 0)
                                  Expanded(
                                    flex: faceWeight,
                                    child: Container(
                                      color: const Color(0xFF58CC02),
                                    ),
                                  ),
                                if (tempWeight > 0)
                                  Expanded(
                                    flex: tempWeight,
                                    child: Container(
                                      color: const Color(0xFF1CB0F6),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PixoraSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Photo thumbnails',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$thumbsFormatted (${stats.photoCount} indexed photos)',
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixoraSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Face recognition data',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    faceFormatted,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixoraSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Temporary files',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tempFormatted,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const PixoraCalloutBanner(
              tone: PixoraBannerTone.green,
              title: 'Your original photos are safe',
              subtitle:
                  'Clearing cached previews won\'t delete original photos or named people.',
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: _clearing
                ? 'Cleaning up…'
                : 'Clear $tempFormatted of temporary files',
            secondary: true,
            onPressed: _clearing
                ? null
                : () async {
                    setState(() => _clearing = true);
                    final removed = await ref
                        .read(localPhotoStorageProvider)
                        .cleanupOrphanedThumbnails();
                    await ref.read(localPhotoStorageProvider).clearBatchState();
                    ref.invalidate(localStorageStatsProvider);
                    if (!context.mounted) return;
                    setState(() => _clearing = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          removed > 0
                              ? 'Removed $removed orphaned cache files.'
                              : 'Temporary cache is already clean.',
                        ),
                      ),
                    );
                  },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Done',
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
