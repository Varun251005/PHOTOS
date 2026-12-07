import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';

/// Displays an [ImportedPhoto] using original-derived high-resolution imagery
/// when available (local file or `photo_manager` asset), with safe fallback
/// to the app-private thumbnail when [allowThumbnailFallback] is enabled.
class PixoraResolvedPhotoImage extends ConsumerStatefulWidget {
  const PixoraResolvedPhotoImage({
    super.key,
    required this.photo,
    this.preferOriginal = false,
    this.allowThumbnailFallback = true,
    this.decodeWidth = 512,
    this.fit = BoxFit.cover,
    this.borderRadius = 14,
    this.darkSurface = false,
    this.originalLoaderOverride,
    this.errorTitle = 'Original image unavailable',
    this.onUseFallbackPreview,
  });

  final ImportedPhoto photo;
  final bool preferOriginal;
  final bool allowThumbnailFallback;
  final int decodeWidth;
  final BoxFit fit;
  final double borderRadius;
  final bool darkSurface;
  final Future<ImageProvider<Object>?> Function(ImportedPhoto photo)?
      originalLoaderOverride;
  final String errorTitle;
  final VoidCallback? onUseFallbackPreview;

  @override
  ConsumerState<PixoraResolvedPhotoImage> createState() =>
      _PixoraResolvedPhotoImageState();
}

class _PixoraResolvedPhotoImageState
    extends ConsumerState<PixoraResolvedPhotoImage> {
  ImageProvider<Object>? _provider;
  bool _loading = true;
  bool _failed = false;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _resolveImage();
  }

  @override
  void didUpdateWidget(covariant PixoraResolvedPhotoImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo.id != widget.photo.id ||
        oldWidget.photo.sourceReference != widget.photo.sourceReference ||
        oldWidget.photo.thumbnailPath != widget.photo.thumbnailPath ||
        oldWidget.preferOriginal != widget.preferOriginal ||
        oldWidget.allowThumbnailFallback != widget.allowThumbnailFallback ||
        oldWidget.originalLoaderOverride != widget.originalLoaderOverride) {
      _resolveImage();
    }
  }

  Future<void> _resolveImage() async {
    final token = ++_loadToken;

    // For fast grid tiles, immediately prime from local file or cached thumb.
    if (!widget.preferOriginal) {
      final directRef = _directLocalFileProvider(
        widget.photo,
        decodeWidth: widget.decodeWidth,
      );
      if (directRef != null) {
        if (!mounted || token != _loadToken) return;
        setState(() {
          _provider = directRef;
          _loading = false;
          _failed = false;
        });
        return;
      }

      if (widget.photo.sourceType == PhotoImportSourceType.photoLibrary) {
        final thumbFallback = resolveLocalImageProvider(widget.photo.thumbnailPath);
        setState(() {
          _provider = thumbFallback;
          _loading = thumbFallback == null;
          _failed = false;
        });
        try {
          final bytes = await ref
              .read(photoImportRepositoryProvider)
              .loadLibraryThumbnailBytes(
                widget.photo.sourceAssetId,
                size: widget.decodeWidth,
              );
          if (!mounted || token != _loadToken) return;
          if (bytes != null && bytes.isNotEmpty) {
            setState(() {
              _provider = MemoryImage(bytes);
              _loading = false;
              _failed = false;
            });
            return;
          }
        } catch (_) {}
        if (!mounted || token != _loadToken) return;
        setState(() {
          _loading = false;
          _failed = _provider == null;
        });
        return;
      }

      final fallback = resolveLocalImageProvider(widget.photo.thumbnailPath);
      if (!mounted || token != _loadToken) return;
      setState(() {
        _provider = fallback;
        _loading = false;
        _failed = fallback == null;
      });
      return;
    }

    // Full-screen original mode: resolve full-resolution image first.
    setState(() {
      _provider = null;
      _loading = true;
      _failed = false;
    });

    try {
      if (widget.originalLoaderOverride != null) {
        final overridden = await widget.originalLoaderOverride!(widget.photo);
        if (!mounted || token != _loadToken) return;
        if (overridden != null) {
          setState(() {
            _provider = overridden;
            _loading = false;
            _failed = false;
          });
          return;
        }
      } else {
        final direct = _directLocalFileProvider(widget.photo);
        if (direct != null) {
          if (!mounted || token != _loadToken) return;
          setState(() {
            _provider = direct;
            _loading = false;
            _failed = false;
          });
          return;
        }

        final repo = ref.read(photoImportRepositoryProvider);
        final origPath = await repo.loadOriginalFilePath(widget.photo);
        if (!mounted || token != _loadToken) return;
        if (origPath != null) {
          final provider = resolveLocalImageProvider(origPath);
          if (provider != null) {
            setState(() {
              _provider = provider;
              _loading = false;
              _failed = false;
            });
            return;
          }
        }

        final origBytes = await repo.loadOriginalBytes(widget.photo);
        if (!mounted || token != _loadToken) return;
        if (origBytes != null && origBytes.isNotEmpty) {
          setState(() {
            _provider = MemoryImage(origBytes);
            _loading = false;
            _failed = false;
          });
          return;
        }
      }
    } catch (_) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
      return;
    }

    if (!mounted || token != _loadToken) return;
    if (widget.allowThumbnailFallback) {
      final fallback = resolveLocalImageProvider(widget.photo.thumbnailPath);
      if (fallback != null) {
        setState(() {
          _provider = fallback;
          _loading = false;
          _failed = false;
        });
        return;
      }
    }

    setState(() {
      _provider = null;
      _loading = false;
      _failed = true;
    });
  }

  ImageProvider<Object>? _directLocalFileProvider(
    ImportedPhoto photo, {
    int? decodeWidth,
  }) {
    final refPath = photo.sourceReference;
    if (refPath == null || refPath.isEmpty) return null;
    if (photo.sourceType == PhotoImportSourceType.photoLibrary &&
        !refPath.startsWith('/') &&
        !refPath.startsWith('assets/') &&
        !refPath.startsWith('data:image/')) {
      return null;
    }
    final base = resolveLocalImageProvider(refPath);
    if (base == null) return null;
    if (decodeWidth != null && decodeWidth > 0 && base is FileImage) {
      return ResizeImage(base, width: decodeWidth);
    }
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;

    Widget content;
    if (_loading) {
      content = Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: widget.darkSurface ? Colors.white70 : palette.goldAccent,
          ),
        ),
      );
    } else if (_failed || _provider == null) {
      content = _PhotoErrorState(
        title: widget.errorTitle,
        label: widget.photo.displayName,
        darkSurface: widget.darkSurface,
      );
    } else {
      content = Image(
        image: _provider!,
        fit: widget.fit,
        gaplessPlayback: true,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) {
            return child;
          }
          return Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: widget.darkSurface ? Colors.white70 : palette.goldAccent,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _PhotoErrorState(
          title: widget.errorTitle,
          label: widget.photo.displayName,
          darkSurface: widget.darkSurface,
        ),
      );
    }

    if (widget.borderRadius <= 0) {
      return ColoredBox(
        color: widget.darkSurface ? Colors.black : palette.skeletonBase,
        child: content,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: widget.darkSurface ? Colors.black : palette.skeletonBase,
        ),
        child: content,
      ),
    );
  }
}

