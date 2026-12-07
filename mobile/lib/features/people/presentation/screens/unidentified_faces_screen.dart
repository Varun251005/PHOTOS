import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/shared/widgets/pixora_photo_media.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 18 · Unidentified faces review queue ("Who's this?").
class UnidentifiedFacesScreen extends ConsumerWidget {
  const UnidentifiedFacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final clusters = library?.unidentifiedClusters ?? const [];
    final detectedFaces = library?.unidentifiedFaces ?? const [];
    final totalPending = clusters.length + detectedFaces.length;
    final suggestedCount = library?.suggestedFacesCount ?? 0;
    final unidentifiedCount = library?.unidentifiedOnlyFacesCount ?? totalPending;

    final pendingSubtitle = totalPending == 0
        ? 'No unnamed face groups right now.'
        : (suggestedCount > 0 && unidentifiedCount > 0)
            ? '$totalPending faces to review ($suggestedCount suggested · $unidentifiedCount unidentified).'
            : (suggestedCount > 0)
                ? '$suggestedCount suggested ${suggestedCount == 1 ? 'match' : 'matches'} ready to confirm.'
                : '$totalPending ${totalPending == 1 ? 'face needs' : 'faces need'} a little introduction.';

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Who\'s this?'),
            const SizedBox(height: 6),
            Text(
              pendingSubtitle,
              style: textTheme.bodyLarge?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            const PixoraCalloutBanner(
              title: 'A name makes a memory easier to find',
              subtitle: 'These groups stay private on your device.',
            ),
            const SizedBox(height: 16),
            if (totalPending == 0)
              const PixoraSurfaceCard(
                child: Text(
                  'When on-device face detection discovers new people, they will wait here for your confirmation.',
                ),
              )
            else ...[
              for (var i = 0; i < clusters.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PixoraSurfaceCard(
                    onTap: () =>
                        context.push('/people/name/${clusters[i].id}'),
                    child: Row(
                      children: [
                        PixoraAvatar(
                          name: clusters[i].isNamed
                              ? clusters[i].label
                              : 'Person ${i + 1}',
                          imagePath: clusters[i].representativeThumbnailPath,
                          size: 56,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Person ${i + 1}',
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                clusters[i].suggestedName != null
                                    ? '${clusters[i].photoCount} photos · Suggested: ${clusters[i].suggestedName}'
                                    : '${clusters[i].photoCount} photos · ${clusters[i].isNamed ? clusters[i].label : 'No name yet'}',
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 13,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: palette.goldAccent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              for (var i = 0; i < detectedFaces.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: PixoraSurfaceCard(
                    onTap: () => context.push(
                      '/people/correct',
                      extra: <String, String?>{
                        'photoId': detectedFaces[i].photoId,
                        'faceId': detectedFaces[i].faceId,
                        'suggestedPersonId': detectedFaces[i].suggestedPersonId,
                      },
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 56,
                          height: 56,
                          child: PixoraFaceCropThumbnail(
                            thumbnailPath: detectedFaces[i].thumbnailPath,
                            originalPath: detectedFaces[i].originalPath,
                            label: detectedFaces[i].suggestedPersonName ??
                                detectedFaces[i].photoDisplayName,
                            photoWidth: detectedFaces[i].photoWidth,
                            photoHeight: detectedFaces[i].photoHeight,
                            bboxLeft: detectedFaces[i].bboxLeft,
                            bboxTop: detectedFaces[i].bboxTop,
                            bboxRight: detectedFaces[i].bboxRight,
                            bboxBottom: detectedFaces[i].bboxBottom,
                            borderRadius: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Face #${detectedFaces[i].faceIndex + 1} · ${detectedFaces[i].photoDisplayName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                detectedFaces[i].hasSuggestion
                                    ? 'Suggested: ${detectedFaces[i].suggestedPersonName} (unconfirmed)'
                                    : 'Unidentified · Tap to name or assign',
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 13,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: palette.goldAccent,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: totalPending > 0 ? 'Start reviewing' : 'Back to People',
            onPressed: () {
              if (totalPending > 0) {
                context.push('/people/review');
              } else {
                context.pop();
              }
            },
          ),
          if (totalPending > 0) ...[
            const SizedBox(height: 12),
            PixoraActionButton(
              label: 'Do this later',
              secondary: true,
              onPressed: () => context.pop(),
            ),
          ],
        ],
      ),
    );
  }
}
