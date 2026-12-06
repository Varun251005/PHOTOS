import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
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

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final queue = library?.unidentifiedClusters ?? const [];

    if (queue.isEmpty) {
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

    final safeIdx = _index.clamp(0, queue.length - 1);
    final current = queue[safeIdx];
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
              '${safeIdx + 1} of ${queue.length} ${queue.length == 1 ? 'person' : 'people'} to review',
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
                if (safeIdx + 1 >= queue.length) {
                  context.go('/people/album/${current.id}');
                } else {
                  setState(() => _index++);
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
