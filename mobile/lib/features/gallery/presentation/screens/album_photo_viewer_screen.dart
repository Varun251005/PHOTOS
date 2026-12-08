import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/core/utils/date_formatter.dart';
import 'package:pixora/features/gallery/data/services/photo_deletion_service.dart';
import 'package:pixora/features/gallery/presentation/providers/gallery_providers.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/search/presentation/providers/search_providers.dart';
import 'package:pixora/shared/widgets/pixora_photo_media.dart';

/// Originating section for [AlbumPhotoViewerScreen] navigation & empty-state routing.
enum PhotoViewerSource {
  peopleAlbum,
  recentlyAdded,
  search,
}

/// Arguments passed to [AlbumPhotoViewerScreen] so swipe navigation stays
/// scoped strictly to the originating photo collection.
@immutable
class AlbumPhotoViewerArgs {
  const AlbumPhotoViewerArgs({
    required this.photos,
    required this.initialIndex,
    this.source = PhotoViewerSource.peopleAlbum,
    this.personId,
    this.albumTitle,
    this.searchParams,
    this.originalImageLoaderOverride,
  });

  final List<ImportedPhoto> photos;
  final int initialIndex;
  final PhotoViewerSource source;
  final String? personId;
  final String? albumTitle;
  final SearchFilterParams? searchParams;
  final Future<ImageProvider<Object>?> Function(ImportedPhoto photo)?
      originalImageLoaderOverride;
}

/// Immersive full-screen photo viewer with scoped horizontal swiping,
/// pinch-to-zoom, pan without gesture conflicts, zoom reset, favorite toggle,
/// and safe Pixora-only vs. device-original deletion.
class AlbumPhotoViewerScreen extends ConsumerStatefulWidget {
  const AlbumPhotoViewerScreen({
    super.key,
    required this.photos,
    required this.initialIndex,
    this.source = PhotoViewerSource.peopleAlbum,
    this.personId,
    this.albumTitle,
    this.searchParams,
    this.originalImageLoaderOverride,
  });

  final List<ImportedPhoto> photos;
  final int initialIndex;
  final PhotoViewerSource source;
  final String? personId;
  final String? albumTitle;
  final SearchFilterParams? searchParams;
  final Future<ImageProvider<Object>?> Function(ImportedPhoto photo)?
      originalImageLoaderOverride;

  @override
  ConsumerState<AlbumPhotoViewerScreen> createState() =>
      _AlbumPhotoViewerScreenState();
}

