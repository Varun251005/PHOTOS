import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/shared/widgets/pixora_local_image_stub.dart'
    if (dart.library.io) 'package:pixora/shared/widgets/pixora_local_image_io.dart'
    as platform;

/// Resolves an [ImageProvider] for an app-private thumbnail path, asset path,
/// or data URI safely across Web and native platforms.
ImageProvider<Object>? resolveLocalImageProvider(String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('assets/')) {
    return AssetImage(path);
  }
  if (path.startsWith('data:image/')) {
    final comma = path.indexOf(',');
    if (comma != -1) {
      try {
        final bytes = base64Decode(path.substring(comma + 1));
        return MemoryImage(Uint8List.fromList(bytes));
      } catch (_) {
        return null;
      }
    }
  }
  return platform.fileImageProviderFromPath(path);
}

Future<int> measureLocalDirectoryBytes(String path) =>
    platform.computeDirectoryBytes(path);

/// Rounded photo thumbnail widget that displays local photo thumbnails cleanly
/// and falls back to a warm Pixora tile when no preview path exists yet.
class PixoraPhotoThumbnail extends StatelessWidget {
  const PixoraPhotoThumbnail({
    super.key,
    required this.path,
    this.fallbackBytes,
    this.label,
    this.borderRadius = 14,
    this.fit = BoxFit.cover,
  });

  final String? path;
  final Uint8List? fallbackBytes;
  final String? label;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    final provider = fallbackBytes != null && fallbackBytes!.isNotEmpty
        ? MemoryImage(fallbackBytes!)
        : resolveLocalImageProvider(path);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.skeletonBase,
        ),
        child: provider != null
            ? Image(
                image: provider,
                fit: fit,
                errorBuilder: (_, _, _) => _Placeholder(label: label),
              )
            : _Placeholder(label: label),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final palette = context.pixoraColors;
    return Container(
      color: palette.skeletonBase,
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact =
              constraints.maxHeight < 68 || constraints.maxWidth < 68;
          if (isCompact) {
            final iconSize =
                (constraints.maxHeight * 0.48).clamp(14.0, 24.0).toDouble();
            return Center(
              child: Icon(
                Icons.photo_outlined,
                color: palette.goldAccent.withValues(alpha: 0.72),
                size: iconSize,
              ),
            );
          }

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.photo_outlined,
                color: palette.goldAccent.withValues(alpha: 0.72),
                size: 26,
              ),
              if (label != null && label!.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: palette.textSecondary,
                      ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
