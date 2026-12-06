import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 22 · Split people screen ("Not the same person?").
class SplitPeopleScreen extends ConsumerStatefulWidget {
  const SplitPeopleScreen({
    super.key,
    required this.personId,
  });

  final String personId;

  @override
  ConsumerState<SplitPeopleScreen> createState() => _SplitPeopleScreenState();
}

class _SplitPeopleScreenState extends ConsumerState<SplitPeopleScreen> {
  final Set<String> _selectedPhotoIds = <String>{};
  bool _splitting = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final person = library?.findById(widget.personId);

    if (person == null) {
      return PixoraSubpageScaffold(
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: PixoraTopBar(title: 'Not the same person?'),
        ),
      );
    }

    final photos = person.photos;
    final selectedCount = _selectedPhotoIds.length;
    final canMove = selectedCount > 0 && selectedCount < photos.length;

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PixoraTopBar(title: 'Not the same person?'),
            const SizedBox(height: 6),
            Text(
              'Select photos to move out of ${person.firstName}\'s group.',
              style: textTheme.bodyLarge?.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(height: 14),
            Text(
              '${person.firstName}  ·  ${person.photoCount} photos',
              style: textTheme.titleLarge?.copyWith(
                fontSize: 17,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            if (photos.isEmpty)
              const PixoraCalloutBanner(
                title: 'No photos to split',
                subtitle: 'Add more photos to split a group.',
              )
            else ...[
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: photos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (context, idx) {
                  final photo = photos[idx];
                  final selected = _selectedPhotoIds.contains(photo.id);
                  return InkWell(
                    onTap: () {
                      setState(() {
                        if (!_selectedPhotoIds.add(photo.id)) {
                          _selectedPhotoIds.remove(photo.id);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        PixoraPhotoThumbnail(
                          path: photo.thumbnailPath,
                          label: photo.displayName,
                          borderRadius: 14,
                        ),
                        if (selected)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: palette.primaryYellow,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 17,
                                color: AppColors.mainText,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              PixoraCalloutBanner(
                title:
                    '$selectedCount ${selectedCount == 1 ? 'photo' : 'photos'} selected',
                subtitle:
                    'These photos will move into a new, unnamed group.',
              ),
            ],
          ],
        ),
      ),
      bottomActions: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixoraActionButton(
            label: _splitting
                ? 'Moving…'
                : 'Move $selectedCount ${selectedCount == 1 ? 'photo' : 'photos'} to new group',
            onPressed: (!_splitting && canMove)
                ? () async {
                    setState(() => _splitting = true);
                    final previewPaths = photos
                        .where((p) => _selectedPhotoIds.contains(p.id))
                        .map((p) => p.thumbnailPath)
                        .take(3)
                        .toList();
                    final newPersonId = await ref
                        .read(peopleControllerProvider.notifier)
                        .splitPersonPhotos(
                          sourcePersonId: widget.personId,
                          photoIdsToMove: Set<String>.from(_selectedPhotoIds),
                        );
                    if (!context.mounted) return;
                    context.go(
                      '/people/split-complete',
                      extra: <String, dynamic>{
                        'newPersonId': newPersonId,
                        'sourceName': person.firstName,
                        'movedCount': selectedCount,
                        'previewPaths': previewPaths,
                      },
                    );
                  }
                : null,
          ),
          const SizedBox(height: 12),
          PixoraActionButton(
            label: 'Keep together',
            secondary: true,
            onPressed: () => context.pop(),
          ),
        ],
      ),
    );
  }
}