class _AlbumPhotoViewerScreenState
    extends ConsumerState<AlbumPhotoViewerScreen> {
  late List<ImportedPhoto> _photos;
  late PageController _pageController;
  late int _currentIndex;
  final Map<String, TransformationController> _zoomControllers = {};
  bool _isZoomed = false;
  bool _showChrome = true;
  bool _busyDeleting = false;

  @override
  void initState() {
    super.initState();
    _photos = List<ImportedPhoto>.from(widget.photos);
    _currentIndex = _photos.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, _photos.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in _zoomControllers.values) {
      c.dispose();
    }
    _zoomControllers.clear();
    super.dispose();
  }

  TransformationController _controllerFor(String photoId) {
    return _zoomControllers.putIfAbsent(photoId, TransformationController.new);
  }

  void _resetZoom() {
    for (final controller in _zoomControllers.values) {
      controller.value = Matrix4.identity();
    }
    if (_isZoomed) {
      setState(() => _isZoomed = false);
    }
  }

  void _updateZoomState(String photoId) {
    final controller = _controllerFor(photoId);
    final zoomed = controller.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _isZoomed) {
      setState(() => _isZoomed = zoomed);
    }
  }

  void _toggleDoubleTapZoom(String photoId) {
    final controller = _controllerFor(photoId);
    final currentlyZoomed = controller.value.getMaxScaleOnAxis() > 1.01;
    if (currentlyZoomed) {
      controller.value = Matrix4.identity();
      setState(() => _isZoomed = false);
    } else {
      controller.value = Matrix4.diagonal3Values(2.2, 2.2, 1.0);
      setState(() => _isZoomed = true);
    }
  }

  Future<void> _confirmAndRemoveFromPixora(ImportedPhoto photo) async {
    if (_busyDeleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove from Pixora?'),
        content: const Text(
          'This photo will be removed from Pixora and all People albums. The original photo stays safe in your phone gallery.',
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

    setState(() => _busyDeleting = true);
    try {
      final report = await ref
          .read(photoDeletionServiceProvider)
          .deleteFromPixoraOnly([photo]);
      if (!mounted) return;
      _handlePostDeletion(
        removedIds: report.pixoraRemovedIds,
        message: report.message,
      );
    } finally {
      if (mounted) {
        setState(() => _busyDeleting = false);
      }
    }
  }

  Future<void> _confirmAndDeleteOriginal(ImportedPhoto photo) async {
    if (_busyDeleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete original from device?'),
        content: const Text(
          'Warning: This permanently deletes the original gallery photo from your device and removes it from Pixora.',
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

    setState(() => _busyDeleting = true);
    try {
      final service = ref.read(photoDeletionServiceProvider);
      final report = await service.deleteOriginalFromDeviceAndPixora([photo]);
      if (!mounted) return;

      if (report.pixoraRemovedIds.contains(photo.id)) {
        _handlePostDeletion(
          removedIds: report.pixoraRemovedIds,
          message: report.message,
        );
        return;
      }

      if (report.hasMissingOriginals) {
        final removePixoraRecord = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Original already missing'),
            content: const Text(
              'The original photo could not be found on your device. Remove its Pixora entry too?',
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
        if (removePixoraRecord == true && mounted) {
          final cleanup = await service.deleteFromPixoraOnly([photo]);
          if (!mounted) return;
          _handlePostDeletion(
            removedIds: cleanup.pixoraRemovedIds,
            message: cleanup.message,
          );
          return;
        }
      }

      if (mounted && report.message.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(report.message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busyDeleting = false);
      }
    }
  }

  void _handlePostDeletion({
    required List<String> removedIds,
    required String message,
  }) {
    if (removedIds.isEmpty) return;
    final removedSet = removedIds.toSet();
    final remaining = _photos.where((p) => !removedSet.contains(p.id)).toList();

    for (final id in removedSet) {
      _zoomControllers.remove(id)?.dispose();
    }

    if (remaining.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        final canPop =
            GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();
        if (canPop) {
          context.pop();
        } else {
          setState(() {
            _photos = const [];
            _currentIndex = 0;
            _isZoomed = false;
          });
        }
      }
      return;
    }

    final nextIndex = _currentIndex.clamp(0, remaining.length - 1);
    setState(() {
      _photos = remaining;
      _currentIndex = nextIndex;
      _isZoomed = false;
    });
    _resetZoom();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(nextIndex);
      }
    });
    if (message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  void _closeViewer() {
    final canPop =
        GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();
    if (canPop) {
      context.pop();
      return;
    }
    switch (widget.source) {
      case PhotoViewerSource.recentlyAdded:
        context.go('/home');
      case PhotoViewerSource.search:
        context.go('/search');
      case PhotoViewerSource.peopleAlbum:
        if (widget.personId != null) {
          context.go('/people/album/${widget.personId}');
        } else {
          context.go('/people');
        }
    }
  }

  void _syncExternalCollection(List<ImportedPhoto> updated) {
    if (!mounted || _busyDeleting) return;
    final currentId =
        _photos.isNotEmpty && _currentIndex < _photos.length
            ? _photos[_currentIndex].id
            : null;
    final nextSet = updated.map((p) => p.id).toSet();
    final staleIds = _zoomControllers.keys
        .where((id) => !nextSet.contains(id))
        .toList();
    for (final id in staleIds) {
      _zoomControllers.remove(id)?.dispose();
    }
    if (updated.isEmpty) {
      setState(() {
        _photos = const [];
        _currentIndex = 0;
        _isZoomed = false;
      });
      return;
    }
    final preservedIdx = currentId != null
        ? updated.indexWhere((p) => p.id == currentId)
        : -1;
    final nextIndex = preservedIdx >= 0
        ? preservedIdx
        : _currentIndex.clamp(0, updated.length - 1);
    setState(() {
      _photos = List<ImportedPhoto>.from(updated);
      _currentIndex = nextIndex;
      if (preservedIdx < 0) _isZoomed = false;
    });
    if (preservedIdx < 0) _resetZoom();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(nextIndex);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.source == PhotoViewerSource.search &&
        widget.searchParams != null) {
      ref.listen<List<ImportedPhoto>>(
        filteredSearchPhotosProvider(widget.searchParams!),
        (previous, next) {
          if (previous != null) {
            _syncExternalCollection(next);
          }
        },
      );
    }

    if (_photos.isEmpty) {
      final emptyTitle = switch (widget.source) {
        PhotoViewerSource.recentlyAdded => 'No recently added photos remaining',
        PhotoViewerSource.search => 'No matching photos remaining',
        PhotoViewerSource.peopleAlbum => 'No photos remaining in this album',
      };
      final backLabel = switch (widget.source) {
        PhotoViewerSource.recentlyAdded => 'Back to Home',
        PhotoViewerSource.search => 'Back to search',
        PhotoViewerSource.peopleAlbum => 'Back to album',
      };
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.photo_library_outlined,
                    size: 48,
                    color: Colors.white60,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    emptyTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _closeViewer,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryYellow,
                      foregroundColor: AppColors.mainText,
                    ),
                    child: Text(backLabel),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final currentPhoto = _photos[_currentIndex];
    final favoriteIds = ref.watch(favoritePhotoIdsProvider).value ?? const {};
    final isFavorite = favoriteIds.contains(currentPhoto.id);
    final positionLabel = '${_currentIndex + 1} / ${_photos.length}';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: _photos.length,
              physics: _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              onPageChanged: (index) {
                _resetZoom();
                setState(() => _currentIndex = index);
              },
              itemBuilder: (context, index) {
                final photo = _photos[index];
                final zoomController = _controllerFor(photo.id);
                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => setState(() => _showChrome = !_showChrome),
                  onDoubleTap: () => _toggleDoubleTapZoom(photo.id),
                  child: InteractiveViewer(
                    transformationController: zoomController,
                    minScale: 1.0,
                    maxScale: 4.5,
                    panEnabled: _isZoomed,
                    scaleEnabled: true,
                    onInteractionEnd: (_) => _updateZoomState(photo.id),
                    child: SizedBox.expand(
                      child: PixoraResolvedPhotoImage(
                        key: ValueKey('viewer_img_${photo.id}'),
                        photo: photo,
                        preferOriginal: true,
                        allowThumbnailFallback:
                            widget.originalImageLoaderOverride == null,
                        fit: BoxFit.contain,
                        borderRadius: 0,
                        darkSurface: true,
                        originalLoaderOverride:
                            widget.originalImageLoaderOverride,
                      ),
                    ),
                  ),
                );
              },
            ),
            if (_showChrome)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.72),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Close viewer',
                            onPressed: _closeViewer,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  positionLabel,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (widget.albumTitle != null &&
                                    widget.albumTitle!.trim().isNotEmpty)
                                  Text(
                                    widget.albumTitle!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.78),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: isFavorite
                                ? 'Remove favorite'
                                : 'Add to favorites',
                            onPressed: () => ref
                                .read(favoritePhotoIdsProvider.notifier)
                                .toggle(currentPhoto.id),
                            icon: Icon(
                              isFavorite
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              color: isFavorite
                                  ? AppColors.primaryYellow
                                  : Colors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete photo',
                            onPressed: _busyDeleting
                                ? null
                                : () => _confirmAndRemoveFromPixora(
                                      currentPhoto,
                                    ),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: 'More actions',
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: Colors.white,
                            ),
                            onSelected: (action) {
                              if (action == 'details') {
                                context.push('/photo/${currentPhoto.id}');
                              } else if (action == 'remove_pixora') {
                                _confirmAndRemoveFromPixora(currentPhoto);
                              } else if (action == 'delete_device') {
                                _confirmAndDeleteOriginal(currentPhoto);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem<String>(
                                value: 'details',
                                child: Text('View photo details'),
                              ),
                              PopupMenuItem<String>(
                                value: 'remove_pixora',
                                child: Text('Remove from Pixora'),
                              ),
                              PopupMenuDivider(),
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
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_showChrome)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.72),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  currentPhoto.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DateFormatter.formatReadableDate(
                                    currentPhoto.capturedAt,
                                  ),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.76),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_photos.length > 1)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Previous photo',
                                  onPressed: _currentIndex > 0
                                      ? () => _pageController.previousPage(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            curve: Curves.easeOutCubic,
                                          )
                                      : null,
                                  icon: Icon(
                                    Icons.chevron_left_rounded,
                                    color: _currentIndex > 0
                                        ? Colors.white
                                        : Colors.white30,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Next photo',
                                  onPressed: _currentIndex < _photos.length - 1
                                      ? () => _pageController.nextPage(
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            curve: Curves.easeOutCubic,
                                          )
                                      : null,
                                  icon: Icon(
                                    Icons.chevron_right_rounded,
                                    color: _currentIndex < _photos.length - 1
                                        ? Colors.white
                                        : Colors.white30,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
