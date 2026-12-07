import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_permission_status.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/features/settings/domain/entities/app_settings.dart';
import 'package:pixora/features/settings/presentation/providers/settings_providers.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 29 · Privacy & face data screen ("Private by design").
class PrivacySettingsScreen extends ConsumerWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final settings =
        ref.watch(settingsControllerProvider).value ?? const AppSettings();
    final permission = ref.watch(photoPermissionControllerProvider).value;

    final permissionLabel = switch (permission) {
      PhotoPermissionState.authorized => 'Full photo library access',
      PhotoPermissionState.limited => 'Selected photos only',
      PhotoPermissionState.denied ||
      PhotoPermissionState.permanentlyDenied =>
        'Access turned off',
      PhotoPermissionState.notDetermined || null => 'Check photo access',
    };

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Private by design'),
            const SizedBox(height: 6),
            Text(
              'Your memories aren\'t a business model.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 14),
            const PixoraCalloutBanner(
              tone: PixoraBannerTone.green,
              title: 'On-device intelligence',
              subtitle:
                  'Face detection and recognition happen right here. Your photos never need to leave your phone.',
            ),
            const SizedBox(height: 12),
            PixoraSurfaceCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Face recognition',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Group familiar faces automatically',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: settings.faceRecognitionEnabled,
                    activeTrackColor: AppColors.successGreen,
                    onChanged: (val) => ref
                        .read(settingsControllerProvider.notifier)
                        .setFaceRecognitionEnabled(val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixoraSurfaceCard(
              onTap: () => context.push('/error/permission'),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Photo access',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          permissionLabel,
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: palette.goldAccent),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixoraSurfaceCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Usage analytics',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Anonymous insights · Optional',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: settings.usageAnalyticsEnabled,
                    activeTrackColor: AppColors.successGreen,
                    onChanged: (val) => ref
                        .read(settingsControllerProvider.notifier)
                        .setUsageAnalyticsEnabled(val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixoraSurfaceCard(
              onTap: () => _showMetadataExportDialog(context, ref),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Export my data',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Names and organization metadata',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: palette.goldAccent),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixoraSurfaceCard(
              onTap: () => _confirmResetFaceData(context, ref),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Reset face data',
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Remove groups, keep original photos',
                          style: textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: palette.goldAccent),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const PixoraCalloutBanner(
              title: 'Originals stay untouched',
              subtitle: 'Deleting a face group never deletes a photo.',
            ),
          ],
        ),
      ),
      bottomActions: PixoraActionButton(
        label: 'Done',
        onPressed: () => context.pop(),
      ),
    );
  }

  Future<void> _showMetadataExportDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final photos = ref.read(importedPhotosProvider).value ?? const [];
    final people =
        ref.read(peopleControllerProvider).value?.namedPeople ?? const [];

    final summary = const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'photoCount': photos.length,
      'namedPeopleCount': people.length,
      'people': people
          .map((p) => {'id': p.id, 'name': p.label, 'photos': p.photoCount})
          .toList(),
    });

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Local metadata summary'),
        content: SingleChildScrollView(
          child: SelectableText(summary),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmResetFaceData(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset face data?'),
        content: const Text(
          'This removes local person groups and review history. Your original photos stay untouched.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(peopleControllerProvider.notifier).resetAllFaceData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Local face groups cleared.')),
        );
      }
    }
  }
}
