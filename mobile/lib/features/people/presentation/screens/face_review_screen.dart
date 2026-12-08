import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_photo_media.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 19 · Step-by-step face cluster review screen ("Meet a familiar face").
class FaceReviewScreen extends ConsumerStatefulWidget {
  const FaceReviewScreen({
    super.key,
    this.initialPersonId,
  });

  final String? initialPersonId;

  @override
  ConsumerState<FaceReviewScreen> createState() => _FaceReviewScreenState();
}

class _FaceReviewScreenState extends ConsumerState<FaceReviewScreen> {
  int _index = 0;
  bool _showFullPhotoContext = false;

  void _advanceAfterRemoval({
    required int safeIdx,
    required int totalItemsBefore,
    String? navigateToAlbumPersonId,
  }) {
    if (!mounted) return;
    if (totalItemsBefore <= 1 && navigateToAlbumPersonId != null) {
      context.go('/people/album/$navigateToAlbumPersonId');
      return;
    }
    setState(() {
      _showFullPhotoContext = false;
      _index = totalItemsBefore <= 1
          ? 0
          : safeIdx.clamp(0, totalItemsBefore - 2);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final clusters = library?.unidentifiedClusters ?? const <PersonCluster>[];
    final faces = library?.unidentifiedFaces ?? const <UnidentifiedFaceCandidate>[];
    final totalItems = clusters.length + faces.length;

    if (totalItems == 0) {
      return PixoraSubpageScaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PixoraTopBar(title: 'Meet a familiar face'),
              const Spacer(),
              Text(
                'All caught up! No faces left to review.',
                style: textTheme.headlineMedium?.copyWith(fontSize: 22),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              PixoraActionButton(
                label: 'Done',
                onPressed: () => context.go('/people'),
              ),
            ],
          ),
        ),
      );
    }

