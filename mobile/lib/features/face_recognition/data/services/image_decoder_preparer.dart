import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pixora/features/face_recognition/domain/entities/face_recognition_models.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';

typedef PhotoEncodedBytesLoader = Future<Uint8List> Function(
  ImportedPhoto photo, {
  Uint8List? inlineBytes,
});

typedef PhotoRgbaPreparer = Future<AiPreparedImage> Function(
  Uint8List encodedBytes, {
  required int maxDimension,
  int? knownWidth,
  int? knownHeight,
});

/// Reads original photo bytes read-only from the local filesystem, thumbnail,
/// or provided in-memory bytes without mutating or copying original user files.
Future<Uint8List> defaultLoadEncodedPhotoBytes(
  ImportedPhoto photo, {
  Uint8List? inlineBytes,
}) async {
  if (inlineBytes != null && inlineBytes.isNotEmpty) {
    return inlineBytes;
  }
  final srcRef = photo.sourceReference;
  if (srcRef != null && srcRef.isNotEmpty) {
    final file = File(srcRef);
    if (await file.exists()) {
      return await file.readAsBytes();
    }
  }
  final thumbPath = photo.thumbnailPath;
  if (thumbPath != null && thumbPath.isNotEmpty) {
    final thumbFile = File(thumbPath);
    if (await thumbFile.exists()) {
      return await thumbFile.readAsBytes();
    }
  }
  throw FileSystemException(
    'No readable local image bytes available for photo ${photo.id}.',
    srcRef ?? thumbPath ?? '',
  );
}

/// Decodes PNG/JPEG bytes on Flutter's root codec boundary with native
/// downsampling when dimensions exceed [maxDimension].
Future<AiPreparedImage> defaultPrepareEncodedImage(
  Uint8List encodedBytes, {
  required int maxDimension,
  int? knownWidth,
  int? knownHeight,
}) async {
  final probed = probeImageDimensions(encodedBytes);
  final origW = probed?.width ?? (knownWidth != null && knownWidth > 0 ? knownWidth : null);
  final origH =
      probed?.height ?? (knownHeight != null && knownHeight > 0 ? knownHeight : null);

  int? targetWidth;
  int? targetHeight;
  if (origW != null && origH != null && math.max(origW, origH) > maxDimension) {
    final scale = maxDimension / math.max(origW, origH);
    targetWidth = math.max(1, (origW * scale).round());
    targetHeight = math.max(1, (origH * scale).round());
  }

  final codec = await ui.instantiateImageCodec(
    encodedBytes,
    targetWidth: targetWidth,
    targetHeight: targetHeight,
  );
  ui.FrameInfo? frame;
  ui.Image? image;
  try {
    frame = await codec.getNextFrame();
    image = frame.image;
    final byteData =
        await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (byteData == null) {
      throw StateError('Failed to decode RGBA bytes from image.');
    }
    return AiPreparedImage(
      rgba: byteData.buffer.asUint8List(),
      width: image.width,
      height: image.height,
      originalWidth: origW ?? image.width,
      originalHeight: origH ?? image.height,
    );
  } finally {
    image?.dispose();
    codec.dispose();
  }
}

/// Lightweight PNG/JPEG header parser to inspect natural dimensions before
/// allocating full-resolution decoded bitmaps.
({int width, int height})? probeImageDimensions(Uint8List bytes) {
  if (bytes.lengthInBytes < 24) return null;

  // PNG signature: 89 50 4E 47 0D 0A 1A 0A, IHDR width/height at offsets 16 & 20
  if (bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    final bd = ByteData.sublistView(bytes);
    final w = bd.getUint32(16, Endian.big);
    final h = bd.getUint32(20, Endian.big);
    if (w > 0 && h > 0) return (width: w, height: h);
  }

  // JPEG signature: FF D8
  if (bytes[0] == 0xFF && bytes[1] == 0xD8) {
    var offset = 2;
    while (offset + 9 < bytes.lengthInBytes) {
      if (bytes[offset] != 0xFF) break;
      final marker = bytes[offset + 1];
      offset += 2;
      if (marker == 0xD8 || marker == 0xD9) continue;
      if (offset + 2 > bytes.lengthInBytes) break;
      final segmentLen = (bytes[offset] << 8) | bytes[offset + 1];
      if (segmentLen < 2 || offset + segmentLen > bytes.lengthInBytes) break;

      final isSof = (marker >= 0xC0 && marker <= 0xC3) ||
          (marker >= 0xC5 && marker <= 0xC7) ||
          (marker >= 0xC9 && marker <= 0xCB) ||
          (marker >= 0xCD && marker <= 0xCF);
      if (isSof && segmentLen >= 7) {
        final h = (bytes[offset + 3] << 8) | bytes[offset + 4];
        final w = (bytes[offset + 5] << 8) | bytes[offset + 6];
        if (w > 0 && h > 0) return (width: w, height: h);
        break;
      }
      offset += segmentLen;
    }
  }
  return null;
}
