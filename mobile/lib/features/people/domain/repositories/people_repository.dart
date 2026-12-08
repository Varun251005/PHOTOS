import 'package:pixora/features/people/domain/entities/person_cluster.dart';

/// Repository boundary for local on-device People & face cluster management.
abstract interface class PeopleRepository {
  Future<PeopleLibraryState> loadPeopleLibrary();
  Future<List<PersonCluster>> getPeopleForPhoto(String photoId);
  Future<List<PhotoFaceTag>> getDetectedFacesForPhoto(String photoId);

  Future<void> renamePerson({
    required String personId,
    required String newName,
  });

  Future<void> mergePeople({
    required String targetPersonId,
    required List<String> sourcePersonIds,
  });

  /// Splits [photoIdsToMove] out of [sourcePersonId] into a newly created
  /// unnamed group, returning the new person's ID.
  Future<String> splitPersonPhotos({
    required String sourcePersonId,
    required Set<String> photoIdsToMove,
  });

  /// Assigns an existing person (or creates a new named person) for a face/photo.
  Future<String> assignPersonToPhoto({
    required String photoId,
    String? faceId,
    String? targetPersonId,
    String? newPersonName,
    String? currentPersonId,
  });

  /// Explicitly confirms or assigns a detected [faceId] to an existing
  /// [targetPersonId] or a newly created named [newPersonName].
  Future<String> confirmFaceAssignment({
    required String faceId,
    String? targetPersonId,
    String? newPersonName,
  });

  /// Clears a suggested/confirmed assignment on [faceId] and marks it
  /// `unidentified` (`assignment_source = 'unassigned'`) for manual review.
  Future<void> markFaceUnidentified({required String faceId});

  /// Marks faces in [personId], on [photoId], or specific [faceId] as dismissed.
  Future<void> dismissFaceGroup({
    String? personId,
    String? photoId,
    String? faceId,
  });

  /// Removes all face grouping records while keeping imported photos intact.
  Future<void> resetAllFaceData();
}