    final safeIdx = _index.clamp(0, totalItems - 1);
    if (safeIdx >= clusters.length) {
      final face = faces[safeIdx - clusters.length];
      final hasSuggestion = face.hasSuggestion;
      final candidateName = face.suggestedPersonName;
      return PixoraSubpageScaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PixoraTopBar(title: 'Meet a familiar face'),
              const SizedBox(height: 6),
              Text(
                '${safeIdx + 1} of $totalItems ${totalItems == 1 ? 'face' : 'faces'} to review',
                style: textTheme.bodyLarge?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Column(
                  children: [
                    SizedBox(
                      width: 248,
                      height: 248,
                      child: _showFullPhotoContext
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: PixoraPhotoThumbnail(
                                path: face.originalPath ?? face.thumbnailPath,
                                label: face.photoDisplayName,
                              ),
                            )
                          : PixoraFaceCropThumbnail(
                              thumbnailPath: face.thumbnailPath,
                              originalPath: face.originalPath,
                              label: hasSuggestion
                                  ? candidateName!
                                  : face.photoDisplayName,
                              photoWidth: face.photoWidth,
                              photoHeight: face.photoHeight,
                              bboxLeft: face.bboxLeft,
                              bboxTop: face.bboxTop,
                              bboxRight: face.bboxRight,
                              bboxBottom: face.bboxBottom,
                              borderRadius: 24,
                            ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => setState(
                        () => _showFullPhotoContext = !_showFullPhotoContext,
                      ),
                      icon: Icon(
                        _showFullPhotoContext
                            ? Icons.face_retouching_natural_rounded
                            : Icons.photo_size_select_large_rounded,
                        size: 18,
                      ),
                      label: Text(
                        _showFullPhotoContext
                            ? 'Show face crop'
                            : 'Show full photo context',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Text(
                  hasSuggestion
                      ? 'Is this $candidateName?'
                      : 'Do you know this person?',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    fontSize: 25,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  hasSuggestion
                      ? 'Suggested match in ${face.photoDisplayName} (unconfirmed). Confirming assigns it on your device.'
                      : 'Detected in ${face.photoDisplayName} (Face #${face.faceIndex + 1}). Choose or name a person to organize on this device.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              if (face.similarityScore != null) ...[
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Cosine similarity: ${face.similarityScore!.toStringAsFixed(3)} (diagnostic score, not probability)',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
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
            PixoraActionButton(
              label: hasSuggestion
                  ? 'Yes, this is $candidateName'
                  : 'Give this person a name',
              onPressed: () async {
                if (hasSuggestion && face.suggestedPersonId != null) {
                  await ref
                      .read(peopleControllerProvider.notifier)
                      .confirmFaceAssignment(
                        faceId: face.faceId,
                        targetPersonId: face.suggestedPersonId,
                      );
                  if (!context.mounted) return;
                  _advanceAfterRemoval(
                    safeIdx: safeIdx,
                    totalItemsBefore: totalItems,
                    navigateToAlbumPersonId: face.suggestedPersonId,
                  );
                } else {
                  context.push(
                    '/people/correct',
                    extra: <String, String?>{
                      'photoId': face.photoId,
                      'faceId': face.faceId,
                      'suggestedPersonId': face.suggestedPersonId,
                    },
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            PixoraActionButton(
              label: 'No, choose another person',
              secondary: true,
              onPressed: () => context.push(
                '/people/correct',
                extra: <String, String?>{
                  'photoId': face.photoId,
                  'faceId': face.faceId,
                  'suggestedPersonId': face.suggestedPersonId,
                },
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 0,
              children: [
                if (hasSuggestion)
                  TextButton(
                    onPressed: () async {
                      await ref
                          .read(peopleControllerProvider.notifier)
                          .markFaceUnidentified(faceId: face.faceId);
                    },
                    child: const Text('Mark as unidentified'),
                  ),
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(peopleControllerProvider.notifier)
                        .dismissFaceGroup(faceId: face.faceId);
                    if (!context.mounted) return;
                    _advanceAfterRemoval(
                      safeIdx: safeIdx,
                      totalItemsBefore: totalItems,
                    );
                  },
                  child: const Text('Dismiss face'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final current = clusters[safeIdx];
    final queueLength = totalItems;
    final candidateName = current.suggestedName ?? current.displayName;
    final hasSuggestion =
        candidateName != null && candidateName.trim().isNotEmpty;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Meet a familiar face'),
            const SizedBox(height: 6),
            Text(
              '${safeIdx + 1} of $queueLength ${queueLength == 1 ? 'person' : 'people'} to review',
              style: textTheme.bodyLarge?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: 268,
                height: 268,
                child: PixoraPhotoThumbnail(
                  path: current.representativeThumbnailPath,
                  label: hasSuggestion ? candidateName : 'Face review',
                  borderRadius: 24,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                hasSuggestion
                    ? 'Is this $candidateName?'
                    : 'Do you know this person?',
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(
                  fontSize: 25,
                  color: palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                hasSuggestion
                    ? 'Found in ${current.photoCount} photos. Naming this group will add these memories to $candidateName\'s album.'
                    : 'Found in ${current.photoCount} photos. Adding a name groups these memories on your device.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  fontSize: 13.5,
                  color: palette.textSecondary,
                ),
              ),
            ),
            if (current.photos.isNotEmpty) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: i < current.photos.length
                          ? AspectRatio(
                              aspectRatio: 1.05,
                              child: PixoraPhotoThumbnail(
                                path: current.photos[i].thumbnailPath,
                                label: current.photos[i].displayName,
                                borderRadius: 14,
                              ),
                            )
                          : const AspectRatio(
                              aspectRatio: 1.05,
                              child: SizedBox.shrink(),
                            ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: hasSuggestion
                ? 'Yes, this is $candidateName'
                : 'Give this person a name',
            onPressed: () async {
              if (hasSuggestion) {
                await ref.read(peopleControllerProvider.notifier).renamePerson(
                      personId: current.id,
                      newName: candidateName,
                    );
                if (!context.mounted) return;
                if (queueLength <= 1) {
                  context.go('/people/album/${current.id}');
                } else {
                  setState(() {
                    _index = safeIdx.clamp(0, queueLength - 2);
                  });
                }
              } else {
                context.push('/people/name/${current.id}');
              }
            },
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'No, choose another person',
            secondary: true,
            onPressed: () => context.push(
              '/people/correct',
              extra: <String, String?>{
                'personId': current.id,
                'photoId':
                    current.photos.isNotEmpty ? current.photos.first.id : null,
              },
            ),
          ),
        ],
      ),
    );
  }
}
