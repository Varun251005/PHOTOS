import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_colors.dart';
import 'package:pixora/features/photo_import/domain/entities/photo_asset.dart';

/// Square rounded photo grid tile with lazy thumbnail loading and animated
/// yellow circular selection checkmark.
class PhotoGridItem extends StatefulWidget {
  const PhotoGridItem({
    super.key,
    required this.asset,
    required this.thumbnailFuture,
    required this.isSelected,
    required this.onTap,
    this.isAlreadyImported = false,
  });

  final PhotoAsset asset;
  final Future<Uint8List?> thumbnailFuture;
  final bool isSelected;
  final bool isAlreadyImported;
  final VoidCallback onTap;

  @override
  State<PhotoGridItem> createState() => _PhotoGridItemState();
}

class _PhotoGridItemState extends State<PhotoGridItem> {
  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.asset.title,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: disableAnimations ? 0 : 160),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: widget.isSelected
                ? Border.all(color: AppColors.primaryYellow, width: 2.2)
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: AppColors.progressTrack.withValues(alpha: 0.5),
              ),
              _ThumbnailImage(
                thumbnailFuture: widget.thumbnailFuture,
                inlineBytes: widget.asset.inlinePreviewBytes,
              ),
              if (widget.isSelected)
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.primaryYellow.withValues(alpha: 0.14),
                  ),
                ),
              if (widget.isAlreadyImported)
                Positioned(
                  left: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.mainText.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Saved',
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 6,
                right: 6,
                child: AnimatedScale(
                  scale: widget.isSelected ? 1.0 : 0.0,
                  duration: Duration(
                    milliseconds: disableAnimations ? 0 : 180,
                  ),
                  curve: Curves.easeOutBack,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryYellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: AppColors.mainText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThumbnailImage extends StatelessWidget {
  const _ThumbnailImage({
    required this.thumbnailFuture,
    this.inlineBytes,
  });

  final Future<Uint8List?> thumbnailFuture;
  final Uint8List? inlineBytes;

  @override
  Widget build(BuildContext context) {
    if (inlineBytes != null && inlineBytes!.isNotEmpty) {
      return Image.memory(
        inlineBytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const _PlaceholderTile(),
      );
    }

    return FutureBuilder<Uint8List?>(
      future: thumbnailFuture,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null && bytes.isNotEmpty) {
          return Image.memory(
            bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => const _PlaceholderTile(),
          );
        }
        return const _PlaceholderTile();
      },
    );
  }
}

class _PlaceholderTile extends StatelessWidget {
  const _PlaceholderTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.paleYellow.withValues(alpha: 0.55),
      child: const Center(
        child: Icon(
          Icons.photo_outlined,
          size: 24,
          color: AppColors.secondaryText,
        ),
      ),
    );
  }
}
