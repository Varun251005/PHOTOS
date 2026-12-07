import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/gallery/data/services/photo_deletion_service.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/gallery/presentation/screens/album_photo_viewer_screen.dart';
import 'package:pixora/features/people/domain/entities/person_cluster.dart';
import 'package:pixora/features/people/presentation/providers/people_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/shared/widgets/pixora_bottom_nav_shell.dart';
import 'package:pixora/shared/widgets/pixora_photo_media.dart';
import 'package:pixora/shared/widgets/pixora_ui.dart';

/// 17 / 38 / 41 · Redesigned Person album screen with top-aligned header,
/// profile summary, responsive Merge/Split/Edit actions, month-year grid,
/// full-screen album viewer launch, and multi-select safe photo deletion.
class PersonAlbumScreen extends ConsumerStatefulWidget {
  const PersonAlbumScreen({
    super.key,
    required this.personId,
    this.updatedStatus,
  });

  final String personId;
  final String? updatedStatus;

  @override
  ConsumerState<PersonAlbumScreen> createState() => _PersonAlbumScreenState();
}

class _PersonAlbumScreenState extends ConsumerState<PersonAlbumScreen> {
  bool _selecting = false;
  bool _deleting = false;
  final Set<String> _selectedIds = <String>{};

  void _enterSelectMode([String? initialPhotoId]) {
    setState(() {
      _selecting = true;
      if (initialPhotoId != null) {
        _selectedIds.add(initialPhotoId);
      }
    });
  }

  void _exitSelectMode() {
    setState(() {
      _selecting = false;
      _selectedIds.clear();
    });
  }

  void _toggleSelectPhoto(String photoId) {
    setState(() {
      if (!_selectedIds.add(photoId)) {
        _selectedIds.remove(photoId);
      }
    });
  }

  Future<void> _confirmRemoveFromPixora(List<ImportedPhoto> selected) async {
    if (_deleting || selected.isEmpty) return;
    final count = selected.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          count == 1
              ? 'Remove photo from Pixora?'
              : 'Remove $count photos from Pixora?',
        ),
        content: Text(
          count == 1
              ? 'This photo will be removed from Pixora and all People albums. The original photo stays safe in your phone gallery.'
              : 'These $count photos will be removed from Pixora and all People albums. The original photos stay safe in your phone gallery.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primaryYellow,
              foregroundColor: AppColors.mainText,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove from Pixora'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      final report = await ref
          .read(photoDeletionServiceProvider)
          .deleteFromPixoraOnly(selected);
      if (!mounted) return;
      _exitSelectMode();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(report.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  Future<void> _confirmDeleteOriginals(List<ImportedPhoto> selected) async {
    if (_deleting || selected.isEmpty) return;
    final count = selected.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          count == 1
              ? 'Delete original from device?'
              : 'Delete $count originals from device?',
        ),
        content: Text(
          count == 1
              ? 'Warning: This deletes the original gallery photo from your device and removes it from Pixora.'
              : 'Warning: This deletes $count original gallery photos from your device and removes them from Pixora.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorRed,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete original'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      final service = ref.read(photoDeletionServiceProvider);
      final report = await service.deleteOriginalFromDeviceAndPixora(selected);
      if (!mounted) return;

      if (report.hasMissingOriginals) {
        final removeMissingFromPixora = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Original already missing'),
            content: Text(
              report.missingOriginalCount == 1
                  ? '1 original file could not be found on your device. Remove it from Pixora too?'
                  : '${report.missingOriginalCount} original files could not be found on your device. Remove them from Pixora too?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Keep in Pixora'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Remove from Pixora'),
              ),
            ],
          ),
        );
        if (removeMissingFromPixora == true && mounted) {
          await service.deleteFromPixoraOnly(report.missingOriginalPhotos);
        }
      }

