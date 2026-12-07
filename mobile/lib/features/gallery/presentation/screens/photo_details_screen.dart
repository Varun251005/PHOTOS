import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/core/utils/date_formatter.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 20 · Photo details screen ("A moment to keep").
class PhotoDetailsScreen extends ConsumerWidget {
  const PhotoDetailsScreen({
    super.key,
    required this.photoId,
  });

  final String photoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final photos = ref.watch(importedPhotosProvider).value ?? const [];
    final favoriteIds = ref.watch(favoritePhotoIdsProvider).value ?? const {};
    final peopleAsync = ref.watch(photoPeopleProvider(photoId));

    ImportedPhoto? photo;
    for (final item in photos) {
      if (item.id == photoId) {
        photo = item;
        break;
      }
    }

    if (photo == null) {
      return PixoraSubpageScaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const PixoraTopBar(title: 'A moment to keep'),
              const Spacer(),
              Text(
                'Photo not found in your local library.',
                style: textTheme.titleMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      );
    }

    final currentPhoto = photo;
    final isFavorite = favoriteIds.contains(currentPhoto.id);
    final people = peopleAsync.value ?? const [];
    final sourceLabel = switch (currentPhoto.sourceType) {
      PhotoImportSourceType.photoLibrary => 'Camera roll',
      PhotoImportSourceType.filesAndFolders => 'Files & folders',
      PhotoImportSourceType.camera => 'Camera capture',
    };
    final dimensionsText = currentPhoto.width > 0 && currentPhoto.height > 0
        ? '${currentPhoto.width} × ${currentPhoto.height} · '
        : '';

    return PixoraSubpageScaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PixoraTopBar(
              title: 'A moment to keep',
              trailing: IconButton(
                tooltip: isFavorite ? 'Remove favorite' : 'Add to favorites',
                onPressed: () => ref
                    .read(favoritePhotoIdsProvider.notifier)
                    .toggle(currentPhoto.id),
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFavorite ? palette.primaryYellow : palette.goldAccent,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 330),
              child: SizedBox(
                width: double.infinity,
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: PixoraPhotoThumbnail(
                    path: currentPhoto.thumbnailPath,
                    label: currentPhoto.displayName,
                    borderRadius: 24,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              currentPhoto.displayName,
              style: textTheme.headlineMedium?.copyWith(
                fontSize: 22,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${DateFormatter.formatReadableDate(currentPhoto.capturedAt)} · ${_formatTime(currentPhoto.capturedAt)}',
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 13.5,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            if (people.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: people.map((person) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: InkWell(
                        onTap: () =>
                            context.push('/people/album/${person.id}'),
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
                          decoration: BoxDecoration(
                            color: palette.paleYellowSurface,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PixoraAvatar(
                                name: person.label,
                                imagePath: person.representativeThumbnailPath,
                                size: 32,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                person.firstName,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              )
            else
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.paleYellowSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'No faces assigned to this photo yet.',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const SizedBox(height: 14),
            PixoraSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sourceLabel,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${dimensionsText}Stored locally on this device',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomActions: PixoraActionButton(
        label: 'Correct people in this photo',
        secondary: true,
        onPressed: () => context.push(
          '/people/correct',
          extra: <String, String?>{'photoId': currentPhoto.id},
        ),
      ),
    );
  }

  static String _formatTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }
}
