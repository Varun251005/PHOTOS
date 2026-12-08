import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/gallery/presentation/screens/library_state_screens.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/routing/app_router.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 15 · Full Gallery screen with filter pills, month sections, and multi-select.
class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  GalleryFilter _filter = GalleryFilter.all;
  bool _selecting = false;
  final Set<String> _selectedIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final photosAsync = ref.watch(importedPhotosProvider);
    final favoriteIds = ref.watch(favoritePhotoIdsProvider).value ?? const {};

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.photos,
      body: photosAsync.when(
        loading: () => const LoadingLibraryView(showBack: true),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not open gallery: $err'),
          ),
        ),
        data: (allPhotos) {
          if (allPhotos.isEmpty) {
            return const EmptyLibraryView(showBack: true);
          }

          final filtered = switch (_filter) {
            GalleryFilter.all => allPhotos,
            GalleryFilter.favorites =>
              allPhotos.where((p) => favoriteIds.contains(p.id)).toList(),
            GalleryFilter.albums => allPhotos,
          };

          final total = allPhotos.length;
          final memoryWord = total == 1 ? 'memory' : 'memories';

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PixoraTopBar(title: 'Your photos'),
                const SizedBox(height: 6),
                Text(
                  '$total $memoryWord, beautifully together.',
                  style: textTheme.bodyLarge?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    PixoraPill(
                      label: 'All photos',
                      selected: _filter == GalleryFilter.all,
                      onTap: () => setState(() {
                        _filter = GalleryFilter.all;
                        _selecting = false;
                        _selectedIds.clear();
                      }),
                    ),
                    PixoraPill(
                      label: 'Favorites',
                      selected: _filter == GalleryFilter.favorites,
                      onTap: () => setState(() {
                        _filter = GalleryFilter.favorites;
                        _selecting = false;
                        _selectedIds.clear();
                      }),
                    ),
                    PixoraPill(
                      label: 'Albums',
                      selected: _filter == GalleryFilter.albums,
                      onTap: () => setState(() {
                        _filter = GalleryFilter.albums;
                        _selecting = false;
                        _selectedIds.clear();
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                if (_filter == GalleryFilter.favorites && filtered.isEmpty)
                  PixoraCalloutBanner(
                    title: 'No favorite memories yet',
                    subtitle:
                        'Open any photo and tap the heart to keep your favorites close.',
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            setState(() => _filter = GalleryFilter.all),
                        child: Text(
                          'Browse all photos',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: palette.goldAccent,
                          ),
                        ),
                      ),
                    ),
                  )
                else if (_filter == GalleryFilter.albums)
                  _AlbumsView(
                    photos: allPhotos,
                    onSelectSource: (_) =>
                        setState(() => _filter = GalleryFilter.all),
                  )
                else
                  _MonthSectionsGrid(
                    photos: filtered,
                    favoriteIds: favoriteIds,
                    selecting: _selecting,
                    selectedIds: _selectedIds,
                    onToggleSelecting: () => setState(() {
                      _selecting = !_selecting;
                      _selectedIds.clear();
                    }),
                    onTapPhoto: (photo) {
                      if (_selecting) {
                        setState(() {
                          if (!_selectedIds.add(photo.id)) {
                            _selectedIds.remove(photo.id);
                          }
                        });
                      } else {
                        context.push('/photo/${photo.id}');
                      }
                    },
                    onFavoriteSelected: () async {
                      final notifier =
                          ref.read(favoritePhotoIdsProvider.notifier);
                      for (final id in _selectedIds) {
                        if (!favoriteIds.contains(id)) {
                          await notifier.toggle(id);
                        }
                      }
                      if (!mounted) return;
                      setState(() {
                        _selecting = false;
                        _selectedIds.clear();
                      });
                    },
                    onFindFacesSelected: () {
                      final selected = Set<String>.from(_selectedIds);
                      setState(() {
                        _selecting = false;
                        _selectedIds.clear();
                      });
                      context.push(AppRoutes.aiProcessing, extra: selected);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MonthSectionsGrid extends StatelessWidget {
  const _MonthSectionsGrid({
    required this.photos,
    required this.favoriteIds,
    required this.selecting,
    required this.selectedIds,
    required this.onToggleSelecting,
    required this.onTapPhoto,
    required this.onFavoriteSelected,
    required this.onFindFacesSelected,
  });

  final List<ImportedPhoto> photos;
  final Set<String> favoriteIds;
  final bool selecting;
  final Set<String> selectedIds;
  final VoidCallback onToggleSelecting;
  final ValueChanged<ImportedPhoto> onTapPhoto;
  final VoidCallback onFavoriteSelected;
  final VoidCallback onFindFacesSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final sections = groupPhotosByMonth(photos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var sIdx = 0; sIdx < sections.length; sIdx++) ...[
          if (sIdx > 0) const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  sections[sIdx].key,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    color: palette.textPrimary,
                  ),
                ),
                if (sIdx == 0)
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (selecting && selectedIds.isNotEmpty) ...[
                        TextButton(
                          onPressed: onFindFacesSelected,
                          child: Text(
                            'Find faces (${selectedIds.length})',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: palette.goldAccent,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: onFavoriteSelected,
                          child: Text(
                            'Favorite (${selectedIds.length})',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: palette.goldAccent,
                            ),
                          ),
                        ),
                      ],
                      TextButton(
                        onPressed: onToggleSelecting,
                        child: Text(
                          selecting ? 'Done' : 'Select',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sections[sIdx].value.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (context, idx) {
              final photo = sections[sIdx].value[idx];
              final isSelected = selectedIds.contains(photo.id);
              final isFav = favoriteIds.contains(photo.id);

              return InkWell(
                onTap: () => onTapPhoto(photo),
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PixoraPhotoThumbnail(
                      path: photo.thumbnailPath,
                      label: photo.displayName,
                      borderRadius: 14,
                    ),
                    if (selecting)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? palette.primaryYellow
                                : palette.cardSurface.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSelected
                                  ? palette.primaryYellow
                                  : palette.textSecondary,
                              width: 1.6,
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: AppColors.mainText,
                                )
                              : null,
                        ),
                      )
                    else if (isFav)
                      Positioned(
                        bottom: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: palette.cardSurface.withValues(alpha: 0.88),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.favorite_rounded,
                            size: 13,
                            color: palette.goldAccent,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _AlbumsView extends StatelessWidget {
  const _AlbumsView({
    required this.photos,
    required this.onSelectSource,
  });

  final List<ImportedPhoto> photos;
  final ValueChanged<PhotoImportSourceType> onSelectSource;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    final groups = <PhotoImportSourceType, List<ImportedPhoto>>{};
    for (final photo in photos) {
      groups.putIfAbsent(photo.sourceType, () => <ImportedPhoto>[]).add(photo);
    }

    return Column(
      children: groups.entries.map((entry) {
        final label = switch (entry.key) {
          PhotoImportSourceType.photoLibrary => 'Camera roll imports',
          PhotoImportSourceType.filesAndFolders => 'Files & folders',
          PhotoImportSourceType.camera => 'Camera captures',
        };
        final count = entry.value.length;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PixoraSurfaceCard(
            onTap: () => onSelectSource(entry.key),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  height: 58,
                  child: PixoraPhotoThumbnail(
                    path: entry.value.first.thumbnailPath,
                    label: label,
                    borderRadius: 14,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$count ${count == 1 ? 'photo' : 'photos'} · Stored on device',
                        style: textTheme.bodySmall?.copyWith(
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
      }).toList(),
    );
  }
}