class _PhotoErrorState extends StatelessWidget {
  const _PhotoErrorState({
    required this.title,
    required this.label,
    required this.darkSurface,
  });

  final String title;
  final String label;
  final bool darkSurface;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final fg = darkSurface ? Colors.white70 : palette.textSecondary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: darkSurface ? 44 : 26,
              color: darkSurface ? Colors.white60 : palette.goldAccent,
            ),
            const SizedBox(height: 8),
            Text(
              darkSurface ? title : label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders an accurate padded crop around a detected face bounding box when
/// coordinates and photo dimensions are available, falling back gracefully to
/// [PixoraPhotoThumbnail].
class PixoraFaceCropThumbnail extends StatefulWidget {
  const PixoraFaceCropThumbnail({
    super.key,
    required this.thumbnailPath,
    this.originalPath,
    this.label,
    this.photoWidth = 0,
    this.photoHeight = 0,
    this.bboxLeft,
    this.bboxTop,
    this.bboxRight,
    this.bboxBottom,
    this.borderRadius = 20,
    this.cropPaddingRatio = 0.40,
  });

  final String? thumbnailPath;
  final String? originalPath;
  final String? label;
  final int photoWidth;
  final int photoHeight;
  final double? bboxLeft;
  final double? bboxTop;
  final double? bboxRight;
  final double? bboxBottom;
  final double borderRadius;
  final double cropPaddingRatio;

  @override
  State<PixoraFaceCropThumbnail> createState() => _PixoraFaceCropThumbnailState();
}

class _PixoraFaceCropThumbnailState extends State<PixoraFaceCropThumbnail> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? _decodedImage;

  bool get _hasValidCropBox =>
      widget.bboxLeft != null &&
      widget.bboxTop != null &&
      widget.bboxRight != null &&
      widget.bboxBottom != null &&
      widget.bboxRight! > widget.bboxLeft! &&
      widget.bboxBottom! > widget.bboxTop! &&
      widget.photoWidth > 0 &&
      widget.photoHeight > 0;

  @override
  void initState() {
    super.initState();
    _subscribeImage();
  }

  @override
  void didUpdateWidget(covariant PixoraFaceCropThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.thumbnailPath != widget.thumbnailPath ||
        oldWidget.originalPath != widget.originalPath ||
        oldWidget.bboxLeft != widget.bboxLeft ||
        oldWidget.bboxTop != widget.bboxTop ||
        oldWidget.bboxRight != widget.bboxRight ||
        oldWidget.bboxBottom != widget.bboxBottom) {
      _subscribeImage();
    }
  }

  @override
  void dispose() {
    _unsubscribe();
    super.dispose();
  }

  void _unsubscribe() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  void _subscribeImage() {
    _unsubscribe();
    _decodedImage = null;

    if (!_hasValidCropBox) return;
    final provider = resolveLocalImageProvider(widget.originalPath) ??
        resolveLocalImageProvider(widget.thumbnailPath);
    if (provider == null) return;

    final stream = provider.resolve(const ImageConfiguration());
    final listener = ImageStreamListener(
      (info, _) {
        if (!mounted) return;
        setState(() => _decodedImage = info.image);
      },
      onError: (_, _) {
        if (!mounted) return;
        setState(() => _decodedImage = null);
      },
    );
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  @override
  Widget build(BuildContext context) {
    final fallbackPath = widget.thumbnailPath ?? widget.originalPath;
    if (_decodedImage == null || !_hasValidCropBox) {
      return PixoraPhotoThumbnail(
        path: fallbackPath,
        label: widget.label,
        borderRadius: widget.borderRadius,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: CustomPaint(
        painter: _FaceCropPainter(
          image: _decodedImage!,
          nx1: (widget.bboxLeft! / widget.photoWidth).clamp(0.0, 1.0),
          ny1: (widget.bboxTop! / widget.photoHeight).clamp(0.0, 1.0),
          nx2: (widget.bboxRight! / widget.photoWidth).clamp(0.0, 1.0),
          ny2: (widget.bboxBottom! / widget.photoHeight).clamp(0.0, 1.0),
          paddingRatio: widget.cropPaddingRatio,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _FaceCropPainter extends CustomPainter {
  const _FaceCropPainter({
    required this.image,
    required this.nx1,
    required this.ny1,
    required this.nx2,
    required this.ny2,
    required this.paddingRatio,
  });

  final ui.Image image;
  final double nx1;
  final double ny1;
  final double nx2;
  final double ny2;
  final double paddingRatio;

  @override
  void paint(Canvas canvas, Size size) {
    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();
    if (imgW <= 0 || imgH <= 0 || size.isEmpty) return;

    final boxL = nx1 * imgW;
    final boxT = ny1 * imgH;
    final boxR = nx2 * imgW;
    final boxB = ny2 * imgH;
    final boxW = math.max(1.0, boxR - boxL);
    final boxH = math.max(1.0, boxB - boxT);
    final side = math.max(boxW, boxH) * (1.0 + paddingRatio * 2.0);
    final cx = (boxL + boxR) / 2.0;
    final cy = (boxT + boxB) / 2.0;

    final clampedSide = math.min(side, math.min(imgW, imgH));
    final half = clampedSide / 2.0;
    final left = (cx - half).clamp(0.0, math.max(0.0, imgW - clampedSide));
    final top = (cy - half).clamp(0.0, math.max(0.0, imgH - clampedSide));
    final srcRect = Rect.fromLTWH(left, top, clampedSide, clampedSide);

    final dstRect = Offset.zero & size;
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(covariant _FaceCropPainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.nx1 != nx1 ||
      oldDelegate.ny1 != ny1 ||
      oldDelegate.nx2 != nx2 ||
      oldDelegate.ny2 != ny2;
}
