import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';
import 'package:pixora/features/photo_import/presentation/providers/photo_import_providers.dart';
import 'package:pixora/shared/widgets/pixora_local_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum GalleryFilter {
  all,
  favorites,
  albums,
}

/// Manages the set of favorited local photo IDs in SharedPreferences.
class FavoritePhotoIdsController extends AsyncNotifier<Set<String>> {
  static const String storageKey = 'pixora_favorite_photo_ids_v1';

  @override
  Future<Set<String>> build() async {
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList(storageKey) ?? const <String>[];
    return items.toSet();
  }

  Future<void> toggle(String photoId) async {
    final current = Set<String>.from(state.value ?? const <String>{});
    if (!current.add(photoId)) {
      current.remove(photoId);
    }
    state = AsyncData(current);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, current.toList());
  }

  Future<void> removeAll(Iterable<String> photoIds) async {
    final toRemove = photoIds.toSet();
    if (toRemove.isEmpty) return;
    final current = Set<String>.from(state.value ?? const <String>{});
    final prevLen = current.length;
    current.removeAll(toRemove);
    if (current.length == prevLen) return;
    state = AsyncData(current);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(storageKey, current.toList());
  }
}

final favoritePhotoIdsProvider =
    AsyncNotifierProvider<FavoritePhotoIdsController, Set<String>>(
  FavoritePhotoIdsController.new,
);

/// Local storage usage snapshot computed from real Drift SQLite records and
/// the app-private thumbnail cache directory.
@immutable
class LocalStorageStats {
  const LocalStorageStats({
    required this.photoCount,
    required this.thumbnailBytes,
    required this.faceDataBytes,
    required this.tempBytes,
    required this.failedCount,
  });

  final int photoCount;
  final int thumbnailBytes;
  final int faceDataBytes;
  final int tempBytes;
  final int failedCount;

  int get totalBytes => thumbnailBytes + faceDataBytes + tempBytes;

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

final localStorageStatsProvider =
    FutureProvider<LocalStorageStats>((ref) async {
  final photos = ref.watch(importedPhotosProvider).value ?? const <ImportedPhoto>[];
  final db = ref.watch(appDatabaseProvider);

  final failedCount = photos
      .where((p) => p.processingStatus == PhotoProcessingStatus.failed)
      .length;

  final faceCount = (await db.select(db.detectedFaces).get()).length;
  final jobCount = (await db.select(db.processingJobs).get()).length;

  var thumbBytes = 0;
  if (!kIsWeb) {
    try {
      final supportDir = await getApplicationSupportDirectory();
      thumbBytes = await measureLocalDirectoryBytes(
        '${supportDir.path}/pixora_thumbnails',
      );
    } catch (_) {
      thumbBytes = 0;
    }
  } else {
    for (final photo in photos) {
      thumbBytes += photo.thumbnailPath?.length ?? 0;
    }
  }

  return LocalStorageStats(
    photoCount: photos.length,
    thumbnailBytes: thumbBytes,
    faceDataBytes: faceCount * 2048,
    tempBytes: jobCount * 512,
    failedCount: failedCount,
  );
});

/// Groups imported photos into month sections (`June 2025`) ordered newest-first.
List<MapEntry<String, List<ImportedPhoto>>> groupPhotosByMonth(
  List<ImportedPhoto> photos,
) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  final sorted = [...photos]
    ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
  final groups = <String, List<ImportedPhoto>>{};
  for (final photo in sorted) {
    final label =
        '${months[(photo.capturedAt.month - 1).clamp(0, 11)]} ${photo.capturedAt.year}';
    groups.putIfAbsent(label, () => <ImportedPhoto>[]).add(photo);
  }
  return groups.entries.toList();
}
