import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 39 · Split complete confirmation screen ("A fresh little group").
class SplitCompleteScreen extends StatelessWidget {
  const SplitCompleteScreen({
    super.key,
    required this.newPersonId,
    required this.sourceName,
    required this.movedCount,
    this.previewPaths = const [],
  });

  final String newPersonId;
  final String sourceName;
  final int movedCount;
  final List<String?> previewPaths;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 16),
        child: Column(
          children: [
            const Icon(
              Icons.check_rounded,
              size: 48,
              color: AppColors.successGreen,
            ),
            const SizedBox(height: 18),
            Text(
              'A fresh little group',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium?.copyWith(
                fontSize: 28,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$movedCount ${movedCount == 1 ? 'photo has' : 'photos have'} moved out of $sourceName\'s album into a new unnamed group.',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            if (previewPaths.isNotEmpty) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: i < previewPaths.length
                          ? AspectRatio(
                              aspectRatio: 1,
                              child: PixoraPhotoThumbnail(
                                path: previewPaths[i],
                                borderRadius: 14,
                              ),
                            )
                          : const AspectRatio(
                              aspectRatio: 1,
                              child: SizedBox.shrink(),
                            ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 20),
            const PixoraCalloutBanner(
              tone: PixoraBannerTone.green,
              title: 'Originals stay exactly as they were',
              subtitle:
                  'Only face grouping has changed. Nothing was deleted.',
            ),
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: 'Give this person a name',
            onPressed: () => context.push('/people/name/$newPersonId'),
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Done for now',
            secondary: true,
            onPressed: () => context.go('/people'),
          ),
        ],
      ),
    );
  }
}
