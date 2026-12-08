import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/face_recognition/presentation/providers/ai_processing_providers.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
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
    final failedPhotos = ref.watch(failedAiPhotosProvider).value ?? const [];
    final clusters = library?.unidentifiedClusters ?? const [];
    final detectedFaces = library?.unidentifiedFaces ?? const [];
    final suggestedFaces =
        detectedFaces.where((f) => f.hasSuggestion).toList();
    final unidentifiedFaces =
        detectedFaces.where((f) => !f.hasSuggestion).toList();
    final totalPending = clusters.length + detectedFaces.length;
    final suggestedCount = suggestedFaces.length;
    final unidentifiedCount = clusters.length + unidentifiedFaces.length;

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
            if (totalPending == 0 && failedPhotos.isEmpty)
              const PixoraSurfaceCard(
                child: Text(
                  'When on-device face detection discovers new people, they will wait here for your confirmation.',
                ),
              )
            else ...[
              if (suggestedFaces.isNotEmpty) ...[
                Text(
                  'Suggested matches (${suggestedFaces.length})',
                  style: textTheme.titleMedium?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final face in suggestedFaces)
                  _buildFaceReviewCard(
                    context: context,
                    palette: palette,
                    textTheme: textTheme,
                    face: face,
                  ),
                const SizedBox(height: 8),
              ],
              if (clusters.isNotEmpty || unidentifiedFaces.isNotEmpty) ...[
                Text(
                  'Unidentified faces (${clusters.length + unidentifiedFaces.length})',
                  style: textTheme.titleMedium?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
              ],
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
              for (final face in unidentifiedFaces)
                _buildFaceReviewCard(
                  context: context,
                  palette: palette,
                  textTheme: textTheme,
                  face: face,
                ),
              if (failedPhotos.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Processing failures (${failedPhotos.length})',
                  style: textTheme.titleMedium?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in failedPhotos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: PixoraSurfaceCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.photo.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.state.errorMessage ??
                                      'On-device processing failed.',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          TextButton(
                            onPressed: () async {
                              await ref
                                  .read(
                                    explicitAiProcessingControllerProvider
                                        .notifier,
                                  )
                                  .processSelectedPhotos([item.photo]);
                              ref.invalidate(failedAiPhotosProvider);
                              await ref
                                  .read(peopleControllerProvider.notifier)
                                  .refresh();
                            },
                            child: const Text('Retry'),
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

  Widget _buildFaceReviewCard({
    required BuildContext context,
    required PixoraPalette palette,
    required TextTheme textTheme,
    required UnidentifiedFaceCandidate face,
  }) {
    final simText = face.similarityScore != null
        ? ' · cos ${face.similarityScore!.toStringAsFixed(3)} (diagnostic)'
        : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PixoraSurfaceCard(
        onTap: () => context.push(
          '/people/correct',
          extra: <String, String?>{
            'photoId': face.photoId,
            'faceId': face.faceId,
            'suggestedPersonId': face.suggestedPersonId,
          },
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: PixoraFaceCropThumbnail(
                thumbnailPath: face.thumbnailPath,
                originalPath: face.originalPath,
                label: face.suggestedPersonName ?? face.photoDisplayName,
                photoWidth: face.photoWidth,
                photoHeight: face.photoHeight,
                bboxLeft: face.bboxLeft,
                bboxTop: face.bboxTop,
                bboxRight: face.bboxRight,
                bboxBottom: face.bboxBottom,
                borderRadius: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Face #${face.faceIndex + 1} · ${face.photoDisplayName}',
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
                    face.hasSuggestion
                        ? 'Suggested: ${face.suggestedPersonName} (unconfirmed)$simText'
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
    );
  }
}
