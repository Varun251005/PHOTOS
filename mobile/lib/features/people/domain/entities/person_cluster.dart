import 'package:flutter/foundation.dart';
import 'package:pixora/features/photo_import/domain/entities/imported_photo.dart';

/// Represents a named or unnamed person group stored in SQLite (`People`).
@immutable
class PersonCluster {
  const PersonCluster({
    required this.id,
    required this.displayName,
    required this.isHidden,
    required this.photos,
    this.representativeThumbnailPath,
    this.suggestedName,
    this.pendingCount = 0,
  });

  final String id;
  final String? displayName;
  final bool isHidden;
  final List<ImportedPhoto> photos;
  final String? representativeThumbnailPath;
  final String? suggestedName;
  final int pendingCount;

  bool get isNamed => displayName != null && displayName!.trim().isNotEmpty;

  String get label => isNamed ? displayName!.trim() : 'Unnamed person';

  String get firstName {
    final trimmed = label;
    final parts = trimmed.split(RegExp(r'\s+'));
    return parts.first;
  }

  int get photoCount => photos.length;

  String get dateRangeLabel {
    if (photos.isEmpty) return 'No photos yet';
    final sorted = [...photos]
      ..sort((a, b) => a.capturedAt.compareTo(b.capturedAt));
    final first = sorted.first.capturedAt;
    final last = sorted.last.capturedAt;
    if (first.year == last.year) {
      return '${_monthName(first.month)} ${first.year}';
    }
    return '${first.year}–${last.year}';
  }

  static String _monthName(int month) {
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
    return months[(month - 1).clamp(0, 11)];
  }
}

/// An individual detected face awaiting user identification or confirmation.
///
/// Suggested identities (when present) stay strictly separate from confirmed
/// `People` albums until the user explicitly confirms or assigns a name.
@immutable
class UnidentifiedFaceCandidate {
  const UnidentifiedFaceCandidate({
    required this.faceId,
    required this.photoId,
    required this.faceIndex,
    required this.photoDisplayName,
    required this.capturedAt,
    required this.confidence,
    required this.matchStatus,
    this.thumbnailPath,
    this.originalPath,
    this.photoWidth = 0,
    this.photoHeight = 0,
    this.bboxLeft,
    this.bboxTop,
    this.bboxRight,
    this.bboxBottom,
    this.suggestedPersonId,
    this.suggestedPersonName,
    this.similarityScore,
  });

  final String faceId;
  final String photoId;
  final int faceIndex;
  final String photoDisplayName;
  final DateTime capturedAt;
  final double confidence;
  final String matchStatus;
  final String? thumbnailPath;
  final String? originalPath;
  final int photoWidth;
  final int photoHeight;
  final double? bboxLeft;
  final double? bboxTop;
  final double? bboxRight;
  final double? bboxBottom;
  final String? suggestedPersonId;
  final String? suggestedPersonName;
  final double? similarityScore;

  bool get hasSuggestion =>
      matchStatus == 'suggested' &&
      suggestedPersonId != null &&
      suggestedPersonName != null &&
      suggestedPersonName!.trim().isNotEmpty;

  bool get hasValidBoundingBox =>
      bboxLeft != null &&
      bboxTop != null &&
      bboxRight != null &&
      bboxBottom != null &&
      bboxRight! > bboxLeft! &&
      bboxBottom! > bboxTop! &&
      photoWidth > 0 &&
      photoHeight > 0;
}

/// Detected face summary on an individual photo for multi-face manual tagging.
@immutable
class PhotoFaceTag {
  const PhotoFaceTag({
    required this.faceId,
    required this.photoId,
    required this.faceIndex,
    required this.matchStatus,
    this.personId,
    this.personName,
    this.thumbnailPath,
    this.originalPath,
    this.photoWidth = 0,
    this.photoHeight = 0,
    this.bboxLeft,
    this.bboxTop,
    this.bboxRight,
    this.bboxBottom,
  });

  final String faceId;
  final String photoId;
  final int faceIndex;
  final String matchStatus;
  final String? personId;
  final String? personName;
  final String? thumbnailPath;
  final String? originalPath;
  final int photoWidth;
  final int photoHeight;
  final double? bboxLeft;
  final double? bboxTop;
  final double? bboxRight;
  final double? bboxBottom;

  bool get isConfirmed => matchStatus == 'confirmed' && personId != null;
}

/// Aggregated People data loaded from local Drift SQLite tables.
@immutable
class PeopleLibraryState {
  const PeopleLibraryState({
    required this.namedPeople,
    required this.unidentifiedClusters,
    this.unidentifiedFaces = const [],
  });

  const PeopleLibraryState.empty()
      : namedPeople = const [],
        unidentifiedClusters = const [],
        unidentifiedFaces = const [];

  final List<PersonCluster> namedPeople;
  final List<PersonCluster> unidentifiedClusters;
  final List<UnidentifiedFaceCandidate> unidentifiedFaces;

  int get totalPeopleCount => namedPeople.length;
  int get suggestedFacesCount =>
      unidentifiedFaces.where((f) => f.hasSuggestion).length;
  int get unidentifiedOnlyFacesCount =>
      unidentifiedClusters.length +
      unidentifiedFaces.where((f) => !f.hasSuggestion).length;
  int get pendingReviewCount =>
      unidentifiedClusters.length + unidentifiedFaces.length;

  PersonCluster? findById(String id) {
    for (final p in namedPeople) {
      if (p.id == id) return p;
    }
    for (final u in unidentifiedClusters) {
      if (u.id == id) return u;
    }
    return null;
  }
}