      if (!mounted) return;
      if (report.pixoraRemovedCount > 0 || report.hasMissingOriginals) {
        _exitSelectMode();
      }
      if (report.message.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(report.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final library = ref.watch(peopleControllerProvider).value;
    final person = library?.findById(widget.personId);

    if (person == null) {
      return PixoraBottomNavScaffold(
        activeTab: PixoraNavTab.people,
        body: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: PixoraTopBar(title: 'Person album'),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'This person group is no longer in your library.',
                    style: textTheme.bodyLarge?.copyWith(
                      color: palette.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final subtitleLine = switch (widget.updatedStatus) {
      'merged' => 'Memories merged cleanly together.',
      'renamed' => 'A new name for familiar memories.',
      _ => 'Confirmed memories on this device.',
    };
    final sections = groupPhotosByMonth(person.photos);
    final orderedPhotos = <ImportedPhoto>[
      for (final section in sections) ...section.value,
    ];
    final validSelected = _selectedIds
        .where((id) => orderedPhotos.any((p) => p.id == id))
        .toSet();
    final selectedPhotos =
        orderedPhotos.where((p) => validSelected.contains(p.id)).toList();

    return PixoraBottomNavScaffold(
      activeTab: PixoraNavTab.people,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_selecting)
                    _SelectionHeaderBar(
                      selectedCount: validSelected.length,
                      allSelected: orderedPhotos.isNotEmpty &&
                          validSelected.length == orderedPhotos.length,
                      onCancel: _exitSelectMode,
                      onToggleSelectAll: () {
                        setState(() {
                          if (validSelected.length == orderedPhotos.length) {
                            _selectedIds.clear();
                          } else {
                            _selectedIds
                              ..clear()
                              ..addAll(orderedPhotos.map((p) => p.id));
                          }
                        });
                      },
                    )
                  else
                    PixoraTopBar(
                      title: person.firstName,
                      fontSize: 24,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (orderedPhotos.isNotEmpty)
                            IconButton(
                              tooltip: 'Select photos',
                              onPressed: _enterSelectMode,
                              icon: Icon(
                                Icons.checklist_rounded,
                                color: palette.textPrimary,
                              ),
                            ),
                          PopupMenuButton<String>(
                            tooltip: 'Person actions',
                            icon: Icon(
                              Icons.more_vert_rounded,
                              color: palette.textPrimary,
                            ),
                            onSelected: (value) {
                              if (value == 'select') {
                                _enterSelectMode();
                              } else if (value == 'edit') {
                                context.push('/people/name/${person.id}');
                              } else if (value == 'merge') {
                                context.push(
                                  '/people/merge?preselect=${person.id}',
                                );
                              } else if (value == 'split') {
                                context.push('/people/split/${person.id}');
                              }
                            },
                            itemBuilder: (_) => [
                              if (orderedPhotos.isNotEmpty)
                                const PopupMenuItem<String>(
                                  value: 'select',
                                  child: Text('Select photos'),
                                ),
                              const PopupMenuItem<String>(
                                value: 'edit',
                                child: Text('Edit name'),
                              ),
                              const PopupMenuItem<String>(
                                value: 'merge',
                                child: Text('Merge'),
                              ),
                              const PopupMenuItem<String>(
                                value: 'split',
                                child: Text('Split'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  _PersonProfileCard(
                    person: person,
                    subtitleLine: subtitleLine,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _AlbumActionPill(
                          label: 'Merge',
                          onTap: () => context.push(
                            '/people/merge?preselect=${person.id}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _AlbumActionPill(
                          label: 'Split',
                          onTap: () => context.push('/people/split/${person.id}'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _AlbumActionPill(
                          label: 'Edit name',
                          onTap: () => context.push('/people/name/${person.id}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (sections.isEmpty)
                    const PixoraCalloutBanner(
                      title: 'No photos in this album yet',
                      subtitle:
                          'Confirmed photos for this person will appear here.',
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final crossAxisCount =
                            constraints.maxWidth >= 500 ? 4 : 3;
                        var runningOffset = 0;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var sIdx = 0;
                                sIdx < sections.length;
                                sIdx++) ...[
                              if (sIdx > 0) const SizedBox(height: 16),
                              Builder(
                                builder: (context) {
                                  final section = sections[sIdx];
                                  final baseOffset = runningOffset;
                                  runningOffset += section.value.length;

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              section.key,
                                              style: textTheme.titleLarge
                                                  ?.copyWith(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                color: palette.textPrimary,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${section.value.length}',
                                            style: textTheme.bodySmall?.copyWith(
                                              color: palette.textSecondary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      GridView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: section.value.length,
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: crossAxisCount,
                                          crossAxisSpacing: 8,
                                          mainAxisSpacing: 8,
                                          childAspectRatio: 1.0,
                                        ),
                                        itemBuilder: (context, idx) {
                                          final photo = section.value[idx];
                                          final flatIndex = baseOffset + idx;
                                          final isSelected = validSelected
                                              .contains(photo.id);

                                          return _AlbumPhotoGridTile(
                                            photo: photo,
                                            selecting: _selecting,
                                            selected: isSelected,
                                            onTap: () {
                                              if (_selecting) {
                                                _toggleSelectPhoto(photo.id);
                                              } else {
                                                context.push(
                                                  '/people/album/${person.id}/viewer',
                                                  extra: AlbumPhotoViewerArgs(
                                                    photos: orderedPhotos,
                                                    initialIndex: flatIndex,
                                                    personId: person.id,
                                                    albumTitle: person.label,
                                                  ),
                                                );
                                              }
                                            },
                                            onLongPress: () {
                                              if (!_selecting) {
                                                _enterSelectMode(photo.id);
                                              } else {
                                                _toggleSelectPhoto(photo.id);
                                              }
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          if (_selecting)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: palette.cardSurface,
                border: Border(
                  top: BorderSide(color: palette.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: (_deleting || selectedPhotos.isEmpty)
                          ? null
                          : () => _confirmRemoveFromPixora(selectedPhotos),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryYellow,
                        foregroundColor: AppColors.mainText,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                      label: Text(
                        selectedPhotos.isEmpty
                            ? 'Remove from Pixora'
                            : 'Remove (${selectedPhotos.length})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    enabled: !_deleting && selectedPhotos.isNotEmpty,
                    tooltip: 'More deletion options',
                    onSelected: (value) {
                      if (value == 'delete_device') {
                        _confirmDeleteOriginals(selectedPhotos);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem<String>(
                        value: 'delete_device',
                        child: Text(
                          'Delete original from device',
                          style: TextStyle(
                            color: AppColors.errorRed,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: palette.paleYellowSurface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        color: selectedPhotos.isEmpty
                            ? palette.textSecondary
                            : palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SelectionHeaderBar extends StatelessWidget {
  const _SelectionHeaderBar({
    required this.selectedCount,
    required this.allSelected,
    required this.onCancel,
    required this.onToggleSelectAll,
  });

  final int selectedCount;
  final bool allSelected;
  final VoidCallback onCancel;
  final VoidCallback onToggleSelectAll;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        IconButton(
          tooltip: 'Cancel selection',
          onPressed: onCancel,
          icon: Icon(Icons.close_rounded, color: palette.textPrimary),
        ),
        Expanded(
          child: Text(
            '$selectedCount selected',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ),
        TextButton(
          onPressed: onToggleSelectAll,
          child: Text(
            allSelected ? 'Clear' : 'Select all',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: palette.goldAccent,
            ),
          ),
        ),
      ],
    );
  }
}

class _PersonProfileCard extends StatelessWidget {
  const _PersonProfileCard({
    required this.person,
    required this.subtitleLine,
  });

  final PersonCluster person;
  final String subtitleLine;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final textTheme = Theme.of(context).textTheme;
    final countLabel =
        '${person.photoCount} ${person.photoCount == 1 ? 'photo' : 'photos'}  ·  ${person.dateRangeLabel}';

    return PixoraSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          PixoraAvatar(
            name: person.label,
            imagePath: person.representativeThumbnailPath,
            size: 72,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  person.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  countLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.goldAccent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumPhotoGridTile extends StatelessWidget {
  const _AlbumPhotoGridTile({
    required this.photo,
    required this.selecting,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final ImportedPhoto photo;
  final bool selecting;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;

    return GestureDetector(
      onLongPress: onLongPress,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: selected
                ? Border.all(color: palette.primaryYellow, width: 3)
                : null,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              PixoraResolvedPhotoImage(
                photo: photo,
                preferOriginal: false,
                decodeWidth: 512,
                borderRadius: selected ? 11 : 14,
              ),
              if (selecting)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: selected
                          ? palette.primaryYellow
                          : Colors.black.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white,
                        width: 1.5,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: AppColors.mainText,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumActionPill extends StatelessWidget {
  const _AlbumActionPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: palette.paleYellowSurface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
